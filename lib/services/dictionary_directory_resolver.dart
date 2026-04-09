import 'dart:io';

import 'package:chime/app/chime_runtime_config.dart';
import 'package:chime/services/chime_app_support.dart';

class DictionaryDirectoryResolver {
  const DictionaryDirectoryResolver({this.runtimeConfig = ChimeRuntimeConfig.current});

  final ChimeRuntimeConfig runtimeConfig;

  bool get shouldExtractBundledAssets => !runtimeConfig.useWorkspaceManagedData;

  Future<Directory> getManagedSourceRoot() async {
    if (runtimeConfig.useWorkspaceManagedData) {
      final workspaceRoot = await _resolveWorkspaceRoot();
      final directory = Directory(
        '${workspaceRoot.path}${Platform.pathSeparator}data',
      );
      if (!await directory.exists()) {
        throw FileSystemException(
          'Workspace data directory does not exist.',
          directory.path,
        );
      }
      return directory;
    }
    return getManagedWriteRoot();
  }

  Future<Directory> getManagedWriteRoot() async {
    final supportDirectory = await getChimeApplicationSupportDirectory();
    final root = Directory(
      '${supportDirectory.path}${Platform.pathSeparator}data',
    );
    if (!await root.exists()) {
      await root.create(recursive: true);
    }
    return root;
  }

  Future<Directory> _resolveWorkspaceRoot() async {
    final seeds = <Directory>{
      Directory.current.absolute,
      File(Platform.resolvedExecutable).parent.absolute,
    };

    final scriptPath = Platform.script.toFilePath(windows: Platform.isWindows);
    if (scriptPath.isNotEmpty) {
      seeds.add(File(scriptPath).parent.absolute);
    }

    for (final seed in seeds) {
      final root = await _searchUpwardForWorkspace(seed);
      if (root != null) {
        return root;
      }
    }

    throw const FileSystemException(
      'Could not locate the workspace root for managed dictionaries.',
    );
  }

  Future<Directory?> _searchUpwardForWorkspace(Directory start) async {
    var current = start.absolute;
    while (true) {
      final pubspec = File(
        '${current.path}${Platform.pathSeparator}pubspec.yaml',
      );
      final data = Directory(
        '${current.path}${Platform.pathSeparator}data',
      );
      if (await pubspec.exists() && await data.exists()) {
        return current;
      }
      final parent = current.parent;
      if (parent.path == current.path) {
        return null;
      }
      current = parent;
    }
  }
}
