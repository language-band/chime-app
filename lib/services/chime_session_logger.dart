import 'dart:developer' as developer;
import 'dart:io';

import 'package:chime/services/chime_app_support.dart';

/// Append-only session log under application support `logs/`.
///
/// Filenames use the process start time; only the 10 newest `.log` files are kept.
class ChimeSessionLogger {
  ChimeSessionLogger._();

  static const int _maxLogFiles = 10;
  static const String _logPrefix = 'chime_';

  static IOSink? _sink;
  static String? _logsDirectoryPath;
  static bool _didInitialize = false;

  /// Directory containing rotated `chime_*.log` files (under application support).
  static Future<String> ensureLogsDirectoryPath() async {
    if (_logsDirectoryPath != null) {
      return _logsDirectoryPath!;
    }
    final support = await getChimeApplicationSupportDirectory();
    final logsDir = Directory(
      '${support.path}${Platform.pathSeparator}logs',
    );
    await logsDir.create(recursive: true);
    _logsDirectoryPath = logsDir.path;
    return _logsDirectoryPath!;
  }

  static Future<void> initialize() async {
    if (_didInitialize) {
      return;
    }
    _didInitialize = true;
    try {
      final logsDirPath = await ensureLogsDirectoryPath();
      final logsDir = Directory(logsDirPath);
      await _pruneOldLogs(logsDir);
      final stamp = _startupFileStamp(DateTime.now());
      final file = File(
        '${logsDir.path}${Platform.pathSeparator}$_logPrefix$stamp.log',
      );
      _sink = file.openWrite(mode: FileMode.writeOnlyAppend);
      log('[boot] Session log file: $file');
    } catch (error, stackTrace) {
      _sink = null;
      developer.log(
        'ChimeSessionLogger.initialize failed',
        name: 'chime.session',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  static Future<void> _pruneOldLogs(Directory logsDir) async {
    final logs = <File>[];
    await for (final entity in logsDir.list()) {
      if (entity is! File) {
        continue;
      }
      final name = entity.uri.pathSegments.isNotEmpty
          ? entity.uri.pathSegments.last
          : entity.path.split(Platform.pathSeparator).last;
      if (!name.toLowerCase().endsWith('.log')) {
        continue;
      }
      if (!name.startsWith(_logPrefix)) {
        continue;
      }
      logs.add(entity);
    }
    if (logs.length < _maxLogFiles) {
      return;
    }
    logs.sort((File a, File b) {
      final ma = a.lastModifiedSync();
      final mb = b.lastModifiedSync();
      return mb.compareTo(ma);
    });
    for (var i = _maxLogFiles - 1; i < logs.length; i++) {
      try {
        await logs[i].delete();
      } catch (_) {}
    }
  }

  /// Local time, filesystem-safe, sortable.
  static String _startupFileStamp(DateTime local) {
    String two(int n) => n.toString().padLeft(2, '0');
    String three(int n) => n.toString().padLeft(3, '0');
    return '${local.year}${two(local.month)}${two(local.day)}_'
        '${two(local.hour)}${two(local.minute)}${two(local.second)}_'
        '${three(local.millisecond)}';
  }

  static void log(
    String message, {
    Object? error,
    StackTrace? stackTrace,
  }) {
    final sink = _sink;
    if (sink == null) {
      return;
    }
    final ts = DateTime.now().toIso8601String();
    final buffer = StringBuffer('$ts $message\n');
    if (error != null) {
      buffer.writeln(error);
    }
    if (stackTrace != null) {
      buffer.writeln(stackTrace);
    }
    try {
      sink.write(buffer.toString());
      sink.flush();
    } catch (e, st) {
      developer.log(
        'ChimeSessionLogger.log write failed',
        name: 'chime.session',
        error: e,
        stackTrace: st,
      );
    }
  }

}
