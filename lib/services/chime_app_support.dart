import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// Stable per-user directory for Chime data and logs.
///
/// On Windows, [getApplicationSupportDirectory] follows version-info company
/// name (e.g. `…\Lulin P\Chime`). We use `%LOCALAPPDATA%\Chime` instead so
/// paths stay short and predictable. Other platforms keep path_provider.
Future<Directory> getChimeApplicationSupportDirectory() async {
  if (Platform.isWindows) {
    final local = Platform.environment['LOCALAPPDATA'];
    if (local != null && local.isNotEmpty) {
      final dir = Directory('$local${Platform.pathSeparator}Chime');
      await dir.create(recursive: true);
      return dir;
    }
  }
  return getApplicationSupportDirectory();
}
