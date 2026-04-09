# Chime - 风铃词汇卡片

**Chime** 是一个毛玻璃（Aero Glass）风格的 Flutter 桌面小部件应用，用于展示和复习词汇。它是纯本地应用，无需网络连接即可运行。

## 功能特性

- **毛玻璃效果**：BackdropFilter 实现 Aero Glass 风格背景模糊
- **词汇卡片**：展示单词、音标、释义、例句
- **悬停展开**：鼠标悬停时显示释义与例句，离开后自动收缩
- **自动轮播**：可配置时间间隔自动切换单词（悬停时暂停）
- **本地词典**：支持内置词典和用户导入的 JSON 词典
- **托盘图标**：系统托盘右键菜单：显示/隐藏、切换词典、幽灵模式、退出
- **幽灵模式**：点击穿透，窗口不影响其他桌面操作
- **音频播放**：支持单词发音（本地 TTS 或在线音频）
- **Yes/No 反馈**：简化的二值反馈模式

## 系统架构

```
┌─────────────────────────────────────────────────────────────────┐
│                        Flutter Desktop App                       │
├─────────────────────────────────────────────────────────────────┤
│  UI Layer                                                       │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────────────┐│
│  │ ChimeCardView│  │ChimeShellView│  │   ChimeApp           ││
│  └──────────────┘  └──────────────┘  └──────────────────────┘│
│         │                │                                     │
├─────────┼────────────────┼─────────────────────────────────────┤
│  ViewModel Layer            │                                  │
│  ┌──────▼──────┐  ┌───────▼───────┐                          │
│  │CardViewModel │  │ ShellViewModel│                          │
│  └──────┬───────┘  └───────┬───────┘                          │
│         │                  │                                   │
├─────────┼──────────────────┼───────────────────────────────────┤
│  Service Layer            │                                   │
│  ┌──────▼──────┐  ┌───────▼───────┐  ┌───────────────────┐  │
│  │ Pronunciation│  │DesktopShell   │  │  CacheManager      │  │
│  │ Service      │  │ Service       │  │  (Disk + Memory)   │  │
│  └─────────────┘  └───────────────┘  └───────────────────┘  │
│                        │                                       │
├────────────────────────┼───────────────────────────────────────┤
│  Repository / Data Layer                                       │
│  ┌────────────────────▼────────────────────┐                  │
│  │  LocalDictionaryRepository               │                  │
│  │  (Managed Dictionary + Custom Import)    │                  │
│  └─────────────────────────────────────────┘                  │
└───────────────────────────────────────────────────────────────┘
```

## 快速开始

### 前置条件

- Flutter SDK >=3.0.0

### 1. 安装依赖

```bash
flutter pub get
```

### 2. 运行应用

```bash
flutter run
```

### 3. 构建发布版本

```bash
# macOS
flutter build macos --release

# macOS 打包 (ZIP)
./package_macos.sh

# macOS DMG
./create_dmg.sh
```

## 项目结构

```
Chime/
├── README.md                    # 本文件
├── CLAUDE.md                    # Claude Code 开发指南
├── pubspec.yaml                 # Flutter 依赖配置
├── docs/
│   ├── FRONTEND.md              # Flutter 前端技术手册
│   ├── MACOS_ENTITLEMENTS.md   # macOS 权限配置
│   ├── MACOS_FILE_ACCESS_AND_UI.md # macOS 文件访问与 UI 说明
│   └── THIRD_PARTY_NOTICES.md  # 第三方声明
├── lib/                         # Flutter 前端源码
│   ├── main.dart               # 应用入口
│   ├── app/                    # App 配置、主题、布局常量
│   ├── domain/                 # 领域模型和接口
│   ├── services/              # 服务层
│   ├── viewmodels/             # ViewModel (状态管理)
│   ├── views/                  # UI 视图
│   ├── data/                   # 数据仓库实现
│   └── widgets/                # 可复用组件
├── data/                        # 数据目录
│   ├── EN-ZH/                  # 英语-中文词典
│   │   └── CET4/
│   │       └── dictionary.json
│   └── chime_config.json       # 配置文件 (可选)
├── assets/                      # 静态资源
│   └── chime-tray-icon.ico    # 托盘图标
├── test/                        # 测试代码
└── web_publicize/              # 宣发网页
    └── backend/                # 宣发网站后端 (FastAPI)
```

## 缓存与数据

### 数据目录

Chime 使用工作空间管理的数据目录：

- **macOS**: `~/Library/Containers/com.example.Chime/Data/Documents/Chime/data/`
- **Windows**: 文档目录下
- **Linux**: `~/.local/share/chime/data/`

### 内置词典

内置词典位于 `data/EN-ZH/CET4/dictionary.json`，可按需替换或添加新词典。

### 导入自定义词典

通过设置界面可以导入自定义 JSON 词典文件。

## 技术栈

### Flutter 前端

| 技术 | 版本 | 用途 |
|------|------|------|
| Flutter SDK | >=3.0.0 | 跨平台框架 |
| Provider | ^6.1.5+1 | 状态管理 |
| window_manager | ^0.5.1 | 窗口控制 |
| flutter_acrylic | ^1.1.4 | 毛玻璃效果 |
| tray_manager | ^0.5.2 | 系统托盘 |
| shared_preferences | ^2.2.3 | 本地存储 |
| http | ^1.2.2 | HTTP 客户端 (用于音频) |
| audioplayers | ^6.6.0 | 音频播放 |
| flutter_tts | ^4.2.0 | TTS 语音合成 |
| path_provider | ^2.1.5 | 路径获取 |
| file_selector | ^1.1.0 | 文件选择 |

## 相关文档

- [Flutter 前端技术手册](docs/FRONTEND.md)
- [macOS 权限配置](docs/MACOS_ENTITLEMENTS.md)
- [macOS 文件访问与 UI](docs/MACOS_FILE_ACCESS_AND_UI.md)
- [第三方声明](docs/THIRD_PARTY_NOTICES.md)

## 版本

当前版本：1.0.0

## 许可

本项目仅供学习研究使用。
