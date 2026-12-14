import 'dart:convert';

import 'app_failure.dart';

/// Turns the three kinds of error this app actually sees into the one type the
/// screen understands. Every function here is total: it always answers, because
/// a mapper that can throw is another failure path with no model.
class FailureMapper {
  const FailureMapper();

  /// An HTTP status, plus the body if there was one.
  AppFailure fromHttp(int status, {String? body}) {
    final detail = _detailFrom(body);
    return switch (status) {
      401 || 403 => AuthFailure(hint: 'status $status ${detail ?? ''}'.trim()),
      404 => NotFoundFailure(hint: 'status 404'),
      409 => ConflictFailure(hint: 'status 409 ${detail ?? ''}'.trim()),
      422 || 400 => ValidationFailure(
        field: _fieldFrom(body),
        hint: 'status $status ${detail ?? ''}'.trim(),
      ),
      >= 500 => ServerFailure(
        status: status,
        hint: 'status $status ${detail ?? ''}'.trim(),
      ),
      _ => UnknownFailure(hint: 'status $status ${detail ?? ''}'.trim()),
    };
  }

  /// A database error. The codes here are the shapes sqflite and friends use:
  /// a unique constraint, a full disk, a locked database.
  AppFailure fromDatabase(Object error) {
    final text = error.toString().toLowerCase();
    if (text.contains('unique constraint') ||
        text.contains('unique_violation')) {
      return ConflictFailure(hint: 'database: unique constraint');
    }
    if (text.contains('database is locked') || text.contains('busy')) {
      return const ServerFailure(hint: 'database: locked');
    }
    if (text.contains('disk is full') ||
        text.contains('disk full') ||
        text.contains('no space') ||
        text.contains('sqlite_full')) {
      return const StorageFailure(full: true, hint: 'database: disk full');
    }
    return StorageFailure(hint: 'database: ${error.runtimeType}');
  }

  /// A platform channel error: a code and a message from the native side.
  AppFailure fromPlatform(String code, {String? message}) {
    if (code == 'UNAVAILABLE') {
      return PlatformFailure(
        code: code,
        hint: 'platform UNAVAILABLE ${message ?? ''}'.trim(),
      );
    }
    if (code == 'PERMISSION_DENIED') {
      return PlatformFailure(
        code: code,
        hint: 'platform PERMISSION_DENIED ${message ?? ''}'.trim(),
      );
    }
    return PlatformFailure(code: code, hint: 'platform $code');
  }

  /// Anything that got this far, which means a path nobody mapped.
  AppFailure fromUnknown(Object error) =>
      UnknownFailure(hint: 'unmapped: ${error.runtimeType}');

  /// The provider's message, kept for the log and never for the screen.
  static String? _detailFrom(String? body) {
    if (body == null || body.trim().isEmpty) {
      return null;
    }
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, Object?>) {
        final error = decoded['error'];
        if (error is Map<String, Object?> && error['message'] is String) {
          return error['message']! as String;
        }
        if (decoded['message'] is String) {
          return decoded['message']! as String;
        }
      }
    } on FormatException {
      return null;
    }
    return null;
  }

  static String? _fieldFrom(String? body) {
    if (body == null) {
      return null;
    }
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, Object?>) {
        final error = decoded['error'];
        if (error is Map<String, Object?> && error['field'] is String) {
          return error['field']! as String;
        }
      }
    } on FormatException {
      return null;
    }
    return null;
  }
}
