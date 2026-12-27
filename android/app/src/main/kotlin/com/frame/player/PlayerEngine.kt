package com.frame.player

import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Handler
import android.os.Looper
import androidx.media3.common.C
import androidx.media3.common.MediaItem
import androidx.media3.common.MediaMetadata
import androidx.media3.common.PlaybackParameters
import androidx.media3.common.PlaybackException
import androidx.media3.common.Player
import androidx.media3.common.TrackSelectionOverride
import androidx.media3.common.Tracks
import androidx.media3.common.text.CueGroup
import androidx.media3.decoder.ffmpeg.FfmpegAudioRenderer
import androidx.media3.exoplayer.DefaultRenderersFactory
import androidx.media3.exoplayer.ExoPlayer
import androidx.media3.exoplayer.Renderer
import androidx.media3.exoplayer.audio.AudioRendererEventListener
import androidx.media3.session.MediaSession
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.launch

/**
 * Single owner of the ExoPlayer instance + MediaSession.
 *
 * One player for the whole app (brief section 2). The Flutter UI
 * (PlayerView) and the background [PlayerService] share this object;
 * nothing else creates a player. No raw video bytes cross any channel —
 * only content URIs.
 *
 * Lifecycle:
 * - [ensureSession] creates the player + session on first playback.
 * - [releaseUi] is called when the player page is disposed: if playback
 *   is active, the player keeps running in the service (background
 *   audio + notification); if paused, the player is released.
 * - [releaseAll] is called from [PlayerService.onDestroy] and releases
 *   everything.
 *
 * Process-death recovery is the Dart side's job: resume positions are
 * persisted in SQLite and the player page reloads at the saved position.
 */
object PlayerEngine {

  private var player: ExoPlayer? = null
  private var session: MediaSession? = null

  /** Pitch stays natural at any speed unless the user turns this off. */
  private var pitchCorrection = true

  /** Video track disabled: playback continues with the screen off. */
  private var audioOnly = false
  private var appContext: Context? = null

  /** Native -> Dart events (set by MainActivity). */
  var events: PlayerEventsApi? = null

  /** Called when the brightness slider moves (MainActivity applies it). */
  var onBrightnessChanged: ((Float) -> Unit)? = null

  /** Called when the aspect mode changes (PlayerView applies it). */
  var onAspectModeChanged: ((String) -> Unit)? = null

  /** Called when Frame wants Media3's own subtitle layer hidden or shown. */
  var onNativeSubtitleVisibilityChanged: ((Boolean) -> Unit)? = null

  /** Called with the selected video track's frame rate (0 = unknown). */
  var onVideoFrameRate: ((Double) -> Unit)? = null

  private var nativeSubtitleVisible = true
  private var refreshRateMatch = true
  private var lastFrameRate = 0.0

  private val scope = CoroutineScope(SupervisorJob() + Dispatchers.Main)

  private const val CUE_DEFAULT_DURATION_MS = 4_000L
  private val cueSeen = LinkedHashSet<String>()
  private var queueUris: List<String> = emptyList()
  private var currentIndex: Int = 0
  private var brightness: Float = 0.5f
  private var aspectMode: String = "fit"
  private var externalSubtitleUri: String? = null
  private var externalSubtitleLanguage: String = "und"

  private var abLoopStartMs: Long? = null
  private var abLoopEndMs: Long? = null
  private val abLoopHandler = Handler(Looper.getMainLooper())
  private val abLoopRunnable = object : Runnable {
    override fun run() {
      val p = player
      val end = abLoopEndMs
      val start = abLoopStartMs
      if (p != null && end != null && start != null && p.isPlaying) {
        if (p.currentPosition >= end) {
          p.seekTo(start)
        }
        abLoopHandler.postDelayed(this, 100)
      }
    }
  }

  private val listener = object : Player.Listener {
    override fun onIsPlayingChanged(isPlaying: Boolean) {
      pushState()
      updateServiceState()
    }

    override fun onPlaybackStateChanged(state: Int) {
      pushState()
    }

    override fun onPositionDiscontinuity(
      oldPosition: Player.PositionInfo,
      newPosition: Player.PositionInfo,
      reason: Int,
    ) {
      pushState()
    }

    override fun onTracksChanged(tracks: Tracks) {
      pushTracks()
      pushState()
      pushFrameRate(tracks)
    }

    override fun onCues(cueGroup: CueGroup) {
      // Media3 delivers cues as a group stamped with its presentation time;
      // the individual Cue objects carry no timing of their own.
      val startMs = cueGroup.presentationTimeUs / 1000
      val endMs = startMs + CUE_DEFAULT_DURATION_MS
      val fresh = mutableListOf<CueMessage>()
      for (cue in cueGroup.cues) {
        val text = cue.text?.toString() ?: continue
        if (text.isBlank()) continue
        val key = "$startMs|$endMs|$text"
        if (cueSeen.add(key)) {
          fresh.add(CueMessage(startMs = startMs, endMs = endMs, text = text))
        }
      }
      if (fresh.isNotEmpty()) {
        if (cueSeen.size > 4000) cueSeen.clear()
        scope.launch { events?.onCues(fresh) }
      }
    }

    override fun onPlayerError(error: PlaybackException) {
      val (code, kind) = mapError(error)
      scope.launch {
        events?.onError(
          PlayerErrorMessage(
            code = code,
            message = error.message ?: error.errorCodeName,
            kind = kind,
          ),
        )
      }
      pushState()
    }

    override fun onMediaItemTransition(mediaItem: MediaItem?, reason: Int) {
      currentIndex = player?.currentMediaItemIndex ?: 0
      cueSeen.clear()
      pushState()
    }
  }

  /** Creates the player + MediaSession if needed. Returns the session. */
  fun ensureSession(context: Context): MediaSession {
    val ctx = context.applicationContext
    appContext = ctx
    if (session == null) {
      val renderers = object : DefaultRenderersFactory(ctx) {
        override fun buildAudioRenderers(
          context: Context,
          extensionRendererMode: Int,
          mediaCodecSelector: androidx.media3.exoplayer.mediacodec.MediaCodecSelector,
          enableDecoderFallback: Boolean,
          audioSink: androidx.media3.exoplayer.audio.AudioSink,
          eventHandler: Handler,
          eventListener: AudioRendererEventListener,
          out: ArrayList<Renderer>,
        ) {
          // FFmpeg first: it handles the audio codecs ExoPlayer does not ship.
          out.add(
            FfmpegAudioRenderer(
              eventHandler,
              eventListener,
              audioSink,
            ),
          )
          super.buildAudioRenderers(
            context,
            extensionRendererMode,
            mediaCodecSelector,
            enableDecoderFallback,
            audioSink,
            eventHandler,
            eventListener,
            out,
          )
        }
      }
      val exo = ExoPlayer.Builder(ctx, renderers)
        .setHandleAudioBecomingNoisy(true)
        .setWakeMode(C.WAKE_MODE_LOCAL)
        .build()
        .apply {
          addListener(listener)
        }
      player = exo
      val intent = Intent(ctx, MainActivity::class.java).apply {
        flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
      }
      val pendingIntent = PendingIntent.getActivity(
        ctx,
        0,
        intent,
        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
      )
      session = MediaSession.Builder(ctx, exo)
        .setSessionActivity(pendingIntent)
        .build()
      // The player can be created after the view has already attached to the
      // window, in which case the view's own bind never runs and the video
      // surface stays empty. Bind it here too, every time the session is made.
      FramePlayerViewFactory.current?.player = exo
    }
    return session!!
  }


  /**
   * Average luminance (0-1) of the top, centre and bottom thirds of the frame
   * on screen. Sampled on a throttle by [FramePlayerView]; the UI uses it to
   * pick a control palette that stays legible over whatever is behind it.
   */
  fun reportLuminance(top: Double, center: Double, bottom: Double) {
    scope.launch { events?.onLuminance(top, center, bottom) }
  }

  /** Pushes a typed error to Dart so the UI can show a message, never a crash. */
  fun reportError(code: String, detail: String, kind: String = "playback") {
    android.util.Log.e("FramePlayer", "$code: $detail")
    scope.launch {
      events?.onError(PlayerErrorMessage(code = code, message = detail, kind = kind))
    }
  }

  val exoPlayer: ExoPlayer?
    get() = player

  val isPlaying: Boolean
    get() = player?.isPlaying == true

  fun loadQueue(uris: List<String>, startIndex: Long, positionMs: Long) {
    val ctx = appContext
    if (ctx == null) {
      reportError("player_not_ready", "No application context: the player session was never created")
      return
    }
    ensureSession(ctx)
    val exo = player ?: return
    queueUris = uris
    currentIndex = startIndex.toInt().coerceIn(0, (uris.size - 1).coerceAtLeast(0))
    externalSubtitleUri = null
    abLoopStartMs = null
    abLoopEndMs = null
    cueSeen.clear()
    val items = uris.map { uri ->
      val parsed = Uri.parse(uri)
      val name = parsed.lastPathSegment?.substringAfterLast('/') ?: "Frame"
      MediaItem.Builder()
        .setUri(parsed)
        .setMediaMetadata(
          MediaMetadata.Builder()
            .setTitle(name)
            .setArtist("Frame")
            .build(),
        )
        .build()
    }
    exo.setMediaItems(items, currentIndex, positionMs)
    exo.prepare()
    exo.play()
    updateServiceState()
    pushState()
  }

  fun play() {
    player?.play()
    updateServiceState()
  }

  fun pause() {
    player?.pause()
    updateServiceState()
  }

  fun seekTo(positionMs: Long) {
    player?.seekTo(positionMs)
    pushState()
  }

  fun setSpeed(speed: Double) {
    val p = player ?: return
    applySpeed(p, speed.toFloat())
    pushState()
  }

  /**
   * Pitch correction. Media3's Sonic processor time-stretches the audio, so a
   * speed change keeps the voice at its natural pitch when the pitch parameter
   * stays at 1. Turning it off ties the pitch to the speed, the "chipmunk"
   * behaviour some people want for slow-motion study.
   */
  fun setPitchCorrection(enabled: Boolean) {
    pitchCorrection = enabled
    val p = player ?: return
    applySpeed(p, p.playbackParameters.speed)
    pushState()
  }

  private fun applySpeed(p: ExoPlayer, speed: Float) {
    p.playbackParameters = PlaybackParameters(
      speed,
      if (pitchCorrection) 1f else speed,
    )
  }

  /**
   * Audio only: the video track is disabled so the decoder stops drawing and
   * playback keeps running with the screen off.
   */
  fun setAudioOnly(enabled: Boolean) {
    // Off is the default and means "leave the player alone": rewriting
    // trackSelectionParameters on an already prepared player can force a full
    // track re-selection and drop the video renderer, so the call only lands
    // when the setting actually changes.
    if (audioOnly == enabled) return
    audioOnly = enabled
    val p = player ?: return
    p.trackSelectionParameters = p.trackSelectionParameters
      .buildUpon()
      .setTrackTypeDisabled(C.TRACK_TYPE_VIDEO, enabled)
      .build()
    pushState()
  }

  fun setVolume(volume: Double) {
    player?.volume = volume.toFloat().coerceIn(0f, 1f)
    pushState()
  }

  fun setScreenBrightness(value: Double) {
    brightness = value.toFloat().coerceIn(0.01f, 1f)
    onBrightnessChanged?.invoke(brightness)
  }

  fun currentBrightness(): Float = brightness

  fun setRepeatMode(mode: String) {
    val p = player ?: return
    p.repeatMode = when (mode) {
      "one" -> Player.REPEAT_MODE_ONE
      "all" -> Player.REPEAT_MODE_ALL
      else -> Player.REPEAT_MODE_OFF
    }
    pushState()
  }

  fun setAbLoop(startMs: Long?, endMs: Long?) {
    abLoopStartMs = startMs
    abLoopEndMs = endMs
    abLoopHandler.removeCallbacks(abLoopRunnable)
    if (startMs != null && endMs != null && player?.isPlaying == true) {
      abLoopHandler.postDelayed(abLoopRunnable, 100)
    }
  }

  fun selectTrack(trackId: String) {
    val p = player ?: return
    if (trackId == "subtitle_off") {
      p.trackSelectionParameters = p.trackSelectionParameters
        .buildUpon()
        .setTrackTypeDisabled(C.TRACK_TYPE_TEXT, true)
        .build()
      pushTracks()
      return
    }
    val (group, index, type) = findTrack(trackId) ?: return
    val override = TrackSelectionOverride(group.mediaTrackGroup, index)
    val builder = p.trackSelectionParameters.buildUpon()
    if (type == C.TRACK_TYPE_TEXT) {
      builder.setTrackTypeDisabled(C.TRACK_TYPE_TEXT, false)
    }
    builder.addOverride(override)
    p.trackSelectionParameters = builder.build()
    pushTracks()
  }

  fun loadExternalSubtitle(uri: String, language: String) {
    val p = player ?: return
    val index = p.currentMediaItemIndex
    val current = p.currentMediaItem ?: return
    val wasPlaying = p.isPlaying
    val position = p.currentPosition
    externalSubtitleUri = uri
    externalSubtitleLanguage = language.ifEmpty { "und" }
    val mime = subtitleMimeType(uri)
    val config = MediaItem.SubtitleConfiguration.Builder(Uri.parse(uri))
      .setMimeType(mime)
      .setLanguage(externalSubtitleLanguage)
      .setSelectionFlags(C.SELECTION_FLAG_DEFAULT)
      .build()
    val updated = current.buildUpon()
      .setSubtitleConfigurations(listOf(config))
      .build()
    p.replaceMediaItem(index, updated)
    p.seekTo(position)
    if (wasPlaying) p.play()
    pushTracks()
  }

  fun setNativeSubtitleVisible(visible: Boolean) {
    nativeSubtitleVisible = visible
    onNativeSubtitleVisibilityChanged?.invoke(visible)
  }

  fun currentNativeSubtitleVisible(): Boolean = nativeSubtitleVisible

  fun setRefreshRateMatch(enabled: Boolean) {
    refreshRateMatch = enabled
    if (!enabled) {
      lastFrameRate = 0.0
      onVideoFrameRate?.invoke(0.0)
    } else {
      val p = player ?: return
      pushFrameRate(p.currentTracks)
    }
  }

  private fun pushFrameRate(tracks: Tracks) {
    if (!refreshRateMatch) return
    var fps = 0.0
    for (group in tracks.groups) {
      if (group.type != C.TRACK_TYPE_VIDEO) continue
      for (i in 0 until group.length) {
        val format = group.getTrackFormat(i)
        val rate = format.frameRate.toDouble()
        if (rate > 0) {
          fps = rate
          break
        }
      }
      if (fps > 0) break
    }
    if (fps == lastFrameRate) return
    lastFrameRate = fps
    onVideoFrameRate?.invoke(fps)
  }

  fun setAspectMode(mode: String) {
    aspectMode = mode
    onAspectModeChanged?.invoke(mode)
  }

  fun currentAspectMode(): String = aspectMode

  fun next() {
    val p = player ?: return
    if (p.hasNextMediaItem()) {
      p.seekToNextMediaItem()
    }
  }

  fun previous() {
    val p = player ?: return
    if (p.hasPreviousMediaItem()) {
      p.seekToPreviousMediaItem()
    }
  }

  fun getState(): PlayerStateMessage {
    val p = player
    return if (p == null) {
      PlayerStateMessage(
        isPlaying = false,
        positionMs = 0,
        durationMs = 0,
        bufferedMs = 0,
        speed = 1.0,
        volume = 1.0,
        repeatMode = "off",
        isBuffering = false,
        hasNext = false,
        hasPrevious = false,
      )
    } else {
      val repeat = when (p.repeatMode) {
        Player.REPEAT_MODE_ONE -> "one"
        Player.REPEAT_MODE_ALL -> "all"
        else -> "off"
      }
      PlayerStateMessage(
        isPlaying = p.isPlaying,
        positionMs = p.currentPosition,
        durationMs = p.duration.coerceAtLeast(0),
        bufferedMs = p.bufferedPosition.coerceAtLeast(0),
        speed = p.playbackParameters.speed.toDouble(),
        volume = p.volume.toDouble(),
        repeatMode = repeat,
        isBuffering = p.playbackState == Player.STATE_BUFFERING,
        hasNext = p.hasNextMediaItem(),
        hasPrevious = p.hasPreviousMediaItem(),
      )
    }
  }

  fun getTracks(): List<TrackMessage> {
    val p = player ?: return emptyList()
    val out = mutableListOf<TrackMessage>()
    var audioIndex = 0
    var subtitleIndex = 0
    for (group in p.currentTracks.groups) {
      when (group.type) {
        C.TRACK_TYPE_AUDIO -> {
          for (i in 0 until group.length) {
            val format = group.getTrackFormat(i)
            out.add(
              TrackMessage(
                id = "audio_$audioIndex",
                kind = "audio",
                label = format.label ?: format.language ?: "Audio ${audioIndex + 1}",
                language = format.language ?: "und",
                isSelected = group.isSelected && group.isTrackSelected(i),
                isExternal = false,
              ),
            )
            audioIndex++
          }
        }
        C.TRACK_TYPE_TEXT -> {
          for (i in 0 until group.length) {
            val format = group.getTrackFormat(i)
            val isExternal = externalSubtitleUri != null &&
              format.language == externalSubtitleLanguage
            out.add(
              TrackMessage(
                id = "subtitle_$subtitleIndex",
                kind = "subtitle",
                label = format.label ?: format.language ?: "Subtitle ${subtitleIndex + 1}",
                language = format.language ?: "und",
                isSelected = group.isSelected && group.isTrackSelected(i),
                isExternal = isExternal,
              ),
            )
            subtitleIndex++
          }
        }
      }
    }
    return out
  }

  /** Player page disposed: keep playing in the background, else release. */
  fun releaseUi() {
    abLoopHandler.removeCallbacks(abLoopRunnable)
    // Restore the system brightness when leaving the player.
    onBrightnessChanged?.invoke(-1f)
    // Leaving the player stops playback and the foreground service. Audio that
    // keeps playing after the user closes the app is a bug, not a feature.
    stopService()
    releaseAll()
  }

  private fun stopService() {
    val ctx = appContext ?: return
    try {
      ctx.stopService(Intent(ctx, PlayerService::class.java))
    } catch (_: Throwable) {
      // Service already gone.
    }
  }

  fun releaseAll() {
    abLoopHandler.removeCallbacks(abLoopRunnable)
    stopService()
    player?.removeListener(listener)
    player?.release()
    player = null
    session?.release()
    session = null
    val ctx = appContext
    if (ctx != null) {
      ctx.stopService(Intent(ctx, PlayerService::class.java))
    }
  }

  fun pushState() {
    val state = getState()
    scope.launch { events?.onStateChanged(state) }
  }

  fun pushTracks() {
    val tracks = getTracks()
    scope.launch { events?.onTracksChanged(tracks) }
  }

  private fun updateServiceState() {
    val ctx = appContext ?: return
    val p = player ?: return
    if (p.isPlaying) {
      // MediaSessionService promotes itself to foreground when the
      // session is active; starting it is enough.
      ctx.startService(Intent(ctx, PlayerService::class.java))
    }
  }

  private fun findTrack(trackId: String): Triple<Tracks.Group, Int, Int>? {
    val p = player ?: return null
    var audioIndex = 0
    var subtitleIndex = 0
    for (group in p.currentTracks.groups) {
      when (group.type) {
        C.TRACK_TYPE_AUDIO -> {
          for (i in 0 until group.length) {
            if (trackId == "audio_$audioIndex") {
              return Triple(group, i, C.TRACK_TYPE_AUDIO)
            }
            audioIndex++
          }
        }
        C.TRACK_TYPE_TEXT -> {
          for (i in 0 until group.length) {
            if (trackId == "subtitle_$subtitleIndex") {
              return Triple(group, i, C.TRACK_TYPE_TEXT)
            }
            subtitleIndex++
          }
        }
      }
    }
    return null
  }

  private fun subtitleMimeType(uri: String): String {
    return when (uri.substringAfterLast('.', "").lowercase()) {
      "srt" -> "application/x-subrip"
      "vtt" -> "text/vtt"
      "ssa", "ass" -> "text/x-ssa"
      else -> "application/x-subrip"
    }
  }

  /** Maps a Media3 PlaybackException to the typed error codes in the brief. */
  private fun mapError(error: PlaybackException): Pair<String, String> {
    return when (error.errorCode) {
      PlaybackException.ERROR_CODE_DECODER_INIT_FAILED,
      -> "decoder_init_failed" to "decoder"
      PlaybackException.ERROR_CODE_DECODING_FORMAT_UNSUPPORTED,
      PlaybackException.ERROR_CODE_DECODING_FORMAT_EXCEEDS_CAPABILITIES,
      -> "unsupported_codec" to "decoder"
      PlaybackException.ERROR_CODE_PARSING_CONTAINER_MALFORMED,
      PlaybackException.ERROR_CODE_PARSING_MANIFEST_MALFORMED,
      -> "corrupt_file" to "playback"
      PlaybackException.ERROR_CODE_IO_FILE_NOT_FOUND,
      PlaybackException.ERROR_CODE_IO_NO_PERMISSION,
      PlaybackException.ERROR_CODE_IO_NETWORK_CONNECTION_FAILED,
      PlaybackException.ERROR_CODE_IO_NETWORK_CONNECTION_TIMEOUT,
      -> "file_unavailable" to "io"
      PlaybackException.ERROR_CODE_AUDIO_TRACK_INIT_FAILED,
      PlaybackException.ERROR_CODE_AUDIO_TRACK_WRITE_FAILED,
      -> "audio_output_changed" to "playback"
      PlaybackException.ERROR_CODE_DRM_DEVICE_REVOKED,
      PlaybackException.ERROR_CODE_DRM_LICENSE_ACQUISITION_FAILED,
      -> "drm_failed" to "drm"
      else -> "playback_unknown" to "unknown"
    }
  }
}
