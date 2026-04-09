import 'dart:async';

import 'package:chime/app/chime_runtime_config.dart';
import 'package:chime/domain/chime_models.dart';
import 'package:chime/domain/repositories.dart';
import 'package:chime/services/chime_session_logger.dart';
import 'package:chime/services/pronunciation_service.dart';
import 'package:chime/services/yes_or_no_service.dart';
import 'package:flutter/foundation.dart';

class CardViewModel extends ChangeNotifier {
  CardViewModel({
    required DictionaryRepository dictionaryRepository,
    required YesOrNoService yesOrNoService,
    required PronunciationService pronunciationService,
  })  : _dictionaryRepository = dictionaryRepository,
        _yesOrNoService = yesOrNoService,
        _pronunciationService = pronunciationService;

  final DictionaryRepository _dictionaryRepository;
  final YesOrNoService _yesOrNoService;
  final PronunciationService _pronunciationService;

  Timer? _ticker;
  ChimeSettings? _settings;
  String? _lastDictionaryIdentity;
  int? _lastRotationIntervalSeconds;
  WordPlaybackMode? _lastWordPlaybackMode;
  bool _didBoot = false;
  bool _isHovering = false;
  bool _didReportHover = false;
  bool _isSettingsOpen = false;
  bool _isLoading = true;
  bool _isPreparingYesOrNo = false;
  String? _errorMessage;
  ChimeEntry? _entry;
  YesOrNoQuestion? _yesOrNoQuestion;
  bool? _lastYesOrNoAnswer;
  bool? _lastYesOrNoAnswerCorrect;
  int _yesOrNoRequestToken = 0;

  bool get isHovering => _isHovering;
  bool get isSettingsOpen => _isSettingsOpen;
  bool get isExpanded => _isHovering || _isSettingsOpen;
  bool get isLoading => _isLoading;
  bool get isPreparingYesOrNo => _isPreparingYesOrNo;
  String? get errorMessage => _errorMessage;
  ChimeEntry? get entry => _entry;
  YesOrNoQuestion? get yesOrNoQuestion => _yesOrNoQuestion;
  bool? get lastYesOrNoAnswer => _lastYesOrNoAnswer;
  bool? get lastYesOrNoAnswerCorrect => _lastYesOrNoAnswerCorrect;
  bool get isShowingYesOrNoFeedback => _lastYesOrNoAnswerCorrect != null;

  void syncSettings(ChimeSettings settings) {
    _settings = settings;
    _configureTicker(settings.rotationIntervalSeconds);
    if (!settings.enableYesOrNo &&
        (_yesOrNoQuestion != null ||
            _isPreparingYesOrNo ||
            _lastYesOrNoAnswer != null)) {
      _yesOrNoRequestToken++;
      _yesOrNoQuestion = null;
      _isPreparingYesOrNo = false;
      _lastYesOrNoAnswer = null;
      _lastYesOrNoAnswerCorrect = null;
      notifyListeners();
    }

    final dictionaryIdentity = _dictionaryIdentity(settings);

    if (!_didBoot) {
      _didBoot = true;
      _lastDictionaryIdentity = dictionaryIdentity;
      _lastRotationIntervalSeconds = settings.rotationIntervalSeconds;
      _lastWordPlaybackMode = settings.wordPlaybackMode;
      unawaited(_loadEntry(showLoading: true));
      return;
    }

    if (_lastDictionaryIdentity != dictionaryIdentity) {
      _lastDictionaryIdentity = dictionaryIdentity;
      _lastRotationIntervalSeconds = settings.rotationIntervalSeconds;
      _lastWordPlaybackMode = settings.wordPlaybackMode;
      unawaited(_loadEntry(showLoading: true));
      return;
    }

    if (_lastWordPlaybackMode != settings.wordPlaybackMode) {
      _lastWordPlaybackMode = settings.wordPlaybackMode;
      unawaited(_loadEntry(showLoading: true));
      return;
    }

    final nextInterval = settings.rotationIntervalSeconds;
    if (_lastRotationIntervalSeconds != nextInterval) {
      _lastRotationIntervalSeconds = nextInterval;
      _configureTicker(nextInterval);
      notifyListeners();
    }
  }

  /// Identity for anything that changes which dictionary records are loaded.
  String _dictionaryIdentity(ChimeSettings s) {
    return '${s.activeSource.storageValue}|${s.localDictionaryMode.storageValue}|'
        '${s.localDictionaryFilePath}|${s.managedDictionaryFolder}|'
        '${s.nativeLanguage.storageValue}|${s.learningLanguage.storageValue}';
  }

  void setHovering(bool hovering) {
    if (_isHovering == hovering) {
      return;
    }
    _isHovering = hovering;
    notifyListeners();

    if (hovering) {
      unawaited(_reportHoverOnce());
    }
  }

  void toggleSettings() {
    _isSettingsOpen = !_isSettingsOpen;
    notifyListeners();
  }

  void closeSettings() {
    if (!_isSettingsOpen) {
      return;
    }
    _isSettingsOpen = false;
    notifyListeners();
  }

  Future<void> refresh() async {
    await _loadEntry(showLoading: false);
    await _reportInteraction(ChimeInteraction.refresh);
  }

  Future<void> answerYesOrNo(bool answer) async {
    final question = _yesOrNoQuestion;
    if (question == null) {
      return;
    }
    _lastYesOrNoAnswer = answer;
    _lastYesOrNoAnswerCorrect = answer == question.isCorrect;
    notifyListeners();

    await Future<void>.delayed(
      Duration(milliseconds: _lastYesOrNoAnswerCorrect == true ? 400 : 520),
    );
    _lastYesOrNoAnswer = null;
    _lastYesOrNoAnswerCorrect = null;
    _yesOrNoQuestion = null;
    notifyListeners();

    await refresh();
  }

  Future<void> reportPronunciation() async {
    await _playPronunciationForCurrentEntry();
    await _reportInteraction(ChimeInteraction.pronounce);
  }

  Future<void> _reportHoverOnce() async {
    if (_didReportHover) {
      return;
    }
    _didReportHover = true;
    await _reportInteraction(ChimeInteraction.hover);
  }

  Future<void> _reportInteraction(ChimeInteraction interaction) async {
    // Interaction reporting disabled - no longer needed in offline mode.
  }

  void _handleTick(Timer timer) {
    if (isExpanded || _settings == null) {
      return;
    }

    unawaited(_loadEntry(showLoading: false));
  }

  Future<void> _loadEntry({required bool showLoading}) async {
    final settings = _settings;
    if (settings == null) {
      return;
    }

    if (showLoading) {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();
    }

    try {
      final previousEntry = _entry;
      final nextEntry = await _dictionaryRepository.fetchNextEntry(settings);
      _yesOrNoRequestToken++;
      _entry = nextEntry;
      _errorMessage =
          nextEntry == null ? 'No dictionary entry available.' : null;
      _didReportHover = false;
      _yesOrNoQuestion = null;
      _lastYesOrNoAnswer = null;
      _lastYesOrNoAnswerCorrect = null;
      if (nextEntry != null && settings.enableYesOrNo) {
        unawaited(_prepareYesOrNoForEntry(nextEntry, settings));
      } else {
        _isPreparingYesOrNo = false;
      }
      if (_didEntryChange(previousEntry, nextEntry) &&
          settings.autoPlayPronunciationOnWordChange) {
        unawaited(_playPronunciation(nextEntry));
      }
    } catch (error) {
      _errorMessage = 'Failed to load entry: $error';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void _configureTicker(int seconds) {
    if (_lastRotationIntervalSeconds == seconds && _ticker != null) {
      return;
    }
    _ticker?.cancel();
    _ticker = Timer.periodic(
      Duration(seconds: seconds),
      _handleTick,
    );
  }

  Future<void> _prepareYesOrNoForEntry(
    ChimeEntry entry,
    ChimeSettings settings,
  ) async {
    final requestToken = ++_yesOrNoRequestToken;
    _isPreparingYesOrNo = true;
    notifyListeners();

    final question = await _yesOrNoService.prepareQuestion(
      entry: entry,
      settings: settings,
    );

    if (requestToken != _yesOrNoRequestToken) {
      return;
    }

    _isPreparingYesOrNo = false;
    _yesOrNoQuestion = question;
    notifyListeners();
  }

  bool _didEntryChange(ChimeEntry? previousEntry, ChimeEntry? nextEntry) {
    if (previousEntry == null || nextEntry == null) {
      return previousEntry != nextEntry;
    }

    return previousEntry.word != nextEntry.word ||
        previousEntry.sourceId != nextEntry.sourceId ||
        previousEntry.pronunciationAudioPath !=
            nextEntry.pronunciationAudioPath;
  }

  Future<void> _playPronunciationForCurrentEntry() async {
    await _playPronunciation(_entry);
  }

  Future<void> _playPronunciation(ChimeEntry? entry) async {
    if (entry == null) {
      return;
    }

    try {
      final ok = await _pronunciationService.play(entry.pronunciationAudioPath, word: entry.word);
      if (!ok) {
        ChimeSessionLogger.log(
          '[audio] Playback returned false word=${entry.word} '
          'path=${entry.pronunciationAudioPath}',
        );
        if (ChimeRuntimeConfig.current.enableDebugDiagnostics) {
          debugPrint(
            'Chime: pronunciation returned false '
            '(path=${entry.pronunciationAudioPath})',
          );
        }
        _errorMessage = 'Pronunciation audio could not be played.';
        notifyListeners();
        return;
      }
      // Clear any previous playback error once we successfully start audio.
      if (_errorMessage != null) {
        _errorMessage = null;
        notifyListeners();
      }
    } catch (error, stackTrace) {
      ChimeSessionLogger.log(
        '[audio] Playback threw word=${entry.word}',
        error: error,
        stackTrace: stackTrace,
      );
      if (ChimeRuntimeConfig.current.enableDebugDiagnostics) {
        debugPrint('Chime: pronunciation threw: $error\n$stackTrace');
      }
      _errorMessage = 'Pronunciation playback failed.';
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _ticker?.cancel();
    unawaited(_pronunciationService.stop());
    super.dispose();
  }
}
