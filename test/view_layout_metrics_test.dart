import 'package:chime/services/view_layout_metrics.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('layoutKeyFragment changes when inputs change', () {
    const a = ViewLayoutMetrics(
      devicePixelRatio: 1.0,
      textScale: 1.0,
      viewLogicalSize: null,
    );
    const b = ViewLayoutMetrics(
      devicePixelRatio: 1.25,
      textScale: 1.1,
      viewLogicalSize: Size(276, 320),
    );
    expect(a.layoutKeyFragment(), isNot(b.layoutKeyFragment()));
  });
}
