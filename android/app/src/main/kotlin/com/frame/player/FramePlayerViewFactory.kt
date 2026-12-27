package com.frame.player

import android.content.Context
import android.view.LayoutInflater
import android.view.View
import androidx.media3.ui.AspectRatioFrameLayout
import androidx.media3.ui.PlayerView
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.platform.PlatformView
import io.flutter.plugin.platform.PlatformViewFactory
import io.flutter.plugin.common.StandardMessageCodec

/**
 * Platform view hosting Media3's [PlayerView] (with its built-in
 * [androidx.media3.ui.SubtitleView] — subtitles are rendered natively,
 * never duplicated in Dart).
 *
 * The view type is `com.frame.player/player_view` (see Dart
 * NativePlayerView). The view binds to [PlayerEngine]'s single
 * ExoPlayer instance.
 */
class FramePlayerViewFactory : PlatformViewFactory(StandardMessageCodec.INSTANCE) {

  companion object {
    /** The live PlayerView, so the activity can reach its subtitle layer. */
    var current: PlayerView? = null
  }

  override fun create(
    context: Context,
    viewId: Int,
    args: Any?,
  ): PlatformView {
    return FramePlayerView(context)
  }
}

class FramePlayerView(context: Context) : PlatformView {

  // Inflated from res/layout/frame_player_view.xml so the surface type is
  // texture_view. media3's PlayerView has no setter for that, and a SurfaceView
  // sits above the Flutter layer, which hid every control we draw in Dart.
  private val playerView: PlayerView =
    (LayoutInflater.from(context)
      .inflate(R.layout.frame_player_view, null, false) as PlayerView)
      .apply {
        useController = false
        setShowBuffering(PlayerView.SHOW_BUFFERING_NEVER)
        player = PlayerEngine.exoPlayer
      }

  init {
    PlayerEngine.onAspectModeChanged = { mode ->
      playerView.setResizeMode(resizeModeFor(mode))
    }
    // Apply the current mode immediately (e.g. view recreated on rotate).
    playerView.setResizeMode(resizeModeFor(PlayerEngine.currentAspectMode()))
    playerView.subtitleView?.alpha =
      if (PlayerEngine.currentNativeSubtitleVisible()) 1f else 0f
    FramePlayerViewFactory.current = playerView
  }

  /**
   * fit -> letterbox, fill/crop -> fill the screen and crop the overflow,
   * stretch -> fill the screen and distort.
   */
  private fun resizeModeFor(mode: String): Int = when (mode) {
    "fill", "crop", "zoom" -> AspectRatioFrameLayout.RESIZE_MODE_ZOOM
    "stretch" -> AspectRatioFrameLayout.RESIZE_MODE_FILL
    else -> AspectRatioFrameLayout.RESIZE_MODE_FIT
  }

  // The session may be created after this view. A plain wrapper lets us
  // rebind the player the moment the surface is attached to the window.
  private val container = object : android.widget.FrameLayout(context) {
    override fun onAttachedToWindow() {
      super.onAttachedToWindow()
      playerView.player = PlayerEngine.exoPlayer
    }
  }.apply { addView(playerView) }

  override fun getView(): View = container

  override fun dispose() {
    playerView.player = null
    if (FramePlayerViewFactory.current === playerView) {
      FramePlayerViewFactory.current = null
    }
  }
}
