import 'dart:convert';
import 'dart:developer' as developer;
import 'dart:io';

import 'package:chime/domain/chime_models.dart';
import 'package:chime/services/chime_session_logger.dart';
import 'package:chime/services/dictionary_directory_resolver.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/services.dart';

class ManagedDictionaryStorage {
  ManagedDictionaryStorage({
    required DictionaryDirectoryResolver directoryResolver,
  }) : _directoryResolver = directoryResolver;

  static const String _dictionaryFileName = 'dictionary.json';
  static const String _resourceDirectoryName = 'resource';

  final DictionaryDirectoryResolver _directoryResolver;
  bool _didEnsureInitialized = false;

  Future<void> ensureInitialized() async {
    if (_didEnsureInitialized) {
      return;
    }
    _didEnsureInitialized = true;
    if (!_directoryResolver.shouldExtractBundledAssets) {
      ChimeSessionLogger.log(
        '[dictionary] Using workspace data directory (skip bundled extract)',
      );
      return;
    }

    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    final assetPaths = manifest
        .listAssets()
        .where((path) => path.startsWith('data/'))
        .toList(growable: false)
      ..sort(ManagedDictionaryStorage._compareDataAssetsForCopyOrder);
    if (assetPaths.isEmpty) {
      ChimeSessionLogger.log('[dictionary] No data/ assets in manifest (skip extract)');
      return;
    }

    final root = await getManagedDataWriteRoot();
    var extractFailures = 0;
    for (final assetPath in assetPaths) {
      final relativePath = assetPath.substring('data/'.length);
      final destination = File(
        '${root.path}${Platform.pathSeparator}${_normalizeToPlatformPath(relativePath)}',
      );
      try {
        if (await destination.exists()) {
          continue;
        }
        await destination.parent.create(recursive: true);
        final bytes = await rootBundle.load(assetPath);
        await destination.writeAsBytes(
          bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes),
          flush: true,
        );
      } catch (error, stackTrace) {
        extractFailures++;
        // Windows: MAX_PATH / AV / locked files must not block dictionary.json
        // or the rest of the managed library bootstrap.
        developer.log(
          'Failed to extract bundled data asset (skipped): $assetPath',
          name: 'chime.dictionary',
          error: error,
          stackTrace: stackTrace,
        );
      }
    }
    if (extractFailures > 0) {
      ChimeSessionLogger.log(
        '[dictionary] Bundled extract finished with $extractFailures failure(s); '
        'see chime.dictionary in DevTools for details',
      );
    } else {
      ChimeSessionLogger.log(
        '[dictionary] Bundled extract finished (${assetPaths.length} asset path(s))',
      );
    }
  }

  Future<Directory> getManagedDataSourceRoot() async {
    return _directoryResolver.getManagedSourceRoot();
  }

  Future<Directory> getManagedDataWriteRoot() async {
    return _directoryResolver.getManagedWriteRoot();
  }

  Future<List<String>> listManagedDictionaryJsonPaths({
    required ChimeLanguage nativeLanguage,
    required ChimeLanguage learningLanguage,
    String dictionaryFolderFilter = '',
  }) async {
    await ensureInitialized();
    final languageDirectory = _languageDirectory(
      await getManagedDataSourceRoot(),
      learningLanguage,
      nativeLanguage,
    );
    if (!await languageDirectory.exists()) {
      return const <String>[];
    }

    final jsonPaths = <String>[];
    final normalizedFilter = dictionaryFolderFilter.trim();
    await for (final entity in languageDirectory.list(followLinks: false)) {
      if (entity is! Directory) {
        continue;
      }
      if (normalizedFilter.isNotEmpty) {
        final folderName = entity.path.split(Platform.pathSeparator).last;
        if (folderName.toLowerCase() != normalizedFilter.toLowerCase()) {
          continue;
        }
      }
      final package = await _readDictionaryPackage(entity);
      if (package != null) {
        jsonPaths.add(package.jsonFile.path);
      }
    }
    jsonPaths.sort();
    return jsonPaths;
  }

  /// Subfolder names under the language pair directory that contain
  /// [dictionary.json] (e.g. CET4, TOEIC900). Does not create directories.
  Future<List<String>> listManagedDictionaryFolderNames({
    required ChimeLanguage nativeLanguage,
    required ChimeLanguage learningLanguage,
  }) async {
    await ensureInitialized();
    final languageDir = _languageDirectory(
      await getManagedDataSourceRoot(),
      learningLanguage,
      nativeLanguage,
    );
    if (!await languageDir.exists()) {
      return const <String>[];
    }
    final names = <String>[];
    await for (final entity in languageDir.list(followLinks: false)) {
      if (entity is! Directory) {
        continue;
      }
      final package = await _readDictionaryPackage(entity);
      if (package != null) {
        names.add(entity.path.split(Platform.pathSeparator).last);
      }
    }
    names.sort();
    return names;
  }

  Directory _languageDirectory(
    Directory managedDataRoot,
    ChimeLanguage learningLanguage,
    ChimeLanguage nativeLanguage,
  ) {
    return Directory(
      '${managedDataRoot.path}${Platform.pathSeparator}'
      '${_languageDirectoryName(learningLanguage, nativeLanguage)}',
    );
  }

  /// Imports from a folder the user chose in the system picker (recommended on
  /// macOS sandbox: grants access to `dictionary.json` and sibling `resource/`).
  Future<String> importLocalDictionaryFromDirectory({
    required String sourceDirectoryPath,
    required ChimeLanguage nativeLanguage,
    required ChimeLanguage learningLanguage,
  }) async {
    final directory = Directory(sourceDirectoryPath);
    if (!await directory.exists()) {
      throw FileSystemException(
        'Dictionary folder does not exist.',
        sourceDirectoryPath,
      );
    }
    final jsonFile = await _requireDictionaryJsonFile(directory);
    await _requireResourceDirectory(directory);
    return importLocalDictionaryFile(
      sourceJsonPath: jsonFile.path,
      nativeLanguage: nativeLanguage,
      learningLanguage: learningLanguage,
    );
  }

  Future<String> importLocalDictionaryFile({
    required String sourceJsonPath,
    required ChimeLanguage nativeLanguage,
    required ChimeLanguage learningLanguage,
  }) async {
    final sourceFile = File(sourceJsonPath);
    if (!await sourceFile.exists()) {
      throw FileSystemException('Dictionary file does not exist.', sourceJsonPath);
    }
    final sourceDirectory = sourceFile.parent;
    await _requireDictionaryJsonFile(sourceDirectory);
    final sourceResourceDirectory = await _requireResourceDirectory(
      sourceDirectory,
    );

    final dictionaryName = _sanitizeName(_suggestDictionaryName(sourceFile));
    final destinationDirectory = await _dictionaryDirectory(
      nativeLanguage: nativeLanguage,
      learningLanguage: learningLanguage,
      dictionaryName: dictionaryName,
    );

    if (await destinationDirectory.exists()) {
      await destinationDirectory.delete(recursive: true);
    }
    await destinationDirectory.create(recursive: true);

    final destinationJson = File(
      '${destinationDirectory.path}${Platform.pathSeparator}$_dictionaryFileName',
    );
    await sourceFile.copy(destinationJson.path);

    final destinationResourceDirectory = Directory(
      '${destinationDirectory.path}${Platform.pathSeparator}$_resourceDirectoryName',
    );
    await _copyDirectory(
      source: sourceResourceDirectory,
      destination: destinationResourceDirectory,
    );

    return destinationJson.path;
  }

  Future<String> saveOfficialDictionary({
    required List<dynamic> payload,
    required String catalogId,
    required ChimeLanguage nativeLanguage,
    required ChimeLanguage learningLanguage,
  }) async {
    final dictionaryName = _sanitizeName(catalogId);
    final destinationDirectory = await _dictionaryDirectory(
      nativeLanguage: nativeLanguage,
      learningLanguage: learningLanguage,
      dictionaryName: dictionaryName,
    );
    if (!await destinationDirectory.exists()) {
      await destinationDirectory.create(recursive: true);
    }
    await Directory(
      '${destinationDirectory.path}${Platform.pathSeparator}$_resourceDirectoryName',
    ).create(recursive: true);

    final file = File(
      '${destinationDirectory.path}${Platform.pathSeparator}$_dictionaryFileName',
    );
    const encoder = JsonEncoder.withIndent('  ');
    await file.writeAsString(encoder.convert(payload), flush: true);
    return file.path;
  }

  Future<String?> pickAndImportDictionaryFile({
    required ChimeLanguage nativeLanguage,
    required ChimeLanguage learningLanguage,
  }) async {
    final directoryPath = await getDirectoryPath(
      confirmButtonText: 'Choose folder',
    );
    if (directoryPath == null || directoryPath.trim().isEmpty) {
      return null;
    }
    return importLocalDictionaryFromDirectory(
      sourceDirectoryPath: directoryPath.trim(),
      nativeLanguage: nativeLanguage,
      learningLanguage: learningLanguage,
    );
  }

  Future<bool> isManagedPath(String filePath) async {
    final managedRoot = await getManagedDataWriteRoot();
    final normalizedRoot = _normalizeForComparison(managedRoot.path);
    final normalizedFilePath = _normalizeForComparison(filePath);
    return normalizedFilePath.startsWith('$normalizedRoot${Platform.pathSeparator}') ||
        normalizedFilePath == normalizedRoot;
  }

  Future<Directory> getLanguageDirectory({
    required ChimeLanguage nativeLanguage,
    required ChimeLanguage learningLanguage,
  }) async {
    final root = await getManagedDataWriteRoot();
    final languageDirectory = _languageDirectory(
      root,
      learningLanguage,
      nativeLanguage,
    );
    if (!await languageDirectory.exists()) {
      await languageDirectory.create(recursive: true);
    }
    return languageDirectory;
  }

  Future<Directory> _dictionaryDirectory({
    required ChimeLanguage nativeLanguage,
    required ChimeLanguage learningLanguage,
    required String dictionaryName,
  }) async {
    final languageDirectory = await getLanguageDirectory(
      nativeLanguage: nativeLanguage,
      learningLanguage: learningLanguage,
    );
    return Directory(
      '${languageDirectory.path}${Platform.pathSeparator}$dictionaryName',
    );
  }

  Future<int> _copyDirectory({
    required Directory source,
    required Directory destination,
    bool overwriteExisting = true,
  }) async {
    await destination.create(recursive: true);
    var copiedFileCount = 0;
    await for (final entity in source.list(recursive: true, followLinks: false)) {
      final relativePath = entity.path.substring(source.path.length + 1);
      final destinationPath =
          '${destination.path}${Platform.pathSeparator}$relativePath';
      if (entity is Directory) {
        await Directory(destinationPath).create(recursive: true);
        continue;
      }
      if (entity is File) {
        final file = File(destinationPath);
        if (!overwriteExisting && await file.exists()) {
          continue;
        }
        await file.parent.create(recursive: true);
        await entity.copy(file.path);
        copiedFileCount++;
      }
    }
    return copiedFileCount;
  }

  Future<_DictionaryPackage?> _readDictionaryPackage(Directory directory) async {
    final jsonFile = File(
      '${directory.path}${Platform.pathSeparator}$_dictionaryFileName',
    );
    final resourceDirectory = Directory(
      '${directory.path}${Platform.pathSeparator}$_resourceDirectoryName',
    );
    if (!await jsonFile.exists() || !await resourceDirectory.exists()) {
      return null;
    }
    return _DictionaryPackage(
      directory: directory,
      jsonFile: jsonFile,
      resourceDirectory: resourceDirectory,
    );
  }

  Future<File> _requireDictionaryJsonFile(Directory directory) async {
    final file = File(
      '${directory.path}${Platform.pathSeparator}$_dictionaryFileName',
    );
    if (!await file.exists()) {
      throw FileSystemException(
        'The selected folder must contain dictionary.json.',
        directory.path,
      );
    }
    return file;
  }

  Future<Directory> _requireResourceDirectory(Directory directory) async {
    final resourceDirectory = Directory(
      '${directory.path}${Platform.pathSeparator}$_resourceDirectoryName',
    );
    if (!await resourceDirectory.exists()) {
      throw FileSystemException(
        'The selected folder must contain a resource directory.',
        directory.path,
      );
    }
    return resourceDirectory;
  }

  String _languageDirectoryName(
    ChimeLanguage learningLanguage,
    ChimeLanguage nativeLanguage,
  ) {
    return '${learningLanguage.assetCode}-${nativeLanguage.assetCode}';
  }

  String _basenameWithoutExtension(String path) {
    final normalized = path.replaceAll('\\', '/');
    final lastSegment = normalized.split('/').last;
    final dotIndex = lastSegment.lastIndexOf('.');
    if (dotIndex <= 0) {
      return lastSegment;
    }
    return lastSegment.substring(0, dotIndex);
  }

  String _suggestDictionaryName(File sourceFile) {
    final fileName = _basenameWithoutExtension(sourceFile.path);
    if (fileName.toLowerCase() != 'dictionary') {
      return fileName;
    }
    final parentPath = sourceFile.parent.path.replaceAll('\\', '/');
    final parentName = parentPath.split('/').last.trim();
    return parentName.isEmpty ? fileName : parentName;
  }

  String _sanitizeName(String value) {
    final normalized = value.trim().replaceAll(RegExp(r'[<>:"/\\|?*]+'), '_');
    return normalized.isEmpty ? 'dictionary' : normalized;
  }

  String _normalizeToPlatformPath(String relativePath) {
    if (Platform.pathSeparator == '/') {
      return relativePath.replaceAll('\\', '/');
    }
    return relativePath.replaceAll('/', Platform.pathSeparator);
  }

  /// Copy [dictionary.json] trees before deep [resource/] trees so default
  /// word lists work even if some long audio paths fail on Windows.
  static int _compareDataAssetsForCopyOrder(String a, String b) {
    final aDict = a.endsWith('dictionary.json') ? 0 : 1;
    final bDict = b.endsWith('dictionary.json') ? 0 : 1;
    if (aDict != bDict) {
      return aDict.compareTo(bDict);
    }
    return a.compareTo(b);
  }

  String _normalizeForComparison(String path) {
    return path.replaceAll('/', Platform.pathSeparator).toLowerCase();
  }
}

class _DictionaryPackage {
  const _DictionaryPackage({
    required this.directory,
    required this.jsonFile,
    required this.resourceDirectory,
  });

  final Directory directory;
  final File jsonFile;
  final Directory resourceDirectory;
}
