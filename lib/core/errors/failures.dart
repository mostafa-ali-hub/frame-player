/// Typed domain failures.
///
/// The UI never sees raw exceptions or stack traces. Every failure maps to
/// a user-friendly, localized message in the presentation layer
/// (see [Failure.messageKey]).
library;

/// Base class for all domain failures.
sealed class Failure {
  const Failure();

  /// Localization key used by the UI to render a friendly message.
  String get messageKey;

  /// Optional technical detail for local diagnostics only.
  /// Never shown to the user and never sent anywhere.
  String? get detail => null;
}

/// The video file cannot be opened or decoded.
class PlaybackFailure extends Failure {
  const PlaybackFailure(this.kind, {this.detail});

  final PlaybackFailureKind kind;

  @override
  final String? detail;

  @override
  String get messageKey => switch (kind) {
        PlaybackFailureKind.unsupportedCodec =>
          'error_unsupported_codec',
        PlaybackFailureKind.corruptFile => 'error_corrupt_file',
        PlaybackFailureKind.decoderInitFailed =>
          'error_decoder_init_failed',
        PlaybackFailureKind.hardwareDecoderFailed =>
          'error_hardware_decoder_failed',
        PlaybackFailureKind.audioOutputChanged =>
          'error_audio_output_changed',
        PlaybackFailureKind.unknown => 'error_playback_unknown',
      };
}

enum PlaybackFailureKind {
  unsupportedCodec,
  corruptFile,
  decoderInitFailed,
  hardwareDecoderFailed,
  audioOutputChanged,
  unknown,
}

/// A referenced file is missing, moved, or no longer accessible.
class FileUnavailableFailure extends Failure {
  const FileUnavailableFailure({this.detail});

  @override
  final String? detail;

  @override
  String get messageKey => 'error_file_unavailable';
}

/// The user revoked a storage permission (SAF grant).
class PermissionRevokedFailure extends Failure {
  const PermissionRevokedFailure({this.detail});

  @override
  final String? detail;

  @override
  String get messageKey => 'error_permission_revoked';
}

/// Not enough storage for the requested operation (e.g. thumbnail cache).
class StorageFullFailure extends Failure {
  const StorageFullFailure({this.detail});

  @override
  final String? detail;

  @override
  String get messageKey => 'error_storage_full';
}

/// A subtitle file is invalid or cannot be parsed.
class SubtitleFailure extends Failure {
  const SubtitleFailure({this.detail});

  @override
  final String? detail;

  @override
  String get messageKey => 'error_subtitle_invalid';
}

/// Local database error.
class DatabaseFailure extends Failure {
  const DatabaseFailure({this.detail});

  @override
  final String? detail;

  @override
  String get messageKey => 'error_database';
}

/// Unexpected native platform error (Pigeon channel).
class PlatformFailure extends Failure {
  const PlatformFailure({this.detail});

  @override
  final String? detail;

  @override
  String get messageKey => 'error_platform';
}

/// Input validation failed (e.g. empty playlist name).
class ValidationFailure extends Failure {
  const ValidationFailure(this.messageKey, {this.detail});

  @override
  final String messageKey;

  @override
  final String? detail;
}

/// Maps a [Failure] to a localized string via AppLocalizations.
/// Kept here so the mapping is centralized and testable.
String failureMessageKey(Failure failure) => failure.messageKey;
