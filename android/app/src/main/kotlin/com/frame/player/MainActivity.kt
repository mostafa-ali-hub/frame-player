package com.frame.player

import android.app.PictureInPictureParams
import android.content.res.Configuration
import android.os.Build
import android.util.Rational
import android.view.WindowManager
import androidx.media3.ui.PlayerView
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import kotlinx.coroutines.MainScope
import kotlinx.coroutines.cancel
import kotlinx.coroutines.launch

/**
 * MainActivity: wires the Flutter engine to the native layer.
 *
 * - Registers the Pigeon APIs (Player / Storage / Thumbnail).
 * - Hosts the Media3 PlayerView platform view.
 * - Owns the SAF activity-result launchers ([SafPickers]).
 * - Applies window brightness from the player slider.
 * - Applies FLAG_SECURE when screenshot protection is enabled.
 * - Enters picture-in-picture and reports PiP changes to Dart.
 */
class MainActivity : FlutterFragmentActivity() {

  private val mainScope = MainScope()
  private lateinit var safPickers: SafPickers
  private var inPip: Boolean = false

  override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
    super.configureFlutterEngine(flutterEngine)
    val messenger = flutterEngine.dartExecutor.binaryMessenger

    // The single ExoPlayer + MediaSession must exist before the first
    // loadQueue call: PlayerEngine.loadQueue returns early when appContext is
    // still null, which left the player surface permanently empty.
    PlayerEngine.ensureSession(applicationContext)

    safPickers = SafPickers(this)

    // Native -> Dart events.
    PlayerEngine.events = PlayerEventsApi(messenger)

    // Player brightness slider -> window brightness.
    PlayerEngine.onBrightnessChanged = { value ->
      runOnUiThread {
        val attrs = window.attributes
        attrs.screenBrightness = value
        window.attributes = attrs
      }
    }

    // Frame renders subtitles itself (delay + a second track), so Media3's own
    // subtitle layer is switched off whenever Dart takes over.
    PlayerEngine.onNativeSubtitleVisibilityChanged = { visible ->
      runOnUiThread {
        FramePlayerViewFactory.current?.subtitleView?.alpha =
          if (visible) 1f else 0f
      }
    }

    // Match the panel refresh rate to the video frame rate.
    PlayerEngine.onVideoFrameRate = { fps ->
      runOnUiThread { applyRefreshRate(fps) }
    }

    PlayerApi.setUp(
      messenger,
      PlayerApiImpl(
        enterPipCallback = { enterPipMode() },
        onSetScreenshotProtection = { enabled ->
          setScreenshotProtection(enabled)
        },
      ),
    )
    StorageApi.setUp(
      messenger,
      StorageApiImpl(applicationContext, safPickers),
    )
    ThumbnailApi.setUp(
      messenger,
      ThumbnailApiImpl(applicationContext),
    )

    flutterEngine.platformViewsController.registry.registerViewFactory(
      "com.frame.player/player_view",
      FramePlayerViewFactory(),
    )
  }

  override fun onDestroy() {
    mainScope.cancel()
    super.onDestroy()
  }

  override fun onPictureInPictureModeChanged(
    isInPictureInPictureMode: Boolean,
    newConfig: Configuration,
  ) {
    super.onPictureInPictureModeChanged(isInPictureInPictureMode, newConfig)
    inPip = isInPictureInPictureMode
    mainScope.launch {
      PlayerEngine.events?.onPipChanged(isInPictureInPictureMode)
    }
    if (!isInPictureInPictureMode) {
      // Leaving PiP: refresh the player state for the UI.
      PlayerEngine.pushState()
    }
  }

  private fun enterPipMode() {
    if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
    if (!PlayerEngine.isPlaying && PlayerEngine.exoPlayer == null) return
    val builder = PictureInPictureParams.Builder()
      .setAspectRatio(Rational(16, 9))
    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
      builder.setAutoEnterEnabled(true)
    }
    val params = builder.build()
    enterPictureInPictureMode(params)
  }

  /**
   * Picks the display mode closest to the video frame rate (or a whole multiple
   * of it) and leaves it alone when the panel has no matching mode. A frame
   * rate of 0 restores the system default.
   */
  private fun applyRefreshRate(fps: Double) {
    val display = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
      display
    } else {
      @Suppress("DEPRECATION")
      windowManager.defaultDisplay
    } ?: return
    val modes = display.supportedModes
    val target = if (fps > 0) {
      val candidates = mutableListOf<Double>()
      candidates.add(fps)
      candidates.add(fps * 2.0)
      if (fps > 30) candidates.add(fps / 2.0)
      candidates
        .map { candidate -> modes.minByOrNull { kotlin.math.abs(it.refreshRate - candidate) } to candidate }
        .filter { (mode, candidate) -> mode != null && kotlin.math.abs(mode.refreshRate - candidate) <= 0.5 }
        .minByOrNull { (_, candidate) -> -candidate }
        ?.first
    } else {
      null
    }
    val attrs = window.attributes
    val nextId = target?.modeId ?: 0
    if (attrs.preferredDisplayModeId == nextId) return
    attrs.preferredDisplayModeId = nextId
    window.attributes = attrs
  }

  /** Leaving the app during playback drops straight into picture-in-picture. */
  override fun onUserLeaveHint() {
    super.onUserLeaveHint()
    if (PlayerEngine.isPlaying && !inPip) {
      enterPipMode()
    }
  }

  private fun setScreenshotProtection(enabled: Boolean) {
    runOnUiThread {
      if (enabled) {
        window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
      } else {
        window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
      }
    }
  }
}
