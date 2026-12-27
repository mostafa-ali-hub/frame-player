package com.frame.player

/**
 * Pigeon [PlayerApi] implementation — thin delegation to [PlayerEngine].
 *
 * No business logic here: every call forwards to the engine, which is
 * the single source of truth for playback state.
 */
class PlayerApiImpl(
  private val enterPipCallback: () -> Unit,
  private val onSetScreenshotProtection: (Boolean) -> Unit,
) : PlayerApi {

  override fun loadQueue(uris: List<String>, startIndex: Long, positionMs: Long) {
    PlayerEngine.loadQueue(uris, startIndex, positionMs)
  }

  override fun play() = PlayerEngine.play()

  override fun pause() = PlayerEngine.pause()

  override fun seekTo(positionMs: Long) = PlayerEngine.seekTo(positionMs)

  override fun setSpeed(speed: Double) = PlayerEngine.setSpeed(speed)

  override fun setPitchCorrection(enabled: Boolean) =
    PlayerEngine.setPitchCorrection(enabled)

  override fun setAudioOnly(enabled: Boolean) = PlayerEngine.setAudioOnly(enabled)

  override fun setVolume(volume: Double) = PlayerEngine.setVolume(volume)

  override fun setScreenBrightness(brightness: Double) =
    PlayerEngine.setScreenBrightness(brightness)

  override fun setRepeatMode(mode: String) = PlayerEngine.setRepeatMode(mode)

  override fun setAbLoop(startMs: Long?, endMs: Long?) =
    PlayerEngine.setAbLoop(startMs, endMs)

  override fun selectTrack(trackId: String) = PlayerEngine.selectTrack(trackId)

  override fun loadExternalSubtitle(uri: String, language: String) =
    PlayerEngine.loadExternalSubtitle(uri, language)

  override fun setAspectMode(mode: String) = PlayerEngine.setAspectMode(mode)

  override fun setNativeSubtitleVisible(visible: Boolean) =
    PlayerEngine.setNativeSubtitleVisible(visible)

  override fun setRefreshRateMatch(enabled: Boolean) =
    PlayerEngine.setRefreshRateMatch(enabled)

  override fun setScreenshotProtection(enabled: Boolean) =
    onSetScreenshotProtection(enabled)

  override fun getState(): PlayerStateMessage = PlayerEngine.getState()

  override fun getTracks(): List<TrackMessage> = PlayerEngine.getTracks()

  override fun next() = PlayerEngine.next()

  override fun previous() = PlayerEngine.previous()

  override fun enterPip() = enterPipCallback()

  override fun release() = PlayerEngine.releaseUi()
}
