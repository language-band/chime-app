import 'dart:math' as math;

import 'package:chime/domain/chime_models.dart';
import 'package:chime/services/view_layout_metrics.dart';
import 'package:flutter/material.dart';

/// Computes the native window [Size] in **logical pixels** (same units as
/// Flutter layout and `window_manager` on supported platforms).
///
/// Contract: [resolve] must be pure given inputs (no I/O), so it is unit-testable.
abstract class WindowLayoutPolicy {
  Size resolve({
    required bool expanded,
    required ChimeSettings settings,
    required ViewLayoutMetrics metrics,

    /// When non-null, policy may grow the window so declared size matches what
    /// Flutter actually laid out (native/view reconciliation).
    Size? targetLogicalSize,
  });
}

/// Design-time card dimensions for each [ChimeSettings] collapse mode.
@immutable
class ChimeWindowDesignScheme {
  const ChimeWindowDesignScheme({
    required this.collapsedSize,
    required this.expandedSize,
  });

  final Size collapsedSize;
  final Size expandedSize;

  static ChimeWindowDesignScheme fromSettings(ChimeSettings settings) {
    final showsTranslation = settings.showTranslationWhenCollapsed;
    final showsExample = settings.showExampleWhenCollapsed;

    if (showsTranslation && showsExample) {
      return const ChimeWindowDesignScheme(
        collapsedSize: Size(276, 262),
        expandedSize: Size(276, 328),
      );
    }
    if (showsTranslation) {
      return const ChimeWindowDesignScheme(
        collapsedSize: Size(276, 184),
        expandedSize: Size(276, 312),
      );
    }
    if (showsExample) {
      return const ChimeWindowDesignScheme(
        collapsedSize: Size(276, 224),
        expandedSize: Size(276, 312),
      );
    }
    return const ChimeWindowDesignScheme(
      collapsedSize: Size(276, 145),
      expandedSize: Size(276, 288),
    );
  }
}

/// Default policy: design [ChimeWindowDesignScheme] scaled by [textScale], plus
/// optional reconciliation via [targetLogicalSize] only (native client smaller
/// than Flutter view). Do **not** merge [ViewLayoutMetrics.viewLogicalSize] here:
/// after hover-out the view still reports the previous large size for a frame,
/// which would block shrinking to [collapsedSize].
class DefaultWindowLayoutPolicy implements WindowLayoutPolicy {
  const DefaultWindowLayoutPolicy();

  static const double _minTextScale = 0.9;
  static const double _maxTextScale = 1.55;

  /// If the embedded view is shorter than our target by more than this (logical px),
  /// bump height so hit-testing matches painted content.
  static const double _reconcileEpsilon = 4.0;

  @override
  Size resolve({
    required bool expanded,
    required ChimeSettings settings,
    required ViewLayoutMetrics metrics,
    Size? targetLogicalSize,
  }) {
    final scheme = ChimeWindowDesignScheme.fromSettings(settings);
    final base = expanded ? scheme.expandedSize : scheme.collapsedSize;
    final textFactor = metrics.textScale.clamp(_minTextScale, _maxTextScale);

    // Display scaling often changes DPR without changing textScaler; nudge size
    // sublinearly so 125–200% machines get a bit more room without double-counting
    // Flutter's own logical coordinate system.
    final dpr = metrics.devicePixelRatio.clamp(1.0, 3.0);
    final dprFactor = 1.0 + 0.15 * math.max(0.0, dpr - 1.0);
    final combined = (textFactor * dprFactor).clamp(_minTextScale, 1.85);

    var width = (base.width * combined).roundToDouble();
    var height = (base.height * combined).roundToDouble();

    final reconcileTarget = targetLogicalSize;
    if (reconcileTarget != null) {
      if (reconcileTarget.width > width + _reconcileEpsilon) {
        width = reconcileTarget.width.ceilToDouble();
      }
      if (reconcileTarget.height > height + _reconcileEpsilon) {
        height = reconcileTarget.height.ceilToDouble();
      }
    }

    return Size(width, height);
  }
}
