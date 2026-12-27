/// Immutable domain entities.
///
/// Plain Dart immutable classes (final fields, const constructors,
/// copyWith, value equality). No code generation is used for entities on
/// purpose: the model surface stays explicit and reviewable, and no
/// build step can silently change equality semantics.
library;

/// A video known to the library.
///
/// Identity is the stable local UUID [id] plus the content URI [uri].
/// The URI may become unresolvable (file moved/deleted, permission
/// revoked) — in that case [isAvailable] is false and the row is kept
/// until the user removes it. Files are never silently deleted.
class Video {
  const Video({
    required this.id,
    required this.uri,
    required this.name,
    required this.duration,
    required this.sizeBytes,
    this.width,
    this.height,
    required this.addedAt,
    this.isAvailable = true,
    this.progressMs = 0,
    this.isFavorite = false,
  });

  final String id;
  final String uri;
  final String name;
  final Duration duration;
  final int sizeBytes;
  final int? width;
  final int? height;
  final DateTime addedAt;

  /// False when the content URI can no longer be resolved.
  final bool isAvailable;

  /// Last known playback position (0 when never played).
  final int progressMs;

  final bool isFavorite;

  /// Playback progress as 0.0 - 1.0.
  double get progressFraction {
    if (duration.inMilliseconds <= 0) return 0;
    return (progressMs / duration.inMilliseconds).clamp(0.0, 1.0);
  }

  /// File extension in lower case, without the dot (e.g. `mp4`).
  String get extension {
    final int dot = name.lastIndexOf('.');
    if (dot < 0 || dot == name.length - 1) return '';
    return name.substring(dot + 1).toLowerCase();
  }

  Video copyWith({
    String? id,
    String? uri,
    String? name,
    Duration? duration,
    int? sizeBytes,
    int? width,
    int? height,
    DateTime? addedAt,
    bool? isAvailable,
    int? progressMs,
    bool? isFavorite,
  }) {
    return Video(
      id: id ?? this.id,
      uri: uri ?? this.uri,
      name: name ?? this.name,
      duration: duration ?? this.duration,
      sizeBytes: sizeBytes ?? this.sizeBytes,
      width: width ?? this.width,
      height: height ?? this.height,
      addedAt: addedAt ?? this.addedAt,
      isAvailable: isAvailable ?? this.isAvailable,
      progressMs: progressMs ?? this.progressMs,
      isFavorite: isFavorite ?? this.isFavorite,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Video &&
          id == other.id &&
          uri == other.uri &&
          name == other.name &&
          duration == other.duration &&
          sizeBytes == other.sizeBytes &&
          width == other.width &&
          height == other.height &&
          addedAt == other.addedAt &&
          isAvailable == other.isAvailable &&
          progressMs == other.progressMs &&
          isFavorite == other.isFavorite;

  @override
  int get hashCode => Object.hash(
        id,
        uri,
        name,
        duration,
        sizeBytes,
        width,
        height,
        addedAt,
        isAvailable,
        progressMs,
        isFavorite,
      );
}

/// A user-selected folder (SAF tree URI).
class VideoFolder {
  const VideoFolder({
    required this.id,
    required this.uri,
    required this.name,
    this.videoCount = 0,
    this.totalSizeBytes = 0,
    this.totalDurationMs = 0,
    this.hidden = false,
  });

  final String id;
  final String uri;
  final String name;
  final int videoCount;
  final int totalSizeBytes;

  /// Sum of the durations of the videos indexed from this folder.
  final int totalDurationMs;

  Duration get totalDuration => Duration(milliseconds: totalDurationMs);
  final bool hidden;

  VideoFolder copyWith({
    String? id,
    String? uri,
    String? name,
    int? videoCount,
    int? totalSizeBytes,
    int? totalDurationMs,
    bool? hidden,
  }) {
    return VideoFolder(
      id: id ?? this.id,
      uri: uri ?? this.uri,
      name: name ?? this.name,
      videoCount: videoCount ?? this.videoCount,
      totalSizeBytes: totalSizeBytes ?? this.totalSizeBytes,
      totalDurationMs: totalDurationMs ?? this.totalDurationMs,
      hidden: hidden ?? this.hidden,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is VideoFolder &&
          id == other.id &&
          uri == other.uri &&
          name == other.name &&
          videoCount == other.videoCount &&
          totalSizeBytes == other.totalSizeBytes &&
          hidden == other.hidden;

  @override
  int get hashCode =>
      Object.hash(id, uri, name, videoCount, totalSizeBytes, hidden);
}

/// A playlist. Smart playlists (Favorites, Unfinished) are computed,
/// never edited by hand — [isSmart] marks them.
class Playlist {
  const Playlist({
    required this.id,
    required this.name,
    required this.createdAt,
    this.isSmart = false,
    this.videoIds = const <String>[],
  });

  final String id;
  final String name;
  final DateTime createdAt;
  final bool isSmart;

  /// Ordered member video ids.
  final List<String> videoIds;

  Playlist copyWith({
    String? id,
    String? name,
    DateTime? createdAt,
    bool? isSmart,
    List<String>? videoIds,
  }) {
    return Playlist(
      id: id ?? this.id,
      name: name ?? this.name,
      createdAt: createdAt ?? this.createdAt,
      isSmart: isSmart ?? this.isSmart,
      videoIds: videoIds ?? this.videoIds,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Playlist &&
          id == other.id &&
          name == other.name &&
          createdAt == other.createdAt &&
          isSmart == other.isSmart;

  @override
  int get hashCode => Object.hash(id, name, createdAt, isSmart);
}

/// A timestamp bookmark with an optional short note.
class Bookmark {
  const Bookmark({
    required this.id,
    required this.videoId,
    required this.timeMs,
    this.note = '',
  });

  final String id;
  final String videoId;
  final int timeMs;
  final String note;

  Bookmark copyWith({
    String? id,
    String? videoId,
    int? timeMs,
    String? note,
  }) {
    return Bookmark(
      id: id ?? this.id,
      videoId: videoId ?? this.videoId,
      timeMs: timeMs ?? this.timeMs,
      note: note ?? this.note,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Bookmark &&
          id == other.id &&
          videoId == other.videoId &&
          timeMs == other.timeMs &&
          note == other.note;

  @override
  int get hashCode => Object.hash(id, videoId, timeMs, note);
}

/// A timestamp-based learning note (free text).
class VideoNote {
  const VideoNote({
    required this.id,
    required this.videoId,
    required this.timeMs,
    required this.text,
  });

  final String id;
  final String videoId;
  final int timeMs;
  final String text;

  VideoNote copyWith({
    String? id,
    String? videoId,
    int? timeMs,
    String? text,
  }) {
    return VideoNote(
      id: id ?? this.id,
      videoId: videoId ?? this.videoId,
      timeMs: timeMs ?? this.timeMs,
      text: text ?? this.text,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is VideoNote &&
          id == other.id &&
          videoId == other.videoId &&
          timeMs == other.timeMs &&
          text == other.text;

  @override
  int get hashCode => Object.hash(id, videoId, timeMs, text);
}

/// One history entry (a play session).
class HistoryEntry {
  const HistoryEntry({
    required this.id,
    required this.videoId,
    required this.playedAt,
    this.positionMs = 0,
  });

  final String id;
  final String videoId;
  final DateTime playedAt;
  final int positionMs;
}

/// Audio/subtitle track exposed by the native player.
class MediaTrack {
  const MediaTrack({
    required this.id,
    required this.kind,
    required this.label,
    required this.language,
    this.isSelected = false,
    this.isExternal = false,
  });

  final String id;

  /// `audio` or `subtitle`.
  final String kind;
  final String label;
  final String language;
  final bool isSelected;

  /// True for user-loaded external subtitle files.
  final bool isExternal;

  MediaTrack copyWith({bool? isSelected}) {
    return MediaTrack(
      id: id,
      kind: kind,
      label: label,
      language: language,
      isSelected: isSelected ?? this.isSelected,
      isExternal: isExternal,
    );
  }
}
