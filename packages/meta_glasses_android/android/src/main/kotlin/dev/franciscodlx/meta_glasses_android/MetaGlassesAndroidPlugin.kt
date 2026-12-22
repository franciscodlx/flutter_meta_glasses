package dev.franciscodlx.meta_glasses_android

import android.app.Activity
import android.content.Intent
import android.content.pm.PackageManager
import androidx.activity.result.contract.ActivityResultContract
import androidx.core.app.ActivityCompat
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.PluginRegistry
import kotlin.coroutines.resume
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.cancel
import kotlinx.coroutines.launch
import kotlinx.coroutines.suspendCancellableCoroutine

/**
 * Pigeon host API over the shared GlassesController (Meta Wearables DAT).
 *
 * FlutterActivity is not a ComponentActivity, so permissions and the Meta AI permission contract
 * go through the binding's result listeners instead of an ActivityResultRegistry.
 */
class MetaGlassesAndroidPlugin :
  FlutterPlugin,
  ActivityAware,
  MetaGlassesHostApi,
  ActivityHost,
  PluginRegistry.ActivityResultListener,
  PluginRegistry.RequestPermissionsResultListener {

  private val scope = CoroutineScope(SupervisorJob() + Dispatchers.Main.immediate)
  private var controller: GlassesController? = null
  private var flutterApi: MetaGlassesFlutterApi? = null
  private var binding: ActivityPluginBinding? = null

  private var nextRequestCode = 0x4D47 // "MG"
  private val pendingResults = mutableMapOf<Int, (Int, Intent?) -> Unit>()
  private val pendingPermissions = mutableMapOf<Int, (Boolean) -> Unit>()

  // region FlutterPlugin / ActivityAware

  override fun onAttachedToEngine(flutterBinding: FlutterPlugin.FlutterPluginBinding) {
    val api = MetaGlassesFlutterApi(flutterBinding.binaryMessenger)
    flutterApi = api
    controller = GlassesController(
      context = flutterBinding.applicationContext,
      host = this,
      mock = MockSupportImpl(),
      emit = { status -> scope.launch { runCatching { api.onStatusChange(statusMessage(status)) } } },
      onFrame = { frame -> scope.launch { runCatching { api.onFrame(frameMessage(frame)) } } },
    )
    MetaGlassesHostApi.setUp(flutterBinding.binaryMessenger, this)
  }

  override fun onDetachedFromEngine(flutterBinding: FlutterPlugin.FlutterPluginBinding) {
    MetaGlassesHostApi.setUp(flutterBinding.binaryMessenger, null)
    controller?.destroy()
    controller = null
    flutterApi = null
    scope.cancel()
  }

  override fun onAttachedToActivity(activityBinding: ActivityPluginBinding) = attach(activityBinding)

  override fun onReattachedToActivityForConfigChanges(activityBinding: ActivityPluginBinding) = attach(activityBinding)

  override fun onDetachedFromActivityForConfigChanges() = detach()

  override fun onDetachedFromActivity() = detach()

  private fun attach(activityBinding: ActivityPluginBinding) {
    binding = activityBinding
    activityBinding.addActivityResultListener(this)
    activityBinding.addRequestPermissionsResultListener(this)
  }

  private fun detach() {
    binding?.removeActivityResultListener(this)
    binding?.removeRequestPermissionsResultListener(this)
    binding = null
  }

  // endregion
  // region ActivityHost

  override val activity: Activity?
    get() = binding?.activity

  override suspend fun requestPermission(permission: String): Boolean {
    val current = activity ?: throw GlassesException("NO_ACTIVITY", "No hay una pantalla activa desde la cual pedirlo.")
    return suspendCancellableCoroutine { cont ->
      val code = nextRequestCode++
      pendingPermissions[code] = { granted -> if (cont.isActive) cont.resume(granted) }
      cont.invokeOnCancellation { pendingPermissions.remove(code) }
      ActivityCompat.requestPermissions(current, arrayOf(permission), code)
    }
  }

  override suspend fun <I, O> launchForResult(contract: ActivityResultContract<I, O>, input: I): O? {
    val current = activity ?: throw GlassesException("NO_ACTIVITY", "No hay una pantalla activa desde la cual pedirlo.")
    contract.getSynchronousResult(current, input)?.let { return it.value }
    return suspendCancellableCoroutine { cont ->
      val code = nextRequestCode++
      pendingResults[code] = { resultCode, data -> if (cont.isActive) cont.resume(contract.parseResult(resultCode, data)) }
      cont.invokeOnCancellation { pendingResults.remove(code) }
      current.startActivityForResult(contract.createIntent(current, input), code)
    }
  }

  override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
    val pending = pendingResults.remove(requestCode) ?: return false
    pending(resultCode, data)
    return true
  }

  override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray): Boolean {
    val pending = pendingPermissions.remove(requestCode) ?: return false
    pending(grantResults.isNotEmpty() && grantResults.all { it == PackageManager.PERMISSION_GRANTED })
    return true
  }

  // endregion
  // region MetaGlassesHostApi

  private suspend fun <T> run(body: suspend (GlassesController) -> T): T {
    val current = controller ?: throw FlutterError("NOT_CONFIGURED", "El plugin no está conectado al motor de Flutter.")
    try {
      return body(current)
    } catch (e: GlassesException) {
      throw FlutterError(e.code, e.message)
    }
  }

  override suspend fun configure(): StatusMessage = run { statusMessage(it.configure()) }

  override suspend fun getStatus(): StatusMessage = run { statusMessage(it.snapshot()) }

  override suspend fun register() = run { it.register() }

  override suspend fun unregister() = run { it.unregister() }

  override suspend fun requestCameraPermission(): String = run { it.requestCameraPermission() }

  override suspend fun connect(timeoutMs: Long) = run { it.connect(timeoutMs) }

  override suspend fun startCamera(quality: String, frameRate: Long, timeoutMs: Long) =
    run { it.startCamera(CameraConfig(quality, frameRate.toInt()), timeoutMs) }

  override suspend fun capturePhoto(maxSide: Long, jpegQuality: Double, includeBase64: Boolean, timeoutMs: Long): PhotoMessage =
    run {
      val p = it.capturePhoto(maxSide.toInt(), (jpegQuality * 100).toInt().coerceIn(1, 100), includeBase64, timeoutMs)
      PhotoMessage(
        uri = p["uri"] as String,
        base64 = p["base64"] as String,
        width = long(p["width"]),
        height = long(p["height"]),
        bytes = long(p["bytes"]),
        originalWidth = long(p["originalWidth"]),
        originalHeight = long(p["originalHeight"]),
        latencyMs = long(p["latencyMs"]),
        timestamp = long(p["timestamp"]),
      )
    }

  override suspend fun startPreview(fps: Double, maxSide: Long, jpegQuality: Double, includeBase64: Boolean, timeoutMs: Long) =
    run { it.startPreview(PreviewConfig(fps, maxSide.toInt(), (jpegQuality * 100).toInt().coerceIn(1, 100), includeBase64), timeoutMs) }

  override suspend fun stopPreview() = run { it.stopPreview() }

  override suspend fun stopCamera() = run { it.stopCamera() }

  override suspend fun disconnect() = run { it.disconnect() }

  override suspend fun getAudioRoute(): AudioRouteMessage = run {
    val r = it.audioRoute()
    AudioRouteMessage(
      output = r["output"] as String,
      outputName = r["outputName"] as String,
      input = r["input"] as String,
      inputName = r["inputName"] as String,
      bluetooth = r["bluetooth"] as Boolean,
    )
  }

  override suspend fun enableMock(imageUri: String) = run { it.enableMock(imageUri) }

  override suspend fun disableMock() = run { it.disableMock() }

  // endregion
}

private fun long(value: Any?): Long = (value as? Number)?.toLong() ?: 0L

private fun statusMessage(s: Map<String, Any>) = StatusMessage(
  configured = s["configured"] as Boolean,
  registration = s["registration"] as String,
  devices = long(s["devices"]),
  activeDevice = s["activeDevice"] as Boolean,
  session = s["session"] as String,
  camera = s["camera"] as String,
  cameraPermission = s["cameraPermission"] as String,
  updateRequired = s["updateRequired"] as String,
  detail = s["detail"] as String,
  mock = s["mock"] as Boolean,
)

private fun frameMessage(f: Map<String, Any>) = FrameMessage(
  uri = f["uri"] as? String ?: "",
  base64 = f["base64"] as? String ?: "",
  width = (f["width"] as? Number)?.toLong() ?: 0,
  height = (f["height"] as? Number)?.toLong() ?: 0,
  bytes = (f["bytes"] as? Number)?.toLong() ?: 0,
  seq = (f["seq"] as? Number)?.toLong() ?: 0,
  timestamp = (f["timestamp"] as? Number)?.toLong() ?: 0,
)
