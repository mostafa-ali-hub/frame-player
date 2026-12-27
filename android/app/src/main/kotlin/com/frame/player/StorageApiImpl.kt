package com.frame.player

import android.content.Context
import android.content.Intent
import android.media.MediaMetadataRetriever
import android.net.Uri
import android.provider.DocumentsContract
import androidx.activity.result.ActivityResultLauncher
import androidx.activity.result.contract.ActivityResultContracts
import androidx.documentfile.provider.DocumentFile
import androidx.fragment.app.FragmentActivity
import kotlin.coroutines.resume
import kotlinx.coroutines.suspendCancellableCoroutine

/**
 * SAF pickers owned by MainActivity.
 *
 * Launchers must be registered before the activity starts; MainActivity
 * creates this object in onCreate and passes it to [StorageApiImpl].
 * Results are delivered via suspendCancellableCoroutine, matching the
 * Pigeon `@async` methods.
 */
class SafPickers(activity: FragmentActivity) {

  private var videoCallback: ((List<Uri>) -> Unit)? = null
  private var subtitleCallback: ((Uri?) -> Unit)? = null
  private var folderCallback: ((Uri?) -> Unit)? = null

  private val pickVideosLauncher: ActivityResultLauncher<Array<String>> =
    activity.registerForActivityResult(
      ActivityResultContracts.OpenMultipleDocuments(),
    ) { uris -> videoCallback?.invoke(uris) }

  private val pickSubtitleLauncher: ActivityResultLauncher<Array<String>> =
    activity.registerForActivityResult(
      ActivityResultContracts.OpenDocument(),
    ) { uri -> subtitleCallback?.invoke(uri) }

  private val pickFolderLauncher: ActivityResultLauncher<Uri?> =
    activity.registerForActivityResult(
      ActivityResultContracts.OpenDocumentTree(),
    ) { uri -> folderCallback?.invoke(uri) }

  fun pickVideos(onResult: (List<Uri>) -> Unit) {
    videoCallback = onResult
    pickVideosLauncher.launch(arrayOf("video/*"))
  }

  fun pickSubtitle(onResult: (Uri?) -> Unit) {
    subtitleCallback = onResult
    pickSubtitleLauncher.launch(
      arrayOf(
        "application/x-subrip",
        "text/vtt",
        "text/x-ssa",
        "text/plain",
      ),
    )
  }

  fun pickFolder(onResult: (Uri?) -> Unit) {
    folderCallback = onResult
    pickFolderLauncher.launch(null)
  }
}

/**
 * Pigeon [StorageApi] implementation — Storage Access Framework only.
 *
 * No filesystem paths, no MANAGE_EXTERNAL_STORAGE, no media-store
 * scanning without the user's explicit picker choice. Persistent URI
 * permissions are taken for every picked document/tree so the app can
 * reopen files after a restart.
 */
class StorageApiImpl(
  private val context: Context,
  private val pickers: SafPickers,
) : StorageApi {

  private val contentResolver get() = context.contentResolver

  override fun readTextFile(uri: String, maxBytes: Long): String {
    return try {
      val limit = maxBytes.coerceIn(1L, 8L * 1024 * 1024).toInt()
      context.contentResolver.openInputStream(Uri.parse(uri))?.use { stream ->
        val bytes = stream.readNBytes(limit)
        String(bytes, Charsets.UTF_8)
      } ?: ""
    } catch (_: Throwable) {
      ""
    }
  }

  override suspend fun pickVideoFiles(): List<DocumentInfoMessage> {
    val uris = suspendCancellableCoroutine<List<Uri>> { cont ->
      pickers.pickVideos { picked ->
        if (cont.isActive) cont.resume(picked)
      }
    }
    return uris.mapNotNull { uri ->
      takePersistablePermission(uri)
      documentInfo(uri)
    }
  }

  /**
   * A subtitle file sitting next to the video with the same base name.
   *
   * SAF gives us the video's document id; the sibling list comes from the same
   * tree. When the folder was never granted (the video was opened through a
   * single-file pick), the query returns nothing and the caller falls back to
   * the manual picker.
   */
  override fun findSidecarSubtitle(videoUri: String): String? {
    return try {
      val uri = Uri.parse(videoUri)
      val docId = DocumentsContract.getDocumentId(uri)
      val parentId = docId.substringBeforeLast('/', "")
      if (parentId.isEmpty()) return null
      val baseName = docId.substringAfterLast('/').substringBeforeLast('.')
      val treeDocId = parentId.substringBefore('/', parentId)
      val treeUri = DocumentsContract.buildTreeDocumentUri(uri.authority, treeDocId)
      val childrenUri = DocumentsContract.buildChildDocumentsUriUsingTree(
        treeUri,
        parentId,
      )
      val projection = arrayOf(
        DocumentsContract.Document.COLUMN_DOCUMENT_ID,
        DocumentsContract.Document.COLUMN_DISPLAY_NAME,
      )
      contentResolver.query(childrenUri, projection, null, null, null)?.use { c ->
        while (c.moveToNext()) {
          val name = c.getString(1) ?: continue
          val ext = name.substringAfterLast('.', "").lowercase()
          if (ext !in setOf("srt", "vtt", "ass", "ssa")) continue
          if (name.substringBeforeLast('.') != baseName) continue
          return DocumentsContract.buildDocumentUriUsingTree(
            treeUri,
            c.getString(0),
          ).toString()
        }
        null
      }
    } catch (_: Throwable) {
      null
    }
  }

  override suspend fun pickSubtitleFile(): DocumentInfoMessage? {
    val uri = suspendCancellableCoroutine<Uri?> { cont ->
      pickers.pickSubtitle { picked ->
        if (cont.isActive) cont.resume(picked)
      }
    } ?: return null
    takePersistablePermission(uri)
    return documentInfo(uri)
  }

  override suspend fun pickFolder(): FolderScanResult? {
    val treeUri = suspendCancellableCoroutine<Uri?> { cont ->
      pickers.pickFolder { picked ->
        if (cont.isActive) cont.resume(picked)
      }
    } ?: return null
    takePersistablePermission(treeUri)
    val videos = listVideosInFolder(treeUri.toString())
    val name = DocumentFile.fromTreeUri(context, treeUri)?.name
      ?: treeUri.lastPathSegment
      ?: "Folder"
    return FolderScanResult(
      uri = treeUri.toString(),
      name = name,
      videoCount = videos.size.toLong(),
      totalSizeBytes = videos.sumOf { it.sizeBytes },
      videos = videos,
    )
  }

  override suspend fun listVideosInFolder(treeUri: String): List<DocumentInfoMessage> {
    val tree = DocumentFile.fromTreeUri(context, Uri.parse(treeUri))
      ?: return emptyList()
    val out = mutableListOf<DocumentInfoMessage>()
    scanTree(tree, out)
    return out
  }

  override fun getDocumentInfo(uri: String): DocumentInfoMessage? {
    return documentInfo(Uri.parse(uri))
  }

  override fun hasPersistedPermission(uri: String): Boolean {
    val parsed = Uri.parse(uri)
    return contentResolver.persistedUriPermissions.any { perm ->
      perm.uri == parsed && perm.isReadPermission
    }
  }

  override fun releasePermission(uri: String) {
    try {
      contentResolver.releasePersistableUriPermission(
        Uri.parse(uri),
        Intent.FLAG_GRANT_READ_URI_PERMISSION,
      )
    } catch (e: SecurityException) {
      // Already released or never granted — not an error.
    }
  }

  private fun takePersistablePermission(uri: Uri) {
    try {
      contentResolver.takePersistableUriPermission(
        uri,
        Intent.FLAG_GRANT_READ_URI_PERMISSION,
      )
    } catch (e: SecurityException) {
      // The picker already grants a transient permission; the
      // persistable one is best-effort (some providers refuse it).
    }
  }

  /** Depth-first scan of a tree, video files only. */
  private fun scanTree(
    dir: DocumentFile,
    out: MutableList<DocumentInfoMessage>,
  ) {
    val children = try {
      dir.listFiles()
    } catch (e: Exception) {
      return
    }
    for (child in children) {
      if (child.isDirectory) {
        scanTree(child, out)
      } else if (child.isFile && isVideoMime(child.type)) {
        documentInfo(child.uri)?.let { out.add(it) }
      }
    }
  }

  private fun isVideoMime(mime: String?): Boolean {
    if (mime == null) return false
    return mime.startsWith("video/") ||
      mime == "application/octet-stream" // some providers report generic
  }

  /** Metadata for one document; duration/resolution via retriever. */
  private fun documentInfo(uri: Uri): DocumentInfoMessage? {
    val doc = try {
      DocumentFile.fromSingleUri(context, uri)
    } catch (e: Exception) {
      null
    } ?: return null
    val name = doc.name ?: uri.lastPathSegment ?: "Video"
    val size = if (doc.length() >= 0) doc.length() else 0L
    val mime = doc.type ?: "video/*"
    var durationMs = -1L
    var width = 0L
    var height = 0L
    try {
      val retriever = MediaMetadataRetriever()
      try {
        retriever.setDataSource(context, uri)
        val duration = retriever.extractMetadata(
          MediaMetadataRetriever.METADATA_KEY_DURATION,
        )?.toLongOrNull()
        if (duration != null) durationMs = duration
        width = retriever.extractMetadata(
          MediaMetadataRetriever.METADATA_KEY_VIDEO_WIDTH,
        )?.toLongOrNull() ?: 0L
        height = retriever.extractMetadata(
          MediaMetadataRetriever.METADATA_KEY_VIDEO_HEIGHT,
        )?.toLongOrNull() ?: 0L
      } finally {
        retriever.release()
      }
    } catch (e: Exception) {
      // Unreadable/corrupt file: metadata stays unknown (-1/0).
    }
    return DocumentInfoMessage(
      uri = uri.toString(),
      name = name,
      sizeBytes = size,
      mimeType = mime,
      durationMs = durationMs,
      width = width,
      height = height,
    )
  }
}
