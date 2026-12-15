package dev.franciscodlx.meta_glasses_android

import android.content.Context

/**
 * Simulated glasses. The debug source set implements it with Meta's MockDeviceKit; the release
 * source set throws MOCK_UNAVAILABLE, so MockDeviceKit never ships in a release build
 * (ar-spike found MWDATMockDevice travelling in its Release build).
 */
interface MockSupport {
  val enabled: Boolean
  fun enable(context: Context, imageUri: String)
  fun disable(context: Context)

  /**
   * Called before each new camera stream. The mock plays its H.265 feed once: a second stream
   * found no frames left ("No video frames available", CRITICAL_STREAM_ERROR on reopen), so the
   * feed is loaded again every time.
   */
  fun prepareStream(context: Context) = Unit
}
