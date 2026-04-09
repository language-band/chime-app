import 'dart:io' show Platform;

import 'package:flutter/material.dart';

/// Ensures IPA and other phonetic symbols render on macOS (avoids "tofu"
/// boxes when the default UI font lacks those code points).
TextStyle phoneticTextStyle(TextStyle base) {
  if (Platform.isMacOS) {
    return base.copyWith(
      fontFamily: 'Menlo',
      fontFamilyFallback: const <String>[
        'Courier',
        'Monaco',
        'Apple Color Emoji',
      ],
    );
  }
  if (Platform.isWindows) {
    return base.copyWith(
      fontFamilyFallback: const <String>[
        'Segoe UI Symbol',
        'Segoe UI',
        'Arial Unicode MS',
        'Consolas',
      ],
    );
  }
  return base.copyWith(
    fontFamilyFallback: const <String>[
      'Noto Sans',
      'DejaVu Sans',
      'Arial Unicode MS',
    ],
  );
}
