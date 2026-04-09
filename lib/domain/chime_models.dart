import 'package:flutter/foundation.dart';

enum ChimeSourceType {
  localDictionary,
}

extension ChimeSourceTypeX on ChimeSourceType {
  String get storageValue {
    switch (this) {
      case ChimeSourceType.localDictionary:
        return 'local';
    }
  }

  String get displayName {
    switch (this) {
      case ChimeSourceType.localDictionary:
        return 'Local Dictionary';
    }
  }

  static ChimeSourceType fromStorageValue(String value) {
    return ChimeSourceType.values.firstWhere(
      (item) => item.storageValue == value,
      orElse: () => ChimeSourceType.localDictionary,
    );
  }
}

enum ChimeThemeStyle {
  aurora,
  graphite,
  paper,
}

extension ChimeThemeStyleX on ChimeThemeStyle {
  String get storageValue {
    switch (this) {
      case ChimeThemeStyle.aurora:
        return 'aurora';
      case ChimeThemeStyle.graphite:
        return 'graphite';
      case ChimeThemeStyle.paper:
        return 'paper';
    }
  }

  String get displayName {
    switch (this) {
      case ChimeThemeStyle.aurora:
        return 'Aurora';
      case ChimeThemeStyle.graphite:
        return 'Graphite';
      case ChimeThemeStyle.paper:
        return 'Paper';
    }
  }

  static ChimeThemeStyle fromStorageValue(String? value) {
    return ChimeThemeStyle.values.firstWhere(
      (item) => item.storageValue == value,
      orElse: () => ChimeThemeStyle.aurora,
    );
  }
}

enum ChimeFontStyle {
  balanced,
  reading,
  compact,
}

extension ChimeFontStyleX on ChimeFontStyle {
  String get storageValue {
    switch (this) {
      case ChimeFontStyle.balanced:
        return 'balanced';
      case ChimeFontStyle.reading:
        return 'reading';
      case ChimeFontStyle.compact:
        return 'compact';
    }
  }

  String get displayName {
    switch (this) {
      case ChimeFontStyle.balanced:
        return 'Balanced';
      case ChimeFontStyle.reading:
        return 'Reading';
      case ChimeFontStyle.compact:
        return 'Compact';
    }
  }

  static ChimeFontStyle fromStorageValue(String? value) {
    return ChimeFontStyle.values.firstWhere(
      (item) => item.storageValue == value,
      orElse: () => ChimeFontStyle.balanced,
    );
  }
}

enum ChimeLanguage {
  english,
  chinese,
  japanese,
  french,
  german,
  spanish,
}

extension ChimeLanguageX on ChimeLanguage {
  String get storageValue {
    switch (this) {
      case ChimeLanguage.english:
        return 'en';
      case ChimeLanguage.chinese:
        return 'zh';
      case ChimeLanguage.japanese:
        return 'ja';
      case ChimeLanguage.french:
        return 'fr';
      case ChimeLanguage.german:
        return 'de';
      case ChimeLanguage.spanish:
        return 'es';
    }
  }

  String get displayName {
    switch (this) {
      case ChimeLanguage.english:
        return 'English';
      case ChimeLanguage.chinese:
        return '中文';
      case ChimeLanguage.japanese:
        return '日本語';
      case ChimeLanguage.french:
        return 'Français';
      case ChimeLanguage.german:
        return 'Deutsch';
      case ChimeLanguage.spanish:
        return 'Español';
    }
  }

  String get assetCode {
    switch (this) {
      case ChimeLanguage.english:
        return 'EN';
      case ChimeLanguage.chinese:
        return 'CN';
      case ChimeLanguage.japanese:
        return 'JA';
      case ChimeLanguage.french:
        return 'FR';
      case ChimeLanguage.german:
        return 'DE';
      case ChimeLanguage.spanish:
        return 'ES';
    }
  }

  static ChimeLanguage fromStorageValue(String? value) {
    return ChimeLanguage.values.firstWhere(
      (item) => item.storageValue == value,
      orElse: () => ChimeLanguage.english,
    );
  }
}

enum LocalDictionaryMode {
  bundledAsset,
  customFile,
}

extension LocalDictionaryModeX on LocalDictionaryMode {
  String get storageValue {
    switch (this) {
      case LocalDictionaryMode.bundledAsset:
        return 'bundled';
      case LocalDictionaryMode.customFile:
        return 'custom_file';
    }
  }

  String get displayName {
    switch (this) {
      case LocalDictionaryMode.bundledAsset:
        return 'Managed library';
      case LocalDictionaryMode.customFile:
        return 'Imported dictionary';
    }
  }

  static LocalDictionaryMode fromStorageValue(String? value) {
    return LocalDictionaryMode.values.firstWhere(
      (item) => item.storageValue == value,
      orElse: () => LocalDictionaryMode.bundledAsset,
    );
  }
}

enum WordPlaybackMode {
  randomPick,
  randomSequence,
  sequential,
}

extension WordPlaybackModeX on WordPlaybackMode {
  String get storageValue {
    switch (this) {
      case WordPlaybackMode.randomPick:
        return 'random_pick';
      case WordPlaybackMode.randomSequence:
        return 'random_sequence';
      case WordPlaybackMode.sequential:
        return 'sequential';
    }
  }

  String get displayName {
    switch (this) {
      case WordPlaybackMode.randomPick:
        return 'Random next word';
      case WordPlaybackMode.randomSequence:
        return 'Random sequence';
      case WordPlaybackMode.sequential:
        return 'Sequential next word';
    }
  }

  static WordPlaybackMode fromStorageValue(String? value) {
    return WordPlaybackMode.values.firstWhere(
      (item) => item.storageValue == value,
      orElse: () => WordPlaybackMode.sequential,
    );
  }
}

enum ChimeInteraction {
  hover,
  refresh,
  pronounce,
}

extension ChimeInteractionX on ChimeInteraction {
  String get apiValue {
    switch (this) {
      case ChimeInteraction.hover:
        return 'hover';
      case ChimeInteraction.refresh:
        return 'refresh';
      case ChimeInteraction.pronounce:
        return 'pronounce';
    }
  }
}

@immutable
class ChimeEntry {
  const ChimeEntry({
    required this.word,
    required this.sourceType,
    this.sourceId,
    this.phonetic = '',
    this.translation = '',
    this.example = '',
    this.pronunciationAudioPath,
  });

  final String word;
  final String phonetic;
  final String translation;
  final String example;
  final String? pronunciationAudioPath;
  final String? sourceId;
  final ChimeSourceType sourceType;
}

@immutable
class YesOrNoQuestion {
  const YesOrNoQuestion({
    required this.id,
    required this.wordKey,
    required this.word,
    required this.sentence,
    required this.isCorrect,
    required this.explanation,
    required this.createdAt,
  });

  factory YesOrNoQuestion.fromJson(Map<String, dynamic> json) {
    return YesOrNoQuestion(
      id: (json['id'] as String? ?? '').trim(),
      wordKey: (json['wordKey'] as String? ?? '').trim(),
      word: (json['word'] as String? ?? '').trim(),
      sentence: (json['sentence'] as String? ?? '').trim(),
      isCorrect: json['isCorrect'] == true,
      explanation: (json['explanation'] as String? ?? '').trim(),
      createdAt: (json['createdAt'] as String? ?? '').trim(),
    );
  }

  final String id;
  final String wordKey;
  final String word;
  final String sentence;
  final bool isCorrect;
  final String explanation;
  final String createdAt;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'wordKey': wordKey,
      'word': word,
      'sentence': sentence,
      'isCorrect': isCorrect,
      'explanation': explanation,
      'createdAt': createdAt,
    };
  }
}

@immutable
class ChimeSettings {
  const ChimeSettings({
    required this.activeSource,
    required this.ghostMode,
    required this.themeStyle,
    required this.fontStyle,
    required this.rotationIntervalSeconds,
    required this.wordPlaybackMode,
    required this.autoPlayPronunciationOnWordChange,
    required this.enableYesOrNo,
    required this.showTranslationWhenCollapsed,
    required this.showExampleWhenCollapsed,
    required this.nativeLanguage,
    required this.learningLanguage,
    required this.localDictionaryMode,
    required this.localDictionaryFilePath,
    required this.managedDictionaryFolder,
  });

  factory ChimeSettings.defaults() {
    return const ChimeSettings(
      activeSource: ChimeSourceType.localDictionary,
      ghostMode: false,
      themeStyle: ChimeThemeStyle.aurora,
      fontStyle: ChimeFontStyle.balanced,
      rotationIntervalSeconds: 10,
      wordPlaybackMode: WordPlaybackMode.sequential,
      autoPlayPronunciationOnWordChange: false,
      enableYesOrNo: false,
      showTranslationWhenCollapsed: false,
      showExampleWhenCollapsed: true,
      nativeLanguage: ChimeLanguage.chinese,
      learningLanguage: ChimeLanguage.english,
      localDictionaryMode: LocalDictionaryMode.bundledAsset,
      localDictionaryFilePath: '',
      managedDictionaryFolder: 'CET4',
    );
  }

  final ChimeSourceType activeSource;
  final bool ghostMode;
  final ChimeThemeStyle themeStyle;
  final ChimeFontStyle fontStyle;
  final int rotationIntervalSeconds;
  final WordPlaybackMode wordPlaybackMode;
  final bool autoPlayPronunciationOnWordChange;
  final bool enableYesOrNo;
  final bool showTranslationWhenCollapsed;
  final bool showExampleWhenCollapsed;
  final ChimeLanguage nativeLanguage;
  final ChimeLanguage learningLanguage;
  final LocalDictionaryMode localDictionaryMode;
  final String localDictionaryFilePath;

  /// Subfolder under managed `data/<LANG>-<LANG>/` to load, e.g. `CET4`.
  /// Empty means merge all dictionaries in that language directory.
  final String managedDictionaryFolder;

  ChimeSettings copyWith({
    ChimeSourceType? activeSource,
    bool? ghostMode,
    ChimeThemeStyle? themeStyle,
    ChimeFontStyle? fontStyle,
    int? rotationIntervalSeconds,
    WordPlaybackMode? wordPlaybackMode,
    bool? autoPlayPronunciationOnWordChange,
    bool? enableYesOrNo,
    bool? showTranslationWhenCollapsed,
    bool? showExampleWhenCollapsed,
    ChimeLanguage? nativeLanguage,
    ChimeLanguage? learningLanguage,
    LocalDictionaryMode? localDictionaryMode,
    String? localDictionaryFilePath,
    String? managedDictionaryFolder,
  }) {
    return ChimeSettings(
      activeSource: activeSource ?? this.activeSource,
      ghostMode: ghostMode ?? this.ghostMode,
      themeStyle: themeStyle ?? this.themeStyle,
      fontStyle: fontStyle ?? this.fontStyle,
      rotationIntervalSeconds:
          rotationIntervalSeconds ?? this.rotationIntervalSeconds,
      wordPlaybackMode: wordPlaybackMode ?? this.wordPlaybackMode,
      autoPlayPronunciationOnWordChange: autoPlayPronunciationOnWordChange ??
          this.autoPlayPronunciationOnWordChange,
      enableYesOrNo: enableYesOrNo ?? this.enableYesOrNo,
      showTranslationWhenCollapsed:
          showTranslationWhenCollapsed ?? this.showTranslationWhenCollapsed,
      showExampleWhenCollapsed:
          showExampleWhenCollapsed ?? this.showExampleWhenCollapsed,
      nativeLanguage: nativeLanguage ?? this.nativeLanguage,
      learningLanguage: learningLanguage ?? this.learningLanguage,
      localDictionaryMode: localDictionaryMode ?? this.localDictionaryMode,
      localDictionaryFilePath:
          localDictionaryFilePath ?? this.localDictionaryFilePath,
      managedDictionaryFolder:
          managedDictionaryFolder ?? this.managedDictionaryFolder,
    );
  }
}
