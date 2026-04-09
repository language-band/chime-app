import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

const String chimeAppName = 'Chime';
const String chimeAppVersion = '1.0.0';
const String chimeContactEmail = 'Jonahpeng@outlook.com';
const String chimeCopyright =
    'Copyright © 2026 Lulin P. All rights reserved.';
const String chimeDisclaimer =
    'This software is provided "as is", without warranty of any kind. '
    'The author is not liable for direct or indirect data loss, service '
    'interruption, or any other damages caused by use of the application.';

final GlobalKey<NavigatorState> chimeNavigatorKey = GlobalKey<NavigatorState>();

void registerChimeLicenses() {
  LicenseRegistry.addLicense(() async* {
    yield const LicenseEntryWithLineBreaks(
      <String>['Chime'],
      '$chimeAppName\n'
      'Version: $chimeAppVersion\n'
      '$chimeCopyright\n'
      'Contact: $chimeContactEmail\n\n'
      '$chimeDisclaimer\n\n'
      'This product is built with Flutter and third-party open-source '
      'packages. Use "View Licenses" in the About dialog to inspect bundled '
      'license texts for included dependencies.',
    );
  });
}

void showChimeAboutDialog(BuildContext context) {
  showAboutDialog(
    context: context,
    applicationName: chimeAppName,
    applicationVersion: 'v$chimeAppVersion',
    applicationLegalese: chimeCopyright,
    applicationIcon: ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Image.asset(
        'web/icons/Icon-192.png',
        width: 48,
        height: 48,
      ),
    ),
  );
}
