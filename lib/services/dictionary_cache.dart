import 'dart:convert';
import 'dart:io';

import 'package:chime/domain/chime_models.dart';
import 'package:chime/services/local_cache_service.dart';

/// Caches dictionary entries to local JSON files.
///
/// Path: data/cache/dictionary_{language_pair}.json
class DictionaryCache implements LocalCacheService<List<ChimeEntry>> {
  DictionaryCache({required String cacheRoot}) : _cacheRoot = cacheRoot;

  final String _cacheRoot;

  static const String _cacheSubDir = 'dictionary';

  String _cacheFilePath(String languagePair) {
    return '$_cacheRoot$_cacheSubDir/_$languagePair.json';
  }

  @override
  Future<List<ChimeEntry>?> get(String key) async {
    final file = File(_cacheFilePath(key));
    if (!await file.exists()) {
      return null;
    }
    try {
      final contents = await file.readAsString();
      final decoded = jsonDecode(contents);
      final list = decoded is List ? decoded : null;
      if (list == null) return null;
      return list
          .whereType<Map<String, dynamic>>()
          .map((item) => _chimeEntryFromJson(item))
          .toList();
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> set(String key, List<ChimeEntry> value) async {
    final file = File(_cacheFilePath(key));
    await file.parent.create(recursive: true);
    final encoded = jsonEncode(value.map(_chimeEntryToJson).toList());
    await file.writeAsString(encoded, flush: true);
  }

  @override
  Future<void> delete(String key) async {
    final file = File(_cacheFilePath(key));
    if (await file.exists()) {
      await file.delete();
    }
  }

  @override
  Future<void> clear() async {
    final dir = Directory(_cacheRoot);
    if (!await dir.exists()) return;
    await for (final entity in dir.list()) {
      if (entity is File && entity.path.contains(_cacheSubDir)) {
        await entity.delete();
      }
    }
  }

  ChimeEntry _chimeEntryFromJson(Map<String, dynamic> json) {
    return ChimeEntry(
      word: (json['word'] as String? ?? '').trim(),
      phonetic: (json['phonetic'] as String? ?? '').trim(),
      translation: (json['translation'] as String? ?? '').trim(),
      example: (json['example'] as String? ?? '').trim(),
      pronunciationAudioPath: json['pronunciationAudioPath'] as String?,
      sourceId: json['sourceId'] as String?,
      sourceType: _sourceTypeFromString(json['sourceType'] as String?),
    );
  }

  Map<String, dynamic> _chimeEntryToJson(ChimeEntry entry) {
    return <String, dynamic>{
      'word': entry.word,
      'phonetic': entry.phonetic,
      'translation': entry.translation,
      'example': entry.example,
      if (entry.pronunciationAudioPath != null)
        'pronunciationAudioPath': entry.pronunciationAudioPath,
      if (entry.sourceId != null) 'sourceId': entry.sourceId,
      'sourceType': entry.sourceType.storageValue,
    };
  }

  ChimeSourceType _sourceTypeFromString(String? value) {
    return ChimeSourceType.values.firstWhere(
      (item) => item.storageValue == value,
      orElse: () => ChimeSourceType.localDictionary,
    );
  }

  /// Convenience method to build a cache key from language pair.
  static String languagePairKey(ChimeLanguage native, ChimeLanguage learning) {
    return '${learning.assetCode}-${native.assetCode}';
  }
}
