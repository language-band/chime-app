import 'dart:async';
import 'dart:io';

import 'package:chime/app/chime_legal.dart';
import 'package:chime/domain/chime_models.dart';
import 'package:chime/services/chime_session_logger.dart';
import 'package:chime/services/view_layout_metrics.dart';
import 'package:chime/services/window_layout_policy.dart';
import 'package:flutter/material.dart';
import 'package:flutter_acrylic/flutter_acrylic.dart';
import 'package:tray_manager/tray_manager.dart' as tray;
import 'package:window_manager/window_manager.dart';

class DesktopShellService with tray.TrayListener {
  DesktopShellService({
    required WindowManager windowManager,
    required tray.TrayManager trayManager,
  })  : _windowManager = windowManager,
        _trayManager = trayManager;

  final WindowManager _windowManager;
  final tray.TrayManager _trayManager;
  final Completer<void> _windowReadyCompleter = Completer<void>();

  Future<void> Function()? _toggleVisibilityHandler;
  Future<void> Function()? _toggleGhostModeHandler;
  Future<void> Function()? _toggleYesOrNoHandler;
  Future<void> Function()? _quitHandler;

  bool _trayInitialized = false;
  bool _isExpandedWindow = true;
  Future<void>? _configureWindowFuture;
  String? _lastWindowLayoutKey;

  final WindowLayoutPolicy _windowLayoutPolicy =
      const DefaultWindowLayoutPolicy();

  Future<void> configureMainWindow() {
    return _configureWindowFuture ??= _configureMainWindow();
  }

  Future<void> _configureMainWindow() async {
    ChimeSessionLogger.log(
      '[window] configureMainWindow: resolving initial size and waitUntilReadyToShow',
    );
    final bootstrapMetrics = ViewLayoutMetrics.coldStart(
      devicePixelRatio: WidgetsBinding
              .instance.platformDispatcher.implicitView?.devicePixelRatio ??
          1.0,
    );
    final initialSize = _windowLayoutPolicy.resolve(
      expanded: true,
      settings: ChimeSettings.defaults(),
      metrics: bootstrapMetrics,
    );
    final windowOptions = WindowOptions(
      size: initialSize,
      minimumSize: initialSize,
      center: true,
      alwaysOnTop: true,
      backgroundColor: Colors.transparent,
      skipTaskbar: true,
      title: 'Chime',
      titleBarStyle: TitleBarStyle.hidden,
      windowButtonVisibility: false,
    );

    await _windowManager.waitUntilReadyToShow(windowOptions, () async {
      await _windowManager.setAsFrameless();
      await _windowManager.setResizable(false);
      await _windowManager.setMinimizable(false);
      await _windowManager.setMaximizable(false);
      await _windowManager.setHasShadow(false);
      await _windowManager.setSkipTaskbar(true);
      // macOS: Avoid hudWindow - it fills the rectangular window and shows as
      // dark "ears" outside the Flutter card's rounded clip. underWindowBackground
      // composites more cleanly with BackdropFilter; clip the native contentView
      // in MainFlutterWindow.swift to match the card radius.
      await Window.setEffect(
        effect: WindowEffect.transparent,
      );
      await _windowManager.show();
      await _windowManager.focus();
      if (!_windowReadyCompleter.isCompleted) {
        _windowReadyCompleter.complete();
      }
      ChimeSessionLogger.log(
          '[window] First show: frameless window visible and focused');
    });
    ChimeSessionLogger.log(
        '[window] configureMainWindow: waitUntilReadyToShow finished');
  }

  Future<void> waitUntilWindowReady() async {
    await configureMainWindow();
    await _windowReadyCompleter.future;
  }

  /// Logical client size reported by the native shell (same units as Flutter layout).
  Future<Size> getNativeWindowLogicalSize() async {
    await waitUntilWindowReady();
    return _windowManager.getSize();
  }

  void bindHandlers({
    required Future<void> Function() onToggleVisibility,
    required Future<void> Function() onToggleGhostMode,
    required Future<void> Function() onToggleYesOrNo,
    required Future<void> Function() onQuit,
  }) {
    _toggleVisibilityHandler = onToggleVisibility;
    _toggleGhostModeHandler = onToggleGhostMode;
    _toggleYesOrNoHandler = onToggleYesOrNo;
    _quitHandler = onQuit;
  }

  Future<void> initializeTray(ChimeSettings settings) async {
    if (!_trayInitialized) {
      _trayManager.addListener(this);
      await _trayManager.setIcon(
        _resolveTrayIconPath(),
        // macOS tray icon uses bundle asset bytes (rootBundle.load).
        // Keep original icon colors for the bundled chime-tray-icon.ico.
        isTemplate: false,
      );
      _trayInitialized = true;
    }

    await _trayManager.setToolTip('Chime');
    await rebuildTray(settings);
  }

  Future<void> rebuildTray(ChimeSettings settings) async {
    final menu = tray.Menu(
      items: <tray.MenuItem>[
        tray.MenuItem.checkbox(
          key: 'ghost_mode',
          label: 'Ghost Mode',
          checked: settings.ghostMode,
        ),
        tray.MenuItem.checkbox(
          key: 'yes_or_no',
          label: 'Yes Or No',
          checked: settings.enableYesOrNo,
        ),
        tray.MenuItem.separator(),
        tray.MenuItem(
          key: 'about',
          label: 'About Chime',
        ),
        tray.MenuItem.separator(),
        tray.MenuItem(
          key: 'quit',
          label: 'Quit Chime',
        ),
      ],
    );

    await _trayManager.setToolTip('Chime');
    await _trayManager.setContextMenu(menu);
  }

  Future<void> toggleWindowVisibility() async {
    await waitUntilWindowReady();
    final isVisible = await _windowManager.isVisible();
    if (isVisible) {
      await _windowManager.hide();
      return;
    }

    await _windowManager.show();
    await _windowManager.focus();
  }

  Future<void> ensureWindowVisible() async {
    await waitUntilWindowReady();
    if (!await _windowManager.isVisible()) {
      await _windowManager.show();
    }
    await _windowManager.focus();
  }

  Future<void> applyGhostMode(bool enabled) async {
    await waitUntilWindowReady();
    await _windowManager.setIgnoreMouseEvents(enabled, forward: true);
    if (!enabled) {
      await _windowManager.focus();
    }
  }

  void startDragging() {
    if (!_windowReadyCompleter.isCompleted) {
      return;
    }
    _windowManager.startDragging();
  }

  /// [metrics] drives text/display scaling; [targetLogicalSize] optionally
  /// reconciles when the native window is smaller than the Flutter view.
  Future<void> updateWindowLayout({
    required bool expanded,
    required ChimeSettings settings,
    required ViewLayoutMetrics metrics,
    Size? targetLogicalSize,
  }) async {
    await waitUntilWindowReady();
    final nextSize = _windowLayoutPolicy.resolve(
      expanded: expanded,
      settings: settings,
      metrics: metrics,
      targetLogicalSize: targetLogicalSize,
    );
    final targetKey = targetLogicalSize == null
        ? 'notarget'
        : '${targetLogicalSize.width.toStringAsFixed(1)}x${targetLogicalSize.height.toStringAsFixed(1)}';
    final layoutKey =
        '${settings.showTranslationWhenCollapsed}-${settings.showExampleWhenCollapsed}-$expanded-${metrics.layoutKeyFragment()}-$targetKey';
    if (_isExpandedWindow == expanded && _lastWindowLayoutKey == layoutKey) {
      return;
    }

    _isExpandedWindow = expanded;
    _lastWindowLayoutKey = layoutKey;
    await _windowManager.setMinimumSize(nextSize);
    await _windowManager.setMaximumSize(nextSize);
    await _windowManager.setSize(nextSize);
  }

  Future<void> closeApplication() async {
    await waitUntilWindowReady();
    await _windowManager.close();
  }

  Future<void> showAboutPanel() async {
    await waitUntilWindowReady();
    await ensureWindowVisible();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final context = chimeNavigatorKey.currentContext;
      if (context == null) {
        return;
      }
      showChimeAboutDialog(context);
    });
  }

  Future<void> disposeTray() async {
    if (!_trayInitialized) {
      return;
    }

    _trayInitialized = false;
    _trayManager.removeListener(this);
    await _trayManager.destroy();
  }

  @override
  void onTrayIconMouseDown() {
    if (Platform.isMacOS) {
      // macOS: keep left-click behavior stable by opening menu directly.
      // (Direct show/hide toggling can crash with transparent window setup.)
      unawaited(_trayManager.popUpContextMenu());
      return;
    }
    if (!_windowReadyCompleter.isCompleted) {
      return;
    }
    final handler = _toggleVisibilityHandler;
    if (handler != null) {
      unawaited(handler());
    }
  }

  @override
  void onTrayIconRightMouseDown() {
    unawaited(
      _trayManager.popUpContextMenu(),
    );
  }

  @override
  void onTrayMenuItemClick(tray.MenuItem menuItem) {
    switch (menuItem.key) {
      case 'ghost_mode':
        final handler = _toggleGhostModeHandler;
        if (handler != null) {
          unawaited(handler());
        }
        return;
      case 'about':
        unawaited(showAboutPanel());
        return;
      case 'yes_or_no':
        final yesOrNoHandler = _toggleYesOrNoHandler;
        if (yesOrNoHandler != null) {
          unawaited(yesOrNoHandler());
        }
        return;
      case 'quit':
        final handler = _quitHandler;
        if (handler != null) {
          unawaited(handler());
        }
        return;
    }
  }

  String _resolveTrayIconPath() {
    if (Platform.isMacOS) {
      // tray_manager on macOS reads icon via rootBundle.load(iconPath).
      // Must be a Flutter asset path declared in pubspec.yaml.
      return 'assets/chime-tray-icon.ico';
    }

    final executableDirectory = File(Platform.resolvedExecutable).parent.path;
    final bundledAssetPath = '$executableDirectory${Platform.pathSeparator}data'
        '${Platform.pathSeparator}flutter_assets'
        '${Platform.pathSeparator}assets'
        '${Platform.pathSeparator}chime-tray-icon.ico';
    if (File(bundledAssetPath).existsSync()) {
      return bundledAssetPath;
    }

    final projectIconPath = File(
      'windows${Platform.pathSeparator}runner${Platform.pathSeparator}resources'
      '${Platform.pathSeparator}app_icon.ico',
    ).absolute.path;
    return projectIconPath;
  }
}
