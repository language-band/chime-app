import 'dart:ui';

import 'package:chime/app/chime_app.dart';
import 'package:chime/app/chime_legal.dart';
import 'package:chime/app/chime_runtime_config.dart';
import 'package:chime/data/local_dictionary_repository.dart';
import 'package:chime/data/settings_repository_impl.dart';
import 'package:chime/services/chime_session_logger.dart';
import 'package:chime/services/desktop_shell_service.dart';
import 'package:chime/services/dictionary_directory_resolver.dart';
import 'package:chime/services/dictionary_management_service.dart';
import 'package:chime/services/llm_config_service.dart';
import 'package:chime/services/managed_dictionary_storage.dart';
import 'package:chime/services/yes_or_no_service.dart';
import 'package:flutter_acrylic/flutter_acrylic.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tray_manager/tray_manager.dart';
import 'package:window_manager/window_manager.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Load runtime config (compile-time flags + config file + defaults)
  // Note: ChimeRuntimeConfig.current uses compile-time --dart-define values
  const compileTimeConfig = ChimeRuntimeConfig.current;
  await ChimeSessionLogger.initialize();
  ChimeSessionLogger.log('[boot] Binding initialized');
  ChimeSessionLogger.log(
    '[boot] runtime workspaceData=${compileTimeConfig.useWorkspaceManagedData} '
    'debugOverlay=${compileTimeConfig.showDebugOverlay} '
    'debugDiagnostics=${compileTimeConfig.enableDebugDiagnostics}',
  );

  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    ChimeSessionLogger.log(
      'FlutterError: ${details.exceptionAsString()}',
      stackTrace: details.stack,
    );
    if (compileTimeConfig.enableDebugDiagnostics) {
      debugPrint('Chime framework error: ${details.exceptionAsString()}');
    }
  };

  PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
    ChimeSessionLogger.log(
      'PlatformDispatcher.onError',
      error: error,
      stackTrace: stack,
    );
    return true;
  };

  registerChimeLicenses();

  ChimeSessionLogger.log('[boot] Window / acrylic init starting');
  await Window.initialize();
  await windowManager.ensureInitialized();
  ChimeSessionLogger.log('[boot] Window manager ready');

  final sharedPreferences = await SharedPreferences.getInstance();
  final settingsRepository =
      SharedPreferencesSettingsRepository(sharedPreferences);

  // Initialize dictionary storage to get data directory path
  const dictionaryDirectoryResolver = DictionaryDirectoryResolver(
    runtimeConfig: compileTimeConfig,
  );
  final managedDictionaryStorage = ManagedDictionaryStorage(
    directoryResolver: dictionaryDirectoryResolver,
  );
  ChimeSessionLogger.log(
      '[boot] Managed dictionary storage initialization starting');
  await managedDictionaryStorage.ensureInitialized();
  ChimeSessionLogger.log('[boot] Managed dictionary storage ready');

  // LLM config service (loaded from SharedPreferences)
  final llmConfigService = LlmConfigService(sharedPreferences);
  await llmConfigService.load();

  final dictionaryRepository = LocalDictionaryRepository(
    managedDictionaryStorage: managedDictionaryStorage,
  );
  final desktopShellService = DesktopShellService(
    windowManager: windowManager,
    trayManager: trayManager,
  );
  final dictionaryManagementService = DictionaryManagementService(
    managedDictionaryStorage: managedDictionaryStorage,
  );
  final yesOrNoService = YesOrNoService(
    llmConfigService: llmConfigService,
  );
  final configureWindowFuture = desktopShellService.configureMainWindow();
  ChimeSessionLogger.log('[boot] runApp');

  runApp(
    ChimeApp(
      settingsRepository: settingsRepository,
      dictionaryRepository: dictionaryRepository,
      desktopShellService: desktopShellService,
      dictionaryManagementService: dictionaryManagementService,
      yesOrNoService: yesOrNoService,
      llmConfigService: llmConfigService,
    ),
  );

  await configureWindowFuture;
  ChimeSessionLogger.log('[boot] Main window configureMainWindow completed');
}
