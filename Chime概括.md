# Chime - 风铃词汇卡片

## 项目概述

**Chime** 是一个毛玻璃（Aero Glass）风格的桌面小部件应用，用于展示和复习词汇。它是纯本地应用，支持 macOS 和 Windows 平台，可以悬浮在桌面角落，自动轮播展示单词及其释义、例句。

## 核心功能

| 功能 | 说明 |
|------|------|
| 毛玻璃效果 | 使用 `flutter_acrylic` 实现 Aero Glass 风格背景模糊 |
| 词汇卡片 | 展示单词、音标、释义、例句 |
| 悬停展开 | 鼠标悬停时显示释义与例句，离开后自动收缩 |
| 自动轮播 | 可配置时间间隔自动切换单词（悬停时暂停） |
| 托盘图标 | 支持系统托盘右键菜单：显示/隐藏、切换词典、幽灵模式、退出 |
| 幽灵模式 | 点击穿透，窗口不影响其他操作 |
| 本地词典 | 支持内置词典和用户导入的 JSON 词典 |
| 音频播放 | 支持本地 TTS 和在线音频 |
| Yes/No 反馈 | 简化的二值反馈模式 |

## 技术栈

| 类别 | 技术 | 版本 |
|------|------|------|
| 框架 | Flutter SDK | >=3.0.0 <4.0.0 |
| 状态管理 | Provider | ^6.1.5+1 |
| 窗口管理 | window_manager | ^0.5.1 |
| 毛玻璃效果 | flutter_acrylic | ^1.1.4 |
| 系统托盘 | tray_manager | ^0.5.2 |
| 本地存储 | shared_preferences | ^2.2.3 |
| HTTP 客户端 | http | ^1.2.2 |
| 音频播放 | audioplayers | ^6.6.0 |
| TTS | flutter_tts | ^4.2.0 |
| 文件选择 | file_selector | ^1.1.0 |
| 路径获取 | path_provider | ^2.1.5 |

## 项目结构

```
lib/
├── main.dart                          # 应用入口、窗口/托盘/幽灵模式初始化
├── app/
│   ├── chime_app.dart                 # MaterialApp + MultiProvider
│   ├── chime_layout_tokens.dart       # 布局常量
│   ├── chime_runtime_config.dart      # 运行时配置
│   ├── chime_legal.dart              # 法律文本
│   └── chime_text_theme.dart          # 文本主题
├── domain/
│   ├── chime_models.dart             # 领域模型 (ChimeEntry, ChimeSettings)
│   └── repositories.dart             # 仓储接口
├── services/
│   ├── backend_api_client.dart       # HTTP 客户端 (用于在线音频)
│   ├── cache_manager.dart            # 缓存管理器
│   ├── audio_cache.dart              # 音频缓存
│   ├── dictionary_cache.dart         # 词典缓存
│   ├── desktop_shell_service.dart    # 窗口/托盘/幽灵模式
│   ├── managed_dictionary_storage.dart # 工作空间词典路径解析
│   ├── pronunciation_service.dart     # 发音服务
│   ├── yes_or_no_service.dart        # Yes/No 反馈服务
│   ├── yes_or_no_config.dart         # Yes/No 配置
│   ├── dictionary_management_service.dart # 词典管理
│   ├── dictionary_directory_resolver.dart  # 词典目录解析
│   ├── llm_config_service.dart       # LLM 配置 (预留)
│   ├── local_cache_service.dart      # 本地缓存服务
│   ├── chime_session_logger.dart     # 会话日志
│   ├── chime_app_support.dart        # 应用支持
│   ├── view_layout_metrics.dart      # 视图布局指标
│   └── window_layout_policy.dart     # 窗口布局策略
├── viewmodels/
│   ├── card_view_model.dart          # 词汇卡片 ViewModel
│   └── shell_view_model.dart         # Shell ViewModel
├── views/
│   ├── chime_card_view.dart          # 词汇卡片视图
│   └── chime_shell_view.dart         # Shell 容器视图
├── data/
│   ├── local_dictionary_repository.dart  # 本地词典仓库
│   └── settings_repository_impl.dart    # 设置仓库实现
└── widgets/
    └── typewriter_text.dart          # 打字机效果组件

data/
├── EN-ZH/                            # 英语-中文词典
│   └── CET4/
│       └── dictionary.json           # 内置 CET4 词典
└── chime_config.json                 # 配置文件 (可选)

assets/
└── chime-tray-icon.ico              # 托盘图标
```

## 数据模型

### ChimeEntry

词汇条目，包含单词、音标、释义、例句、音频路径。

```dart
class ChimeEntry {
  final String word;                  // 单词
  final String phonetic;              // 音标
  final String translation;           // 释义
  final String example;               // 例句
  final String? pronunciationAudioPath; // 音频路径
  final String? sourceId;             // 来源 ID
  final ChimeSourceType sourceType;   // 来源类型
}
```

### ChimeSettings

应用全局设置，包含主题、播放模式、语言等配置。

```dart
class ChimeSettings {
  final ChimeSourceType activeSource;         // 数据源
  final bool ghostMode;                       // 幽灵模式
  final ChimeThemeStyle themeStyle;          // 主题风格
  final ChimeFontStyle fontStyle;            // 字体风格
  final int rotationIntervalSeconds;         // 轮播间隔
  final WordPlaybackMode wordPlaybackMode;   // 播放模式
  final bool autoPlayPronunciationOnWordChange;
  final bool enableYesOrNo;
  final bool showTranslationWhenCollapsed;
  final bool showExampleWhenCollapsed;
  final ChimeLanguage nativeLanguage;
  final ChimeLanguage learningLanguage;
  final LocalDictionaryMode localDictionaryMode;
  final String localDictionaryFilePath;
  final String managedDictionaryFolder;
}
```

## 播放模式

| 模式 | 说明 |
|------|------|
| `sequential` | 顺序遍历词典 |
| `randomSequence` | 随机顺序遍历，预设顺序后顺序播放 |
| `randomPick` | 随机选取 |

## 数据源

| 模式 | 说明 |
|------|------|
| `localDictionary` | 本地 JSON 词典 |

本地词典支持两种模式：
- **内置词典**: 从 `data/EN-ZH/CET4/dictionary.json` 加载
- **自定义导入**: 用户通过文件选择器导入的词典

## 窗口配置

- 默认尺寸：350 × 400
- 无边框，透明
- 支持拖拽移动
- 最小尺寸：280 × 200
- 最大尺寸：800 × 800

## 托盘菜单

- 显示/隐藏 Chime
- 切换词典
- 幽灵模式开关
- 退出

## 版本

当前版本：1.0.0

## 平台支持

- macOS（已验证兼容 macOS 12+）
- Windows（理论上支持）
- Linux（可用）
- Android / iOS（基础支持，非核心场景）
