import 'dart:async';

import 'package:chime/app/chime_layout_tokens.dart';
import 'package:chime/app/chime_legal.dart';
import 'package:chime/domain/repositories.dart';
import 'package:chime/services/dictionary_management_service.dart';
import 'package:chime/services/desktop_shell_service.dart';
import 'package:chime/services/pronunciation_service.dart';
import 'package:chime/services/llm_config_service.dart';
import 'package:chime/services/yes_or_no_service.dart';
import 'package:chime/viewmodels/card_view_model.dart';
import 'package:chime/viewmodels/shell_view_model.dart';
import 'package:chime/views/chime_shell_view.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class ChimeApp extends StatelessWidget {
  const ChimeApp({
    super.key,
    required this.settingsRepository,
    required this.dictionaryRepository,
    required this.desktopShellService,
    required this.dictionaryManagementService,
    required this.yesOrNoService,
    required this.llmConfigService,
  });

  final SettingsRepository settingsRepository;
  final DictionaryRepository dictionaryRepository;
  final DesktopShellService desktopShellService;
  final DictionaryManagementService dictionaryManagementService;
  final YesOrNoService yesOrNoService;
  final LlmConfigService llmConfigService;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<SettingsRepository>.value(value: settingsRepository),
        Provider<DictionaryRepository>.value(value: dictionaryRepository),
        Provider<YesOrNoService>.value(value: yesOrNoService),
        Provider<LlmConfigService>.value(value: llmConfigService),
        Provider<PronunciationService>(
          create: (_) => PronunciationService(),
          dispose: (_, service) => unawaited(service.dispose()),
        ),
        ChangeNotifierProvider<ShellViewModel>(
          create: (_) {
            final viewModel = ShellViewModel(
              settingsRepository: settingsRepository,
              desktopShellService: desktopShellService,
              dictionaryManagementService: dictionaryManagementService,
            );
            unawaited(viewModel.initialize());
            return viewModel;
          },
        ),
        ChangeNotifierProxyProvider3<ShellViewModel, YesOrNoService,
            PronunciationService, CardViewModel>(
          create: (context) => CardViewModel(
            dictionaryRepository: dictionaryRepository,
            yesOrNoService: context.read<YesOrNoService>(),
            pronunciationService: context.read<PronunciationService>(),
          ),
          update: (_, shellViewModel, yesOrNoService, pronunciationService,
              cardViewModel) {
            final value = cardViewModel ??
                CardViewModel(
                  dictionaryRepository: dictionaryRepository,
                  yesOrNoService: yesOrNoService,
                  pronunciationService: pronunciationService,
                );
            value.syncSettings(shellViewModel.settings);
            return value;
          },
        ),
      ],
      child: MaterialApp(
        navigatorKey: chimeNavigatorKey,
        title: 'Chime',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          brightness: Brightness.dark,
          colorScheme: ColorScheme.fromSeed(
            seedColor: Colors.teal,
            brightness: Brightness.dark,
          ),
          scaffoldBackgroundColor: Colors.transparent,
          useMaterial3: true,
          extensions: const <ThemeExtension<dynamic>>[
            ChimeLayoutTokens.standard,
          ],
        ),
        home: const ChimeShellView(),
        builder: (context, child) {
          // Keep min clamp for tiny UI; max aligns with [DefaultWindowLayoutPolicy]
          // text factor upper bound — pair with scroll-based card layout for overflow.
          return MediaQuery.withClampedTextScaling(
            minScaleFactor: 0.85,
            maxScaleFactor: 1.5,
            child: child!,
          );
        },
      ),
    );
  }
}
