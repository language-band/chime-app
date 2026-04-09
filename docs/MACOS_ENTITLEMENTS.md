# Chime macOS permissions & entitlements audit

This document maps **features → sandbox entitlements / Info.plist** so distribution builds behave correctly.

## Current entitlements

| Key | DebugProfile | Release | Why |
|-----|--------------|---------|-----|
| `com.apple.security.app-sandbox` | ✅ | ✅ | Required for Mac App Store / hardened distribution. |
| `com.apple.security.cs.allow-jit` | ✅ | ❌ | Debug/profile only: Dart VM JIT. **Not** in Release (AOT). |
| `com.apple.security.network.client` | ✅ | ✅ | **Outbound HTTP/HTTPS** (`http` package: official API, custom API, Lyre, downloads, pronunciation URLs). |
| `com.apple.security.network.server` | ✅ | ❌ | Debug: tooling (e.g. VM service). Chime does **not** need an inbound listener in Release. |
| `com.apple.security.files.user-selected.read-write` | ✅ | ✅ | `file_selector` import: user-picked dictionary JSON (+ optional `resource/` copy). |

## Feature → dependency → permission

| Feature | Package / API | macOS need |
|---------|---------------|------------|
| Settings persistence | `shared_preferences` | Sandboxed app container only — **no extra entitlement**. |
| Managed dictionary dir | `path_provider` → Application Support | Container paths — **no extra entitlement**. |
| Import dictionary file | `file_selector` | **`user-selected.read-write`** (declared). |
| Dictionary / Lyre HTTP | `http` | **`network.client`** (was missing on Release — **now added**). |
| Play pronunciation | `audioplayers` | Files inside container or **HTTPS** (needs **`network.client`** for remote). |
| Window / tray / blur | `window_manager`, `tray_manager`, `flutter_acrylic` | No extra sandbox keys beyond defaults; tray is in-process. |

## Not used (no entitlement required today)

- Microphone / camera / location / contacts / calendar / photos  
- Apple Events automation  
- Bluetooth / USB  
- Arbitrary folders (Desktop/Documents) **without** file picker — not supported by design; use import or managed `data/`.

## Optional future entitlements (only if you add features)

| If you add… | Consider |
|-------------|----------|
| Re-open same folder without picker every launch | `com.apple.security.files.bookmarks` + security-scoped bookmarks |
| Read Downloads without picker | `com.apple.security.files.downloads.read-only` (still prefer picker) |
| Local HTTPS server / WebSocket server | `com.apple.security.network.server` **in Release** (narrow scope) |

## Info.plist usage strings

Chime’s `macos/Runner/Info.plist` has **no** `NS*UsageDescription` keys — correct for current code (no mic/camera/location APIs).

If you later add **recording** or **screen capture**, add the matching `NSMicrophoneUsageDescription` / `NSScreenCaptureUsageDescription` (etc.).

## App Transport Security (ATS) — not an entitlement

Default API URLs include **`http://` (cleartext)**. For strict ATS you may need `NSAppTransportSecurity` exceptions in `Info.plist` for dev hosts (e.g. localhost). That is separate from sandbox entitlements.

## Hardened Runtime & notarization

For distribution outside the App Store, enable **Hardened Runtime** in Xcode and follow Apple notarization steps. Entitlements above must match what the binary actually uses.

## Bundle identifier

`PRODUCT_BUNDLE_IDENTIFIER` is still `com.example.chime` in `macos/Runner/Configs/AppInfo.xcconfig` — replace with your real ID before App Store / notarization branding.
