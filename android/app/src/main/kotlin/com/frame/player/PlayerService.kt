package com.frame.player

import androidx.media3.session.MediaSession
import androidx.media3.session.MediaSessionService

/**
 * MediaSessionService for background playback.
 *
 * The service owns nothing itself — [PlayerEngine] owns the single
 * ExoPlayer + MediaSession. The service exists so playback survives
 * the UI (notification + media controls) and so the system can keep
 * the player alive in the foreground.
 */
class PlayerService : MediaSessionService() {

  override fun onGetSession(
    controllerInfo: MediaSession.ControllerInfo,
  ): MediaSession {
    return PlayerEngine.ensureSession(this)
  }

  override fun onDestroy() {
    PlayerEngine.releaseAll()
    super.onDestroy()
  }
}
