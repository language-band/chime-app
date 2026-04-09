import 'dart:async';

import 'package:chime/domain/chime_models.dart';
import 'package:chime/domain/repositories.dart';
import 'package:chime/services/chime_session_logger.dart';
import 'package:chime/services/dictionary_management_service.dart';
import 'package:chime/services/desktop_shell_service.dart';
import 'package:chime/services/view_layout_metrics.dart';
import 'package:flutter/material.dart';

class ShellViewModel extends ChangeNotifier {
  ShellViewModel({
    required SettingsRepository settingsRepository,
    required DesktopShellService desktopShellService,
    required DictionaryManagementService dictionaryManagementService,
  })  : _settingsRepository = settingsRepository,
        _desktopShellService = desktopShellService,
        _dictionaryManagementService = dictionaryManagementService;

  final SettingsRepository _settingsRepository;
  final DesktopShellService _desktopShellService;
  final DictionaryManagementService _dictionaryManagementService;

  ChimeSettings _settings = ChimeSettings.defaults();
  bool _isReady = false;
  bool _isWindowExpanded = true;
  ViewLayoutMetrics _windowMetrics = ViewLayoutMetrics.coldStart();
  String? _lastWindowSyncKey;
  String? _errorMessage;

  ChimeSettings get settings => _settings;
  bool get isReady => _isReady;
  bool get isWindowExpanded => _isWindowExpanded;
  String? get errorMessage => _errorMessage;

  Future<void> initialize() async {
    ChimeSessionLogger.log('[shell] Initialization started');
    try {
      _settings = await _settingsRepository.load();
      await _dictionaryManagementService.ensureManagedLibraryReady();
      _settings = await _normalizeLocalDictionarySettings(_settings);
      final folderBefore = _settings.managedDictionaryFolder;
      _settings = await _normalizeManagedDictionaryFolder(_settings);
      if (_settings.managedDictionaryFolder != folderBefore) {
        await _settingsRepository.save(_settings);
      }
      _desktopShellService.bindHandlers(
        onToggleVisibility: toggleWindowVisibility,
        onToggleGhostMode: toggleGhostMode,
        onToggleYesOrNo: toggleYesOrNo,
        onQuit: quitApplication,
      );
      await _desktopShellService.initializeTray(_settings);
      await _desktopShellService.waitUntilWindowReady();
      await _desktopShellService.applyGhostMode(_settings.ghostMode);
      _windowMetrics = ViewLayoutMetrics.coldStart(
        devicePixelRatio: WidgetsBinding
                .instance.platformDispatcher.implicitView?.devicePixelRatio ??
            1.0,
      );
      await _desktopShellService.updateWindowLayout(
        expanded: _isWindowExpanded,
        settings: _settings,
        metrics: _windowMetrics,
      );
      await _desktopShellService.ensureWindowVisible();
      _isReady = true;
      _errorMessage = null;
      ChimeSessionLogger.log('[shell] Initialization completed (ready)');
    } catch (error, stackTrace) {
      _errorMessage = 'Shell initialization failed: $error';
      ChimeSessionLogger.log(
        '[shell] Initialization failed',
        error: error,
        stackTrace: stackTrace,
      );
    }
    notifyListeners();
  }

  Future<void> applySettings(ChimeSettings settings) async {
    _settings = await _normalizeManagedDictionaryFolder(settings);
    await _desktopShellService.applyGhostMode(_settings.ghostMode);
    await _desktopShellService.updateWindowLayout(
      expanded: _isWindowExpanded,
      settings: _settings,
      metrics: _windowMetrics,
    );
    await _persistAndSync();
  }

  Future<void> toggleGhostMode() async {
    _settings = _settings.copyWith(ghostMode: !_settings.ghostMode);
    await _desktopShellService.applyGhostMode(_settings.ghostMode);
    await _persistAndSync();
  }

  Future<void> toggleYesOrNo() async {
    _settings = _settings.copyWith(enableYesOrNo: !_settings.enableYesOrNo);
    await _persistAndSync();
  }

  Future<void> toggleWindowVisibility() async {
    await _desktopShellService.toggleWindowVisibility();
  }

  void startDragging() {
    _desktopShellService.startDragging();
  }

  /// Keeps the native window size in sync with card UI, DPR, and text scaling.
  Future<void> syncWindowLayout({
    required bool expanded,
    required ViewLayoutMetrics metrics,
    Size? targetLogicalSize,
  }) async {
    final targetKey = targetLogicalSize == null
        ? 'notarget'
        : '${targetLogicalSize.width.toStringAsFixed(1)}x${targetLogicalSize.height.toStringAsFixed(1)}';
    final syncKey = '$expanded-${metrics.layoutKeyFragment()}-$targetKey';
    if (_lastWindowSyncKey == syncKey) {
      return;
    }
    _lastWindowSyncKey = syncKey;
    _isWindowExpanded = expanded;
    _windowMetrics = metrics;
    await _desktopShellService.updateWindowLayout(
      expanded: expanded,
      settings: _settings,
      metrics: metrics,
      targetLogicalSize: targetLogicalSize,
    );
    notifyListeners();
  }

  Future<String?> importLocalDictionaryFile() async {
    try {
      final path = await _dictionaryManagementService.importLocalDictionaryFile(
        nativeLanguage: _settings.nativeLanguage,
        learningLanguage: _settings.learningLanguage,
      );
      _errorMessage = null;
      notifyListeners();
      return path;
    } catch (error) {
      _errorMessage = 'Dictionary import failed: $error';
      notifyListeners();
      return null;
    }
  }

  Future<void> quitApplication() async {
    await _desktopShellService.closeApplication();
  }

  Future<List<String>> listManagedDictionaryFolderNames({
    required ChimeLanguage nativeLanguage,
    required ChimeLanguage learningLanguage,
  }) {
    return _dictionaryManagementService.listManagedDictionaryFolderNames(
      nativeLanguage: nativeLanguage,
      learningLanguage: learningLanguage,
    );
  }

  Future<Size> readNativeWindowLogicalSize() {
    return _desktopShellService.getNativeWindowLogicalSize();
  }

  Future<void> _persistAndSync() async {
    try {
      await _settingsRepository.save(_settings);
      await _desktopShellService.rebuildTray(_settings);
      _errorMessage = null;
    } catch (error, stackTrace) {
      _errorMessage = 'Settings synchronization failed: $error';
      ChimeSessionLogger.log(
        '[shell] Settings save or tray rebuild failed',
        error: error,
        stackTrace: stackTrace,
      );
    }
    notifyListeners();
  }

  Future<ChimeSettings> _normalizeManagedDictionaryFolder(
    ChimeSettings settings,
  ) async {
    if (settings.localDictionaryMode != LocalDictionaryMode.bundledAsset) {
      return settings;
    }
    final folders =
        await _dictionaryManagementService.listManagedDictionaryFolderNames(
      nativeLanguage: settings.nativeLanguage,
      learningLanguage: settings.learningLanguage,
    );
    if (folders.isEmpty) {
      return settings;
    }
    final current = settings.managedDictionaryFolder.trim();
    if (current.isEmpty) {
      return settings.copyWith(managedDictionaryFolder: folders.first);
    }
    final hasMatch = folders.any(
      (f) => f.toLowerCase() == current.toLowerCase(),
    );
    if (hasMatch) {
      return settings;
    }
    return settings.copyWith(managedDictionaryFolder: folders.first);
  }

  Future<ChimeSettings> _normalizeLocalDictionarySettings(
    ChimeSettings settings,
  ) async {
    if (settings.localDictionaryMode != LocalDictionaryMode.customFile) {
      return settings;
    }
    final migratedPath =
        await _dictionaryManagementService.migrateCustomDictionaryPath(
      sourcePath: settings.localDictionaryFilePath,
      nativeLanguage: settings.nativeLanguage,
      learningLanguage: settings.learningLanguage,
    );
    if (migratedPath == null ||
        migratedPath == settings.localDictionaryFilePath) {
      return settings;
    }
    final nextSettings =
        settings.copyWith(localDictionaryFilePath: migratedPath);
    await _settingsRepository.save(nextSettings);
    return nextSettings;
  }
}
