package com.frame.player

import android.content.Context
import android.content.Intent
import android.media.MediaMetadataRetriever
import android.net.Uri
import android.provider.DocumentsContract
import androidx.documentfile.provider.DocumentFile
import java.io.File
import java.security.MessageDigest
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.sync.Semaphore
import kotlinx.coroutines.sync.withPermit
import kotlinx.coroutines.withContext

/**
 * Pigeon [ThumbnailApi] implementation.
 *
 * Thumbnails are extracted with MediaMetadataRetriever on a background
 * thread (bounded concurrency: 2 at a time), stored as JPEGs in the app
 * cache directory, and evicted oldest-first when the total exceeds the
 * configured limit (default 200 MB, sketch page 16).
 */
class ThumbnailApiImpl(context: Context) : ThumbnailApi {

  private val appContext: Context = context.applicationContext

  private val cacheDir = File(appContext.cacheDir, "thumbnails").apply {
    mkdirs()
  }

  private val semaphore = Semaphore(2)

  @Volatile
  private var limitBytes: Long = 200L * 1024L * 1024L

  override suspend fun getThumbnail(uri: String, timeMs: Long, maxWidth: Long): String {
    return withContext(Dispatchers.IO) {
      semaphore.withPermit {
        val file = cacheFile(uri, timeMs, maxWidth)
        if (file.exists() && file.length() > 0) {
          file.setLastModified(System.currentTimeMillis())
          return@withContext file.absolutePath
        }
        val bitmap = try {
          val retriever = MediaMetadataRetriever()
          try {
            retriever.setDataSource(appContext, Uri.parse(uri))
            retriever.getFrameAtTime(
              timeMs * 1000,
              MediaMetadataRetriever.OPTION_CLOSEST_SYNC,
            )
          } finally {
            retriever.release()
          }
        } catch (e: Exception) {
          null
        } ?: return@withContext ""
        val scaled = if (bitmap.width > maxWidth) {
          val ratio = maxWidth.toFloat() / bitmap.width
          android.graphics.Bitmap.createScaledBitmap(
            bitmap,
            maxWidth.toInt(),
            (bitmap.height * ratio).toInt(),
            true,
          )
        } else {
          bitmap
        }
        try {
          file.outputStream().use { out ->
            scaled.compress(android.graphics.Bitmap.CompressFormat.JPEG, 85, out)
          }
          if (scaled != bitmap) bitmap.recycle()
          enforceLimit()
          file.absolutePath
        } catch (e: Exception) {
          ""
        } finally {
          if (scaled != bitmap) scaled.recycle()
        }
      }
    }
  }

  override fun clearCache() {
    cacheDir.listFiles()?.forEach { it.delete() }
  }

  override fun cacheSizeBytes(): Long {
    return cacheDir.listFiles()
      ?.sumOf { it.length() }
      ?: 0L
  }

  override fun setCacheLimitBytes(limitBytes: Long) {
    this.limitBytes = limitBytes.coerceAtLeast(10L * 1024L * 1024L)
    enforceLimit()
  }

  private fun cacheFile(uri: String, timeMs: Long, maxWidth: Long): File {
    val digest = MessageDigest.getInstance("SHA-256")
    val key = "$uri|$timeMs|$maxWidth".toByteArray(Charsets.UTF_8)
    val hash = digest.digest(key).joinToString("") { "%02x".format(it) }
    return File(cacheDir, "$hash.jpg")
  }

  /** Deletes oldest files until the cache fits the limit. */
  private fun enforceLimit() {
    val files = cacheDir.listFiles() ?: return
    var total = files.sumOf { it.length() }
    if (total <= limitBytes) return
    files.sortedBy { it.lastModified() }.forEach { file ->
      if (total <= limitBytes) return
      total -= file.length()
      file.delete()
    }
  }
}
