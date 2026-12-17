package dev.franciscodlx.meta_glasses_android

import android.content.Context
import android.net.Uri
import com.meta.wearable.dat.core.types.Permission
import com.meta.wearable.dat.core.types.PermissionStatus
import com.meta.wearable.dat.mockdevice.MockDeviceKit
import com.meta.wearable.dat.mockdevice.api.GlassesModel
import com.meta.wearable.dat.mockdevice.api.MockDeviceKitConfig
import com.meta.wearable.dat.mockdevice.api.MockGlasses
import java.io.File

class MockSupportImpl : MockSupport {
  private var glasses: MockGlasses? = null
  private var image: Uri? = null

  override val enabled: Boolean
    get() = glasses != null

  override fun enable(context: Context, imageUri: String) {
    val kit = MockDeviceKit.getInstance(context)
    if (glasses == null) {
      kit.enable(MockDeviceKitConfig(initiallyRegistered = true, initialPermissionsGranted = true))
      kit.permissions.set(Permission.CAMERA, PermissionStatus.Granted)
      val paired = kit.pairGlasses(GlassesModel.RAYBAN_META).getOrNull()
        ?: throw GlassesException("MOCK_UNAVAILABLE", "No se pudieron emparejar los lentes simulados.")
      paired.powerOn()
      paired.unfold()
      paired.don()
      glasses = paired
    }
    // The mock opens files itself: it needs real file URIs, not asset paths (Meta's docs).
    val captured = if (imageUri.isNotEmpty()) Uri.parse(imageUri) else Uri.fromFile(sample(context, "mock-glasses.jpg"))
    image = captured
    glasses?.services?.camera?.setCapturedImage(captured)
    // On Android the stream feed must be an H.265 video: a JPEG gives "No video frames available"
    // and a CRITICAL_STREAM_ERROR (found on the emulator). The bundled clip is the sample photo.
    glasses?.services?.camera?.setCameraFeed(Uri.fromFile(sample(context, "mock-glasses.mp4")))
  }

  override fun prepareStream(context: Context) {
    // The mock forgets the captured image when a session ends: photos after a reconnect came
    // back 1×1 (found on the emulator). Set it again with the feed.
    image?.let { glasses?.services?.camera?.setCapturedImage(it) }
    glasses?.services?.camera?.setCameraFeed(Uri.fromFile(sample(context, "mock-glasses.mp4")))
  }

  override fun disable(context: Context) {
    MockDeviceKit.getInstance(context).disable()
    glasses = null
    image = null
  }

  private fun sample(context: Context, name: String): File {
    val file = File(context.cacheDir, "rn-meta-glasses-$name")
    if (!file.exists()) {
      context.assets.open("rn-meta-glasses/$name").use { input ->
        file.outputStream().use { input.copyTo(it) }
      }
    }
    return file
  }
}
