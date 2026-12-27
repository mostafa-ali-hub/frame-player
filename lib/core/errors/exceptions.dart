/// Low-level exceptions thrown by the data layer.
///
/// These are internal only. The data layer converts them to [Failure]
/// objects before they reach the domain/presentation layers.
library;

import 'package:frame/core/errors/failures.dart';

/// Thrown when a platform channel call fails unexpectedly.
class NativeException implements Exception {
  const NativeException(this.message, {this.code});

  final String message;
  final String? code;

  @override
  String toString() => 'NativeException($code): $message';
}

/// Thrown when a database operation fails.
class LocalDatabaseException implements Exception {
  const LocalDatabaseException(this.message);

  final String message;

  @override
  String toString() => 'LocalDatabaseException: $message';
}

/// Thrown when a content URI can no longer be resolved
/// (file moved, renamed, deleted, or permission revoked).
class UnresolvableUriException implements Exception {
  const UnresolvableUriException(this.uri);

  final String uri;

  @override
  String toString() => 'UnresolvableUriException: $uri';
}

/// Converts a low-level [Exception] into a typed [Failure].
Failure failureFromException(Object error) {
  if (error is Failure) return error;
  if (error is UnresolvableUriException) {
    return FileUnavailableFailure(detail: error.uri);
  }
  if (error is NativeException) {
    return PlatformFailure(detail: error.message);
  }
  if (error is LocalDatabaseException) {
    return DatabaseFailure(detail: error.message);
  }
  return PlatformFailure(detail: error.toString());
}
