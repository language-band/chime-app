# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

**Chime** is a Flutter desktop application (macOS/Windows) for displaying vocabulary cards with a frosted glass (Aero Glass) aesthetic. It is a **pure local application** with no backend dependency - all data is stored and processed locally.

## Architecture

```
Flutter Desktop App (Local-only)
└── lib/
    ├── data/local_dictionary_repository.dart  # Local dictionary repository
    ├── services/cache_manager.dart            # Disk + memory cache
    └── services/desktop_shell_service.dart   # Window + tray + ghost mode
```

**Note**: This is a pure local application. No backend server is required.

## Common Commands

### Flutter (Frontend)

```bash
# Install dependencies
flutter pub get

# Run the app
flutter run

# Run tests
flutter test

# Run a specific test file
flutter test test/managed_dictionary_storage_test.dart

# Build for macOS
flutter build macos --release

# macOS packaging (ZIP)
./package_macos.sh

# macOS DMG creation
./create_dmg.sh

# Analyze code
flutter analyze
```

## Architecture Details

### State Management

Provider pattern with `ChangeNotifier` ViewModels:
- `ShellViewModel` - window visibility, ghost mode, settings persistence
- `CardViewModel` - vocabulary card state, pronunciation, yes/no feedback

### Data Flow

```
DictionaryRepository (interface)
└── LocalDictionaryRepository
    ├── Managed dictionary (bundled) → data/EN-ZH/CET4/dictionary.json
    └── Custom dictionary (imported) → user-selected JSON file

SettingsRepository (interface)
└── SettingsRepositoryImpl → shared_preferences
```

### Core Services

- `CacheManager` - Unified cache coordinator (DictionaryCache + AudioCache)
- `LocalDictionaryRepository` - Local dictionary management
- `DesktopShellService` - window_manager + tray_manager integration, ghost mode
- `ManagedDictionaryStorage` - Workspace-aware dictionary path resolution
- `PronunciationService` - Audio playback (audioplayers + flutter_tts)
- `YesOrNoService` - Binary feedback card system
- `BackendApiClient` - HTTP client for downloading online audio

### Playback Modes

| Mode | Strategy |
|------|----------|
| `sequential` | Sequential iteration through dictionary |
| `randomSequence` | Random order with preset sequence |
| `randomPick` | Random pick from dictionary |

## Project Structure

```
lib/
├── main.dart                    # Entry point, dependency injection wiring
├── app/
│   ├── chime_app.dart           # MaterialApp + MultiProvider setup
│   ├── chime_layout_tokens.dart # Layout constants
│   ├── chime_runtime_config.dart # Build-time flags (debug overlays)
│   ├── chime_legal.dart         # Legal text
│   └── chime_text_theme.dart     # Text theme
├── domain/
│   ├── chime_models.dart       # ChimeEntry, ChimeSettings, enums
│   └── repositories.dart       # Abstract repository interfaces
├── services/
│   ├── cache_manager.dart          # Disk + memory cache coordinator
│   ├── audio_cache.dart            # MP3 file cache
│   ├── dictionary_cache.dart       # JSON disk cache
│   ├── desktop_shell_service.dart  # Window + tray + ghost mode
│   ├── managed_dictionary_storage.dart  # Workspace path resolution
│   ├── pronunciation_service.dart   # Audio playback
│   ├── yes_or_no_service.dart     # Yes/No feedback
│   ├── yes_or_no_config.dart      # Yes/No config
│   ├── dictionary_management_service.dart  # Dictionary management
│   ├── dictionary_directory_resolver.dart   # Dictionary dir resolver
│   ├── llm_config_service.dart    # LLM config (reserved)
│   ├── local_cache_service.dart   # Local cache service
│   ├── chime_session_logger.dart  # Session logging
│   ├── chime_app_support.dart    # App support
│   ├── view_layout_metrics.dart   # View layout metrics
│   ├── window_layout_policy.dart  # Window layout policy
│   └── backend_api_client.dart    # HTTP client (for online audio)
├── viewmodels/
│   ├── card_view_model.dart
│   └── shell_view_model.dart
├── views/
│   ├── chime_card_view.dart    # Main vocabulary card UI
│   └── chime_shell_view.dart    # Shell container
├── data/
│   ├── local_dictionary_repository.dart  # Local dictionary repo
│   └── settings_repository_impl.dart     # Settings repository
└── widgets/
    └── typewriter_text.dart     # Typewriter text component

data/                           # Workspace-managed data
├── EN-ZH/
│   └── CET4/
│       └── dictionary.json      # Bundled dictionary
└── chime_session.log           # Session log

docs/
├── FRONTEND.md                 # Flutter frontend technical manual
├── BACKEND.md                 # Backend not applicable (local-only app)
├── MACOS_ENTITLEMENTS.md      # macOS entitlements
├── MACOS_FILE_ACCESS_AND_UI.md # macOS file access and UI notes
└── THIRD_PARTY_NOTICES.md     # Third party notices
```

## macOS Window Configuration

- Uses `flutter_acrylic` for transparent window effect
- `Window.setEffect(effect: WindowEffect.transparent)` for macOS
- Native contentView clipped in `MainFlutterWindow.swift` to match card radius
- Minimum deployment target: macOS 10.15 (configured in `macos/Podfile`)

### Window Model

- Frameless, transparent, 350×400 default size
- Hidden title bar with custom drag handling via `windowManager.startDragging()`
- Ghost mode: `windowManager.setIgnoreMouseEvents(ignore, forward: true)`
- `WindowLayoutPolicy` resolves collapsed/expanded sizes based on settings

### Tray Manager

- Left-click: show context menu (macOS) or toggle visibility (Windows)
- Right-click: context menu
- Menu items: Ghost Mode toggle, Yes/No mode toggle, About, Quit

### Session Logging

- `ChimeSessionLogger` writes to `data/chime_session.log` (workspace-managed path)
- Boot sequence logs (`[boot]`, `[window]`) help diagnose startup issues

## Local Dictionary Format

Dictionary JSON file format:
```json
{
  "words": [
    {
      "word": "hello",
      "phonetic": "/həˈloʊ/",
      "translation": "你好",
      "example": "Hello, how are you?"
    }
  ]
}
```

## Documentation

- [README.md](../README.md) - Project overview and quick start
- [docs/FRONTEND.md](./FRONTEND.md) - Flutter frontend technical manual
- [docs/BACKEND.md](./BACKEND.md) - Backend not applicable (local-only app)
- [docs/MACOS_ENTITLEMENTS.md](./MACOS_ENTITLEMENTS.md) - macOS entitlements
- [docs/MACOS_FILE_ACCESS_AND_UI.md](./MACOS_FILE_ACCESS_AND_UI.md) - macOS file access and UI

## Pending Tasks

### High Priority

- [ ] Flutter prefetch next word - background fetch while displaying current word
- [ ] Flutter audio preloading - prefetch pronunciation audio

### Medium Priority

- [ ] Improve audio playback reliability
- [ ] Add more bundled dictionaries

### Low Priority

- [ ] Performance optimization for large dictionaries
- [ ] Linux desktop support improvements

## Future Work

- [ ] Additional language support
- [ ] Dictionary import/export formats
- [ ] Cloud sync for settings (optional, user-controlled)
