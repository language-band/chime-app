// ignore_for_file: avoid_print -- debug-only stdout for macOS Terminal / Xcode.
import 'dart:async';
import 'dart:developer' as developer;
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:chime/app/chime_runtime_config.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

/// Desktop pronunciation; logs under name `chime.audio` and [print]s so macOS
/// failures are visible in Terminal / Xcode even when [debugPrint] is quiet.
class PronunciationService {
  PronunciationService({
    this.runtimeConfig = ChimeRuntimeConfig.current,
  }) {
    _player.setReleaseMode(ReleaseMode.stop);
    _eventSubscription = _player.eventStream.listen(
      _onPlayerEvent,
      onError: _onPlayerStreamError,
    );
    _initTts();
  }

  final AudioPlayer _player = AudioPlayer();
  final FlutterTts _tts = FlutterTts();
  final ChimeRuntimeConfig runtimeConfig;
  late final StreamSubscription<AudioEvent> _eventSubscription;
  int _playRequestId = 0;
  bool _disposed = false;
  Completer<void>? _stopCompleter;

  void _onPlayerEvent(AudioEvent event) {
    switch (event.eventType) {
      case AudioEventType.log:
        final msg = event.logMessage;
        if (msg != null && msg.isNotEmpty) {
          _diag('audioplayers: $msg');
        }
        break;
      case AudioEventType.prepared:
      case AudioEventType.duration:
      case AudioEventType.complete:
      case AudioEventType.seekComplete:
        break;
    }
  }

  void _onPlayerStreamError(Object error, StackTrace stackTrace) {
    _diag('event stream error', error, stackTrace);
  }

  Future<void> _initTts() async {
    try {
      await _tts.setSharedInstance(true);
      await _tts.setIosAudioCategory(
        IosTextToSpeechAudioCategory.playback,
        [
          IosTextToSpeechAudioCategoryOptions.allowBluetooth,
          IosTextToSpeechAudioCategoryOptions.allowBluetoothA2DP,
          IosTextToSpeechAudioCategoryOptions.mixWithOthers,
        ],
        IosTextToSpeechAudioMode.voicePrompt,
      );
      await _tts.awaitSpeakCompletion(true);
    } catch (e, st) {
      _diag('TTS init failed', e, st);
    }
  }

  /// [developer.log] always; [print] only in debug builds (release users use session logs).
  void _diag(String message, [Object? error, StackTrace? stackTrace]) {
    final buffer = StringBuffer('chime.audio: $message');
    if (error != null) {
      buffer.write(' | $error');
    }
    final line = buffer.toString();
    developer.log(
      message,
      name: 'chime.audio',
      error: error,
      stackTrace: stackTrace,
    );
    if (runtimeConfig.enableDebugDiagnostics) {
      print(line);
      if (stackTrace != null) {
        print('chime.audio stack: $stackTrace');
      }
    }
  }

  Future<bool> play(String? pronunciationAudioPath, {String? word}) async {
    final requestId = ++_playRequestId;

    // Wait for any ongoing stop() to finish before starting a new playback.
    if (_stopCompleter != null) {
      await _stopCompleter!.future;
    }

    final normalizedPath = pronunciationAudioPath?.trim() ?? '';

    if (normalizedPath.isEmpty) {
      if (word == null) return false;
      return _speakWithTts(word, requestId);
    }

    // Stop any currently playing audio.
    _stopCompleter = Completer<void>();
    await _player.stop();
    _stopCompleter!.complete();
    _stopCompleter = null;

    // Check if this request is still valid.
    if (_disposed || requestId != _playRequestId) {
      return false;
    }

    final uri = Uri.tryParse(normalizedPath);
    if (uri != null && (uri.scheme == 'http' || uri.scheme == 'https')) {
      try {
        await _player.play(UrlSource(normalizedPath));
        if (_disposed || requestId != _playRequestId) {
          return false;
        }
        return true;
      } catch (e, st) {
        _diag('Url playback threw', e, st);
        if (word == null) return false;
        return _speakWithTts(word, requestId);
      }
    }

    if (uri != null && uri.scheme == 'file') {
      return _playLocalFile(uri.toFilePath(), requestId, word: word);
    }

    return _playLocalFile(normalizedPath, requestId, word: word);
  }

  Future<bool> _playLocalFile(String path, int requestId, {String? word}) async {
    final file = File(path);
    if (!file.existsSync()) {
      if (!_looksLikeFilesystemPath(path)) {
        try {
          await _player.play(AssetSource(path.replaceAll('\\', '/')));
          if (_disposed || requestId != _playRequestId) {
            return false;
          }
          return true;
        } catch (e, st) {
          _diag('Asset playback threw', e, st);
          if (word == null) return false;
          return _speakWithTts(word, requestId);
        }
      }
      _diag('local file missing: $path');
      if (word == null) return false;
      return _speakWithTts(word, requestId);
    }

    final absolute = file.absolute;
    final mime = _mimeTypeForAudioPath(absolute.path);
    _diag(
      'local file ok, size=${absolute.lengthSync()} bytes, mime=$mime, '
      'abs=${absolute.path}',
    );

    if (Platform.isMacOS) {
      // On macOS, try UrlSource first (file:// URL).
      try {
        await _player.play(UrlSource(absolute.uri.toString()));
        if (_disposed || requestId != _playRequestId) {
          return false;
        }
        return true;
      } catch (e, st) {
        _diag('macOS UrlSource(file://) threw', e, st);
      }
      // UrlSource failed; reset player and try DeviceFileSource.
      try {
        await _player.stop();
        await Future.delayed(const Duration(milliseconds: 100));
        await _player.play(
          DeviceFileSource(absolute.path, mimeType: mime),
        );
        if (_disposed || requestId != _playRequestId) {
          return false;
        }
        return true;
      } catch (e, st) {
        _diag('macOS DeviceFileSource threw', e, st);
      }
      // DeviceFileSource also failed; reset and try BytesSource.
      try {
        await _player.stop();
        await Future.delayed(const Duration(milliseconds: 100));
        final bytes = await absolute.readAsBytes();
        await _player.play(
          BytesSource(bytes, mimeType: mime ?? 'audio/mpeg'),
        );
        if (_disposed || requestId != _playRequestId) {
          return false;
        }
        return true;
      } catch (e, st) {
        _diag('macOS BytesSource threw', e, st);
        return false;
      }
    }

    try {
      await _player.play(DeviceFileSource(absolute.path, mimeType: mime));
      if (_disposed || requestId != _playRequestId) {
        return false;
      }
      return true;
    } catch (e, st) {
      _diag('DeviceFileSource threw', e, st);
      return false;
    }
  }

  Future<bool> _speakWithTts(String word, int requestId) async {
    if (_disposed || requestId != _playRequestId) {
      return false;
    }
    // On macOS, we must stop any ongoing TTS before speaking again, otherwise
    // the second speak() call silently fails.
    try {
      await _tts.stop();
    } catch (_) {}
    if (_disposed || requestId != _playRequestId) {
      return false;
    }
    try {
      await _tts.speak(word);
      if (_disposed || requestId != _playRequestId) {
        return false;
      }
      return true;
    } catch (e, st) {
      _diag('TTS speak threw', e, st);
      return false;
    }
  }

  String? _mimeTypeForAudioPath(String path) {
    final lower = path.toLowerCase();
    if (lower.endsWith('.mp3')) {
      return 'audio/mpeg';
    }
    if (lower.endsWith('.m4a') || lower.endsWith('.mp4')) {
      return 'audio/mp4';
    }
    if (lower.endsWith('.wav')) {
      return 'audio/wav';
    }
    if (lower.endsWith('.aac')) {
      return 'audio/aac';
    }
    if (lower.endsWith('.ogg')) {
      return 'audio/ogg';
    }
    return null;
  }

  bool _looksLikeFilesystemPath(String path) {
    if (path.startsWith('/') || path.startsWith(r'\\')) {
      return true;
    }
    if (path.length >= 2 && path[1] == ':') {
      return true;
    }
    return false;
  }

  Future<void> stop() async {
    _playRequestId++;
    if (_stopCompleter != null) {
      await _stopCompleter!.future;
      return;
    }
    _stopCompleter = Completer<void>();
    await _player.stop();
    _stopCompleter!.complete();
    _stopCompleter = null;
  }

  Future<void> dispose() async {
    _disposed = true;
    _playRequestId++;
    await _eventSubscription.cancel();
    await _player.dispose();
    try {
      await _tts.stop();
    } catch (_) {}
  }
}
