import 'package:chime/domain/chime_models.dart';
import 'package:chime/domain/repositories.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SharedPreferencesSettingsRepository implements SettingsRepository {
  SharedPreferencesSettingsRepository(this._sharedPreferences);

  static const _ghostModeKey = 'chime.ghost_mode';
  static const _themeStyleKey = 'chime.theme_style';
  static const _fontStyleKey = 'chime.font_style';
  static const _rotationIntervalSecondsKey = 'chime.rotation_interval_seconds';
  static const _wordPlaybackModeKey = 'chime.word_playback_mode';
  static const _autoPlayPronunciationOnWordChangeKey =
      'chime.auto_play_pronunciation_on_word_change';
  static const _enableYesOrNoKey = 'chime.enable_yes_or_no';
  static const _showTranslationWhenCollapsedKey =
      'chime.show_translation_when_collapsed';
  static const _showExampleWhenCollapsedKey =
      'chime.show_example_when_collapsed';
  static const _nativeLanguageKey = 'chime.native_language';
  static const _learningLanguageKey = 'chime.learning_language';
  static const _localDictionaryModeKey = 'chime.local_dictionary_mode';
  static const _localDictionaryFilePathKey = 'chime.local_dictionary_file_path';
  static const _managedDictionaryFolderKey = 'chime.managed_dictionary_folder';

  final SharedPreferences _sharedPreferences;

  @override
  Future<ChimeSettings> load() async {
    final defaults = ChimeSettings.defaults();

    return ChimeSettings(
      activeSource: ChimeSourceType.localDictionary,
      ghostMode:
          _sharedPreferences.getBool(_ghostModeKey) ?? defaults.ghostMode,
      themeStyle: ChimeThemeStyleX.fromStorageValue(
        _sharedPreferences.getString(_themeStyleKey),
      ),
      fontStyle: ChimeFontStyleX.fromStorageValue(
        _sharedPreferences.getString(_fontStyleKey),
      ),
      rotationIntervalSeconds:
          _sharedPreferences.getInt(_rotationIntervalSecondsKey) ??
              defaults.rotationIntervalSeconds,
      wordPlaybackMode: WordPlaybackModeX.fromStorageValue(
        _sharedPreferences.getString(_wordPlaybackModeKey),
      ),
      autoPlayPronunciationOnWordChange:
          _sharedPreferences.getBool(_autoPlayPronunciationOnWordChangeKey) ??
              defaults.autoPlayPronunciationOnWordChange,
      enableYesOrNo: _sharedPreferences.getBool(_enableYesOrNoKey) ??
          defaults.enableYesOrNo,
      showTranslationWhenCollapsed:
          _sharedPreferences.getBool(_showTranslationWhenCollapsedKey) ??
              defaults.showTranslationWhenCollapsed,
      showExampleWhenCollapsed:
          _sharedPreferences.getBool(_showExampleWhenCollapsedKey) ??
              defaults.showExampleWhenCollapsed,
      nativeLanguage: ChimeLanguageX.fromStorageValue(
        _sharedPreferences.getString(_nativeLanguageKey),
      ),
      learningLanguage: ChimeLanguageX.fromStorageValue(
        _sharedPreferences.getString(_learningLanguageKey),
      ),
      localDictionaryMode: LocalDictionaryModeX.fromStorageValue(
        _sharedPreferences.getString(_localDictionaryModeKey),
      ),
      localDictionaryFilePath:
          _sharedPreferences.getString(_localDictionaryFilePathKey) ??
              defaults.localDictionaryFilePath,
      managedDictionaryFolder:
          _sharedPreferences.getString(_managedDictionaryFolderKey) ??
              defaults.managedDictionaryFolder,
    );
  }

  @override
  Future<void> save(ChimeSettings settings) async {
    // activeSource is always localDictionary; no need to persist.
    await _sharedPreferences.setBool(_ghostModeKey, settings.ghostMode);
    await _sharedPreferences.setString(
      _themeStyleKey,
      settings.themeStyle.storageValue,
    );
    await _sharedPreferences.setString(
      _fontStyleKey,
      settings.fontStyle.storageValue,
    );
    await _sharedPreferences.setInt(
      _rotationIntervalSecondsKey,
      settings.rotationIntervalSeconds,
    );
    await _sharedPreferences.setString(
      _wordPlaybackModeKey,
      settings.wordPlaybackMode.storageValue,
    );
    await _sharedPreferences.setBool(
      _autoPlayPronunciationOnWordChangeKey,
      settings.autoPlayPronunciationOnWordChange,
    );
    await _sharedPreferences.setBool(
      _enableYesOrNoKey,
      settings.enableYesOrNo,
    );
    await _sharedPreferences.setBool(
      _showTranslationWhenCollapsedKey,
      settings.showTranslationWhenCollapsed,
    );
    await _sharedPreferences.setBool(
      _showExampleWhenCollapsedKey,
      settings.showExampleWhenCollapsed,
    );
    await _sharedPreferences.setString(
      _nativeLanguageKey,
      settings.nativeLanguage.storageValue,
    );
    await _sharedPreferences.setString(
      _learningLanguageKey,
      settings.learningLanguage.storageValue,
    );
    await _sharedPreferences.setString(
      _localDictionaryModeKey,
      settings.localDictionaryMode.storageValue,
    );
    await _sharedPreferences.setString(
      _localDictionaryFilePathKey,
      settings.localDictionaryFilePath,
    );
    await _sharedPreferences.setString(
      _managedDictionaryFolderKey,
      settings.managedDictionaryFolder,
    );
  }
}
