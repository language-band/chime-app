import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:chime/domain/chime_models.dart';
import 'package:chime/domain/repositories.dart';
import 'package:chime/services/managed_dictionary_storage.dart';

/// [DictionaryRepository] implementation that reads exclusively from local
/// dictionary.json files. No backend API calls.
///
/// Supports all playback modes: sequential, randomSequence, randomPick.
/// Manages per-settings in-memory index and prefetches the next entry.
class LocalDictionaryRepository implements DictionaryRepository {
  LocalDictionaryRepository({
    required ManagedDictionaryStorage managedDictionaryStorage,
  }) : _managedDictionaryStorage = managedDictionaryStorage;

  final ManagedDictionaryStorage _managedDictionaryStorage;
  final Random _random = Random();

  bool _initialized = false;

  /// In-memory index for sequential playback.
  final Map<String, int> _sequentialIndices = {};

  /// Pre-generated random order for randomSequence playback.
  final Map<String, List<int>> _randomSequenceOrders = {};
  final Map<String, int> _randomSequenceCursors = {};

  /// Memory cache for loaded dictionary records.
  /// Key: cache key derived from settings, Value: list of records.
  final Map<String, List<Map<String, dynamic>>> _recordCache = {};

  /// Prefetch state: buffered next entry to eliminate wait time.
  Map<String, dynamic>? _prefetchedRecord;
  bool _isPrefetching = false;
  ChimeSettings? _lastSettings;

  Future<void> _ensureInitialized() async {
    if (_initialized) return;
    try {
      await _managedDictionaryStorage
          .ensureInitialized()
          .timeout(const Duration(seconds: 5));
    } catch (_) {
      // Continue anyway — we'll return null on failures
    }
    _initialized = true;
  }

  String _cacheKey(ChimeSettings settings) {
    final folder = settings.localDictionaryMode ==
            LocalDictionaryMode.bundledAsset
        ? settings.managedDictionaryFolder.trim()
        : '';
    return '${settings.learningLanguage.assetCode}-'
        '${settings.nativeLanguage.assetCode}|'
        '$folder|'
        '${settings.localDictionaryFilePath}';
  }

  // -------------------------------------------------------------------------
  // DictionaryRepository implementation
  // -------------------------------------------------------------------------

  @override
  Future<ChimeEntry?> fetchNextEntry(ChimeSettings settings) async {
    await _ensureInitialized();

    // If we have a prefetched entry and settings match, return it immediately.
    if (_prefetchedRecord != null && _settingsMatch(_lastSettings, settings)) {
      final result = _recordToEntry(_prefetchedRecord!);
      _prefetchedRecord = null;
      _prefetch(settings);
      return result;
    }

    // No prefetched entry — fetch and then prefetch next.
    final result = await _doFetch(settings);
    _prefetch(settings);
    return result;
  }

  bool _settingsMatch(ChimeSettings? a, ChimeSettings? b) {
    if (a == null || b == null) return false;
    return a.wordPlaybackMode == b.wordPlaybackMode &&
        a.localDictionaryMode == b.localDictionaryMode &&
        a.managedDictionaryFolder == b.managedDictionaryFolder &&
        a.localDictionaryFilePath == b.localDictionaryFilePath &&
        a.nativeLanguage == b.nativeLanguage &&
        a.learningLanguage == b.learningLanguage;
  }

  /// Prefetch the next entry in background without blocking.
  Future<void> _prefetch(ChimeSettings settings) async {
    if (_isPrefetching) return;
    _isPrefetching = true;
    _lastSettings = settings;
    try {
      await Future.delayed(const Duration(milliseconds: 100));
      _prefetchedRecord = await _fetchRecord(settings);
    } catch (_) {
      _prefetchedRecord = null;
    } finally {
      _isPrefetching = false;
    }
  }

  Future<ChimeEntry?> _doFetch(ChimeSettings settings) async {
    final record = await _fetchRecord(settings);
    return record == null ? null : _recordToEntry(record);
  }

  Future<Map<String, dynamic>?> _fetchRecord(ChimeSettings settings) async {
    final key = _cacheKey(settings);

    // Ensure records are loaded for this settings key.
    if (!_recordCache.containsKey(key)) {
      await _loadRecords(settings, key);
    }

    final records = _recordCache[key];
    if (records == null || records.isEmpty) return null;

    final index = _nextIndex(settings, key, records.length);
    return records[index];
  }

  Future<void> _loadRecords(ChimeSettings settings, String key) async {
    try {
      // Handle custom file mode first.
      if (settings.localDictionaryMode == LocalDictionaryMode.customFile &&
          settings.localDictionaryFilePath.trim().isNotEmpty) {
        try {
          final content =
              await _readFile(settings.localDictionaryFilePath.trim());
          final decoded = json.decode(content);
          if (decoded is List) {
            _recordCache[key] =
                decoded.whereType<Map<String, dynamic>>().toList();
            return;
          }
        } catch (_) {
          // Fall through to managed dictionary.
        }
      }

      // Load from managed dictionaries.
      await _managedDictionaryStorage.ensureInitialized();
      final jsonPaths =
          await _managedDictionaryStorage.listManagedDictionaryJsonPaths(
        nativeLanguage: settings.nativeLanguage,
        learningLanguage: settings.learningLanguage,
        dictionaryFolderFilter: settings.localDictionaryMode ==
                LocalDictionaryMode.bundledAsset
            ? settings.managedDictionaryFolder
            : '',
      );

      if (jsonPaths.isEmpty) {
        _recordCache[key] = <Map<String, dynamic>>[];
        return;
      }

      final records = <Map<String, dynamic>>[];
      for (final jsonPath in jsonPaths) {
        try {
          final content = await _readFile(jsonPath);
          final decoded = json.decode(content);
          if (decoded is List) {
            records.addAll(decoded.whereType<Map<String, dynamic>>());
          }
        } catch (_) {}
      }
      _recordCache[key] = records;
    } catch (_) {
      _recordCache[key] = <Map<String, dynamic>>[];
    }
  }

  Future<String> _readFile(String path) async {
    final file = File(path);
    if (await file.exists()) {
      return file.readAsString();
    }
    // Fallback: try relative to managed source root.
    final root = await _managedDictionaryStorage.getManagedDataSourceRoot();
    final resolved = File('${root.path}${Platform.pathSeparator}$path');
    if (await resolved.exists()) {
      return resolved.readAsString();
    }
    throw Exception('File not found: $path');
  }

  /// Returns the next index based on playback mode.
  int _nextIndex(ChimeSettings settings, String key, int length) {
    if (length == 0) return 0;

    switch (settings.wordPlaybackMode) {
      case WordPlaybackMode.randomPick:
        return _random.nextInt(length);

      case WordPlaybackMode.randomSequence:
        final order = _randomSequenceOrders.putIfAbsent(key, () {
          final l = List<int>.generate(length, (i) => i);
          l.shuffle(_random);
          return l;
        });
        final cursor = _randomSequenceCursors[key] ?? 0;
        if (cursor >= order.length) {
          final l = List<int>.generate(length, (i) => i);
          l.shuffle(_random);
          _randomSequenceOrders[key] = l;
          _randomSequenceCursors[key] = 0; // Reset to 0 so we start from the beginning
          return order[0];
        }
        _randomSequenceCursors[key] = cursor + 1;
        return order[cursor];

      case WordPlaybackMode.sequential:
        final idx = _sequentialIndices[key] ?? 0;
        _sequentialIndices[key] = (idx + 1) % length;
        return idx;
    }
  }

  ChimeEntry _recordToEntry(Map<String, dynamic> record) {
    // Sanitize the word field: remove embedded metadata patterns like
    // [sound:cambridge-...] that some dictionary exports incorrectly embed.
    final rawWord = (record['word'] as String? ?? '').trim();
    final cleanedWord = rawWord.replaceAll(RegExp(r'\[sound:[^\]]+\]'), '').trim();

    return ChimeEntry(
      word: cleanedWord.isEmpty ? rawWord : cleanedWord,
      phonetic: (record['phonetic'] as String? ?? '').trim(),
      translation: (record['translation'] as String? ?? '').trim(),
      example: (record['example'] as String? ?? '').trim(),
      pronunciationAudioPath: record['pronunciationAudioPath'] as String? ??
          record['pronunciation_audio_path'] as String? ??
          record['audio'] as String?,
      sourceType: ChimeSourceType.localDictionary,
    );
  }

  @override
  Future<void> reportInteraction(
    ChimeEntry entry,
    ChimeInteraction interaction,
    ChimeSettings settings,
  ) async {
    // Local-only: no-op. Interaction tracking is removed in offline mode.
  }
}


