# macOS: sandbox, file access, and UI notes

## Why turning off App Sandbox “fixes” JSON reads

With **App Sandbox enabled** (`com.apple.security.app-sandbox` = true), macOS only allows:

- Read/write inside the app **container** (e.g. `~/Library/Containers/<Bundle ID>/Data/...`)
- Access to **user-selected** files, if you declare the right **entitlements** and use the system picker (e.g. `file_selector`)
- Other narrow exceptions (temporary dirs, etc.)

If code tries to open an arbitrary path (Desktop, Downloads, another app’s folder) **without** going through the picker (or without a security-scoped bookmark), reads fail. Disabling the sandbox removes those rules, which is why debugging with sandbox off “works” — but **distribution** on the Mac App Store (and good security practice) expects sandbox on.

Chime is designed to:

- Keep **managed dictionaries** under `Application Support` inside the container (via `path_provider` + sync from assets).
- Use **Import dictionary folder…** with `file_selector`’s **folder** picker (`getDirectoryPath`), which requires:

  `com.apple.security.files.user-selected.read-write` in **both**  
  `DebugProfile.entitlements` and `Release.entitlements`.

### Why pick a folder (not only a `.json` file)?

Sandboxed macOS only grants access to what the user selects. Choosing a **single JSON file** does **not** allow reading the sibling `resource/` directory, so pronunciation files are **not copied** during import and playback fails. Selecting the **parent folder** that contains `dictionary.json` and `resource/` gives the app permission to read and copy both.

For **stable release**, keep sandbox **on** and rely on the entitlements above plus managed/import flows — do not require arbitrary filesystem paths.

## IPA / phonetic “tofu” boxes

The default UI font on macOS may not include all **IPA** code points. Chime applies **Menlo** (and fallbacks) to phonetic lines so symbols like `ɔ`, `ɹ`, etc. render reliably.

## Black corners vs Windows “acrylic”

On Windows, `WindowEffect.transparent` is handled by the Win32 plugin. On macOS, `flutter_acrylic` installs a full-window `NSVisualEffectView` under Flutter. A **HUD-style** material plus a rectangular blur layer does not match Flutter’s **rounded** `ClipRRect`, which exposes dark “ears” at the corners.

Chime therefore uses **`WindowEffect.transparent`** → `underWindowBackground` (lighter, less boxy than `hudWindow`), **clips the native `contentView` layer** to the same **28 pt** radius as the Flutter card (`MainFlutterWindow.swift`), and **disables the large `BoxShadow`** on the card on macOS (shadows were painting as a second dark rounded shape outside the clip).

## Local pronunciation audio on macOS

`audioplayers` + `AVPlayer` can be picky about file paths. `PronunciationService` tries **`file://` `UrlSource`**, then **`DeviceFileSource` with MIME type**, then **`BytesSource`** (temp file) as fallbacks when `Platform.isMacOS`.

**Troubleshooting no sound:** Run the app from **Terminal** (`flutter run -d macos`) or **Xcode** and watch for lines starting with **`chime.audio:`** (stdout) and **`audioplayers:`** messages from the native player. `audioplayers` often reports failure on the **event stream** after `play()` completes, not as a Dart exception—those are now forwarded to the same log. Filter **Console.app** with subsystem/name `chime.audio` if you use `dart:developer` logging.

## See also

- **[MACOS_ENTITLEMENTS.md](./MACOS_ENTITLEMENTS.md)** — full sandbox entitlement audit (network, file picker, what we do **not** need).
