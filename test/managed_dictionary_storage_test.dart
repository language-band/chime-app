import 'dart:io';

import 'package:chime/app/chime_runtime_config.dart';
import 'package:chime/domain/chime_models.dart';
import 'package:chime/services/dictionary_directory_resolver.dart';
import 'package:chime/services/managed_dictionary_storage.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ManagedDictionaryStorage', () {
    late Directory tempDir;
    late Directory sourceRoot;
    late Directory writeRoot;
    late ManagedDictionaryStorage storage;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('chime_dict_test_');
      sourceRoot = Directory('${tempDir.path}\\source');
      writeRoot = Directory('${tempDir.path}\\write');
      await sourceRoot.create(recursive: true);
      await writeRoot.create(recursive: true);
      storage = ManagedDictionaryStorage(
        directoryResolver: _FakeDictionaryDirectoryResolver(
          sourceRoot: sourceRoot,
          writeRoot: writeRoot,
        ),
      );
    });

    tearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    test('lists only folders that contain dictionary.json and resource', () async {
      await _createDictionaryPackage(sourceRoot, 'EN-CN', 'CET4');
      await _createDictionaryDirectory(
        sourceRoot,
        'EN-CN',
        'CET6',
        withDictionaryJson: true,
        withResource: false,
      );
      await _createDictionaryDirectory(
        sourceRoot,
        'EN-CN',
        'TOEIC900',
        withDictionaryJson: false,
        withResource: true,
      );

      final names = await storage.listManagedDictionaryFolderNames(
        nativeLanguage: ChimeLanguage.chinese,
        learningLanguage: ChimeLanguage.english,
      );

      expect(names, <String>['CET4']);
    });

    test('import rejects folders without resource directory', () async {
      final invalidDirectory = await _createDictionaryDirectory(
        tempDir,
        'imports',
        'broken',
        withDictionaryJson: true,
        withResource: false,
      );

      expect(
        () => storage.importLocalDictionaryFromDirectory(
          sourceDirectoryPath: invalidDirectory.path,
          nativeLanguage: ChimeLanguage.chinese,
          learningLanguage: ChimeLanguage.english,
        ),
        throwsA(isA<FileSystemException>()),
      );
    });

    test('saveOfficialDictionary creates resource directory for validity', () async {
      final savedPath = await storage.saveOfficialDictionary(
        payload: <dynamic>[
          <String, dynamic>{'word': 'alpha'},
        ],
        catalogId: 'OfficialSet',
        nativeLanguage: ChimeLanguage.chinese,
        learningLanguage: ChimeLanguage.english,
      );

      final savedFile = File(savedPath);
      final resourceDirectory = Directory(
        '${savedFile.parent.path}${Platform.pathSeparator}resource',
      );

      expect(await savedFile.exists(), isTrue);
      expect(await resourceDirectory.exists(), isTrue);
    });
  });
}

Future<void> _createDictionaryPackage(
  Directory root,
  String languagePair,
  String folderName,
) async {
  await _createDictionaryDirectory(
    root,
    languagePair,
    folderName,
    withDictionaryJson: true,
    withResource: true,
  );
}

Future<Directory> _createDictionaryDirectory(
  Directory root,
  String parentFolder,
  String folderName, {
  required bool withDictionaryJson,
  required bool withResource,
}) async {
  final packageDirectory = Directory(
    '${root.path}${Platform.pathSeparator}$parentFolder'
    '${Platform.pathSeparator}$folderName',
  );
  await packageDirectory.create(recursive: true);
  if (withDictionaryJson) {
    final file = File(
      '${packageDirectory.path}${Platform.pathSeparator}dictionary.json',
    );
    await file.writeAsString('[{"word":"hello"}]');
  }
  if (withResource) {
    await Directory(
      '${packageDirectory.path}${Platform.pathSeparator}resource',
    ).create(recursive: true);
  }
  return packageDirectory;
}

class _FakeDictionaryDirectoryResolver extends DictionaryDirectoryResolver {
  _FakeDictionaryDirectoryResolver({
    required this.sourceRoot,
    required Directory writeRoot,
  }) : _writeRoot = writeRoot,
       super(
         runtimeConfig: const ChimeRuntimeConfig(
           useWorkspaceManagedData: false,
           showDebugOverlay: false,
           enableDebugDiagnostics: false,
         ),
       );

  final Directory sourceRoot;
  final Directory _writeRoot;

  @override
  Future<Directory> getManagedSourceRoot() async => sourceRoot;

  @override
  Future<Directory> getManagedWriteRoot() async => _writeRoot;

  @override
  bool get shouldExtractBundledAssets => false;
}
