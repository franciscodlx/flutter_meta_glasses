package dev.franciscodlx.meta_glasses_android

import android.content.Context

class MockSupportImpl : MockSupport {
  override val enabled: Boolean = false

  override fun enable(context: Context, imageUri: String) {
    throw GlassesException("MOCK_UNAVAILABLE", "Los lentes simulados solo existen en builds debug.")
  }

  override fun disable(context: Context) = Unit
}
