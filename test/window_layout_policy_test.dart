import 'package:chime/domain/chime_models.dart';
import 'package:chime/services/view_layout_metrics.dart';
import 'package:chime/services/window_layout_policy.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DefaultWindowLayoutPolicy', () {
    const policy = DefaultWindowLayoutPolicy();
    final settings = ChimeSettings.defaults();

    test('resolve returns finite positive size', () {
      final m = ViewLayoutMetrics.coldStart(devicePixelRatio: 1.25);
      final s = policy.resolve(
        expanded: true,
        settings: settings,
        metrics: m,
      );
      expect(s.width, greaterThan(100));
      expect(s.height, greaterThan(100));
      expect(s.width.isFinite, isTrue);
      expect(s.height.isFinite, isTrue);
    });

    test('grows with textScale within clamp', () {
      const smallMetrics = ViewLayoutMetrics(
        devicePixelRatio: 1.0,
        textScale: 1.0,
        viewLogicalSize: null,
      );
      const largeMetrics = ViewLayoutMetrics(
        devicePixelRatio: 1.0,
        textScale: 1.4,
        viewLogicalSize: null,
      );
      final small = policy.resolve(
        expanded: false,
        settings: settings,
        metrics: smallMetrics,
      );
      final large = policy.resolve(
        expanded: false,
        settings: settings,
        metrics: largeMetrics,
      );
      expect(large.height, greaterThanOrEqualTo(small.height));
      expect(large.width, greaterThanOrEqualTo(small.width));
    });

    test('viewLogicalSize alone does not prevent collapsed window height', () {
      const metrics = ViewLayoutMetrics(
        devicePixelRatio: 1.0,
        textScale: 1.0,
        viewLogicalSize: Size(276, 288),
      );
      final collapsed = policy.resolve(
        expanded: false,
        settings: settings,
        metrics: metrics,
      );
      final expanded = policy.resolve(
        expanded: true,
        settings: settings,
        metrics: metrics,
      );
      expect(collapsed.height, lessThan(expanded.height));
    });

    test('targetLogicalSize enlarges when native view needs more height', () {
      const m = ViewLayoutMetrics(
        devicePixelRatio: 1.0,
        textScale: 1.0,
        viewLogicalSize: null,
      );
      final base = policy.resolve(
        expanded: true,
        settings: settings,
        metrics: m,
      );
      final withTarget = policy.resolve(
        expanded: true,
        settings: settings,
        metrics: m,
        targetLogicalSize: Size(base.width, base.height + 40),
      );
      expect(withTarget.height, greaterThanOrEqualTo(base.height + 39));
    });
  });
}
