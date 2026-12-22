import AVFoundation
import Flutter
import UIKit

/// Pigeon host API over the shared GlassesController (Meta Wearables DAT).
///
/// Meta AI comes back to the app through its URL scheme after registration and permission
/// requests. The plugin receives that URL itself, as a scene delegate (UIScene apps, the Flutter
/// default) or an application delegate, and hands it to the SDK: no Dart round-trip needed.
public final class MetaGlassesIosPlugin: NSObject, FlutterPlugin, FlutterSceneLifeCycleDelegate, MetaGlassesHostApi {
  private let flutterApi: MetaGlassesFlutterApi
  private lazy var controller = GlassesController(
    emit: { [weak self] status in
      guard let self else { return }
      Task { @MainActor in try? await self.flutterApi.onStatusChange(status: statusMessage(status)) }
    },
    onFrame: { [weak self] frame in
      guard let self else { return }
      Task { @MainActor in try? await self.flutterApi.onFrame(frame: frameMessage(frame)) }
    })

  init(messenger: FlutterBinaryMessenger) {
    flutterApi = MetaGlassesFlutterApi(binaryMessenger: messenger)
  }

  public static func register(with registrar: FlutterPluginRegistrar) {
    let instance = MetaGlassesIosPlugin(messenger: registrar.messenger())
    MetaGlassesHostApiSetup.setUp(binaryMessenger: registrar.messenger(), api: instance)
    registrar.addApplicationDelegate(instance)
    registrar.addSceneDelegate(instance)
  }

  public func detachFromEngine(for registrar: FlutterPluginRegistrar) {
    MetaGlassesHostApiSetup.setUp(binaryMessenger: registrar.messenger(), api: nil)
    let controller = self.controller
    Task { @MainActor in await controller.disconnect() }
  }

  // MARK: Meta AI callback URL

  private func forward(_ url: URL) -> Bool {
    let isMetaAi = URLComponents(url: url, resolvingAgainstBaseURL: false)?
      .queryItems?.contains { $0.name == "metaWearablesAction" } == true
    guard isMetaAi else { return false }
    let controller = self.controller
    Task { @MainActor in _ = await controller.handleUrl(url.absoluteString) }
    return true
  }

  public func scene(_ scene: UIScene, openURLContexts URLContexts: Set<UIOpenURLContext>) -> Bool {
    URLContexts.map { forward($0.url) }.contains(true)
  }

  public func scene(
    _ scene: UIScene, willConnectTo session: UISceneSession, options connectionOptions: UIScene.ConnectionOptions?
  ) -> Bool {
    (connectionOptions?.urlContexts ?? []).map { forward($0.url) }.contains(true)
  }

  public func application(
    _ application: UIApplication, open url: URL, options: [UIApplication.OpenURLOptionsKey: Any] = [:]
  ) -> Bool {
    forward(url)
  }

  // MARK: MetaGlassesHostApi

  private func run<T>(_ body: @escaping @MainActor (GlassesController) async throws -> T) async throws -> T {
    let controller = self.controller
    do {
      return try await body(controller)
    } catch let error as GlassesError {
      throw PigeonError(code: error.code, message: error.message, details: nil)
    }
  }

  func configure() async throws -> StatusMessage {
    try await run { statusMessage(try await $0.configure()) }
  }

  func getStatus() async throws -> StatusMessage {
    try await run { statusMessage(await $0.snapshot()) }
  }

  func register() async throws {
    try await run { try await $0.register() }
  }

  func unregister() async throws {
    try await run { try await $0.unregister() }
  }

  func requestCameraPermission() async throws -> String {
    try await run { try await $0.requestCameraPermission() }
  }

  func connect(timeoutMs: Int64) async throws {
    try await run { try await $0.connect(timeout: TimeInterval(timeoutMs) / 1000) }
  }

  func startCamera(quality: String, frameRate: Int64, timeoutMs: Int64) async throws {
    try await run {
      try await $0.startCamera(CameraConfig(quality: quality, frameRate: UInt(frameRate)), timeout: TimeInterval(timeoutMs) / 1000)
    }
  }

  func capturePhoto(maxSide: Int64, jpegQuality: Double, includeBase64: Bool, timeoutMs: Int64) async throws -> PhotoMessage {
    try await run {
      let p = try await $0.capturePhoto(
        maxSide: CGFloat(maxSide), jpegQuality: CGFloat(jpegQuality),
        includeBase64: includeBase64, timeout: TimeInterval(timeoutMs) / 1000)
      return PhotoMessage(
        uri: p["uri"] as? String ?? "",
        base64: p["base64"] as? String ?? "",
        width: int64(p["width"]),
        height: int64(p["height"]),
        bytes: int64(p["bytes"]),
        originalWidth: int64(p["originalWidth"]),
        originalHeight: int64(p["originalHeight"]),
        latencyMs: int64(p["latencyMs"]),
        timestamp: int64(p["timestamp"]))
    }
  }

  func startPreview(fps: Double, maxSide: Int64, jpegQuality: Double, includeBase64: Bool, timeoutMs: Int64) async throws {
    try await run {
      try await $0.startPreview(
        PreviewConfig(fps: fps, maxSide: CGFloat(maxSide), jpegQuality: CGFloat(jpegQuality), includeBase64: includeBase64),
        timeout: TimeInterval(timeoutMs) / 1000)
    }
  }

  func stopPreview() async throws {
    try await run { $0.stopPreview() }
  }

  func stopCamera() async throws {
    try await run { $0.stopCamera() }
  }

  func disconnect() async throws {
    try await run { await $0.disconnect() }
  }

  func getAudioRoute() async throws -> AudioRouteMessage {
    let route = AVAudioSession.sharedInstance().currentRoute
    let output = route.outputs.first
    let input = route.inputs.first
    let bluetooth: [AVAudioSession.Port] = [.bluetoothHFP, .bluetoothA2DP, .bluetoothLE]
    return AudioRouteMessage(
      output: output?.portType.rawValue ?? "",
      outputName: output?.portName ?? "",
      input: input?.portType.rawValue ?? "",
      inputName: input?.portName ?? "",
      bluetooth: output.map { bluetooth.contains($0.portType) } ?? false)
  }

  func enableMock(imageUri: String) async throws {
    try await run { try await $0.enableMock(imageUri: imageUri) }
  }

  func disableMock() async throws {
    try await run { await $0.disableMock() }
  }
}

private func int64(_ value: Any?) -> Int64 {
  switch value {
  case let v as Int: return Int64(v)
  case let v as Double: return Int64(v)
  case let v as Int64: return v
  default: return 0
  }
}

private func statusMessage(_ s: [String: Any]) -> StatusMessage {
  StatusMessage(
    configured: s["configured"] as? Bool ?? false,
    registration: s["registration"] as? String ?? "unavailable",
    devices: int64(s["devices"]),
    activeDevice: s["activeDevice"] as? Bool ?? false,
    session: s["session"] as? String ?? "idle",
    camera: s["camera"] as? String ?? "stopped",
    cameraPermission: s["cameraPermission"] as? String ?? "unknown",
    updateRequired: s["updateRequired"] as? String ?? "none",
    detail: s["detail"] as? String ?? "",
    mock: s["mock"] as? Bool ?? false)
}

private func frameMessage(_ f: [String: Any]) -> FrameMessage {
  FrameMessage(
    uri: f["uri"] as? String ?? "",
    base64: f["base64"] as? String ?? "",
    width: Int64(f["width"] as? Int ?? 0),
    height: Int64(f["height"] as? Int ?? 0),
    bytes: Int64(f["bytes"] as? Int ?? 0),
    seq: Int64(f["seq"] as? Int ?? 0),
    timestamp: Int64(f["timestamp"] as? Double ?? 0))
}
