import 'dart:ui' show FlutterView;

import 'package:flutter/material.dart';

/// Immutable snapshot of inputs that affect native window sizing and density.
///
/// [viewLogicalSize] is the Flutter view's logical size in logical pixels when
/// known (after layout). Used with [WindowLayoutPolicy] to reconcile native
/// window size with the embedded view (see [DefaultWindowLayoutPolicy]).
@immutable
class ViewLayoutMetrics {
  const ViewLayoutMetrics({
    required this.devicePixelRatio,
    required this.textScale,
    this.viewLogicalSize,
  });

  /// Typically from [FlutterView.devicePixelRatio] (display / accessibility scale).
  final double devicePixelRatio;

  /// Typically [TextScaler.scale]`(1.0)` — reflects system **text** scaling,
  /// not always Windows **display** scale.
  final double textScale;

  /// Logical size of the render view (`physicalSize / devicePixelRatio`), if known.
  final Size? viewLogicalSize;

  /// Build from the current [FlutterView] and [MediaQueryData] (after first frame).
  factory ViewLayoutMetrics.fromViewAndMediaQuery({
    required FlutterView view,
    required MediaQueryData mediaQuery,
  }) {
    final dpr = view.devicePixelRatio;
    final logical = view.physicalSize.isEmpty
        ? null
        : Size(
            view.physicalSize.width / dpr,
            view.physicalSize.height / dpr,
          );
    return ViewLayoutMetrics(
      devicePixelRatio: dpr,
      textScale: mediaQuery.textScaler.scale(1.0),
      viewLogicalSize: logical,
    );
  }

  /// Before the first Flutter frame (cold start path).
  factory ViewLayoutMetrics.coldStart({double devicePixelRatio = 1.0}) {
    return ViewLayoutMetrics(
      devicePixelRatio: devicePixelRatio,
      textScale: 1.0,
      viewLogicalSize: null,
    );
  }

  String layoutKeyFragment() {
    final view = viewLogicalSize;
    final viewPart = view == null
        ? 'noview'
        : '${view.width.toStringAsFixed(1)}x${view.height.toStringAsFixed(1)}';
    return '${devicePixelRatio.toStringAsFixed(3)}-${textScale.toStringAsFixed(3)}-$viewPart';
  }
}
