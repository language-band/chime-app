import 'dart:io';

import 'package:chime/domain/chime_models.dart';
import 'package:chime/services/managed_dictionary_storage.dart';

/// Offline-only dictionary management service.
/// All operations are local — no remote API calls.
class DictionaryManagementService {
  DictionaryManagementService({
    required ManagedDictionaryStorage managedDictionaryStorage,
  }) : _managedDictionaryStorage = managedDictionaryStorage;

  final ManagedDictionaryStorage _managedDictionaryStorage;

  Future<void> ensureManagedLibraryReady() {
    return _managedDictionaryStorage.ensureInitialized();
  }

  Future<List<String>> listManagedDictionaryFolderNames({
    required ChimeLanguage nativeLanguage,
    required ChimeLanguage learningLanguage,
  }) {
    return _managedDictionaryStorage.listManagedDictionaryFolderNames(
      nativeLanguage: nativeLanguage,
      learningLanguage: learningLanguage,
    );
  }

  Future<String?> importLocalDictionaryFile({
    required ChimeLanguage nativeLanguage,
    required ChimeLanguage learningLanguage,
  }) {
    return _managedDictionaryStorage.pickAndImportDictionaryFile(
      nativeLanguage: nativeLanguage,
      learningLanguage: learningLanguage,
    );
  }

  Future<String?> migrateCustomDictionaryPath({
    required String sourcePath,
    required ChimeLanguage nativeLanguage,
    required ChimeLanguage learningLanguage,
  }) async {
    final normalizedSourcePath = sourcePath.trim();
    if (normalizedSourcePath.isEmpty) {
      return null;
    }
    if (await _managedDictionaryStorage.isManagedPath(normalizedSourcePath)) {
      return normalizedSourcePath;
    }
    final sourceDirectory = normalizedSourcePath.endsWith('.json')
        ? File(normalizedSourcePath).parent.path
        : normalizedSourcePath;
    return _managedDictionaryStorage.importLocalDictionaryFromDirectory(
      sourceDirectoryPath: sourceDirectory,
      nativeLanguage: nativeLanguage,
      learningLanguage: learningLanguage,
    );
  }
}
