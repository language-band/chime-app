import 'package:flutter/material.dart';

/// Logical layout tokens for the Chime card (dp). Prefer over scattered literals.
@immutable
class ChimeLayoutTokens extends ThemeExtension<ChimeLayoutTokens> {
  const ChimeLayoutTokens({
    required this.cardCornerRadius,
    required this.cardPadding,
    required this.expandedContentMaxWidth,
    required this.examplePanelMaxWidth,
    required this.examplePanelPadding,
    required this.examplePanelRadius,
    required this.collapsedExamplePanelMaxWidth,
    required this.collapsedExamplePanelPadding,
    required this.collapsedExamplePanelRadius,
    required this.minTouchTarget,
  });

  /// Default card chrome (matches historical design).
  static const ChimeLayoutTokens standard = ChimeLayoutTokens(
    cardCornerRadius: 28,
    cardPadding: 15,
    // Inner width ≈ 276 − 2×padding; use full track for word row + example.
    expandedContentMaxWidth: 246,
    examplePanelMaxWidth: 246,
    examplePanelPadding: 13,
    examplePanelRadius: 15,
    collapsedExamplePanelMaxWidth: 246,
    collapsedExamplePanelPadding: 11,
    collapsedExamplePanelRadius: 13,
    minTouchTarget: 44,
  );

  final double cardCornerRadius;
  final double cardPadding;
  final double expandedContentMaxWidth;
  final double examplePanelMaxWidth;
  final double examplePanelPadding;
  final double examplePanelRadius;
  final double collapsedExamplePanelMaxWidth;
  final double collapsedExamplePanelPadding;
  final double collapsedExamplePanelRadius;
  final double minTouchTarget;

  @override
  ChimeLayoutTokens copyWith({
    double? cardCornerRadius,
    double? cardPadding,
    double? expandedContentMaxWidth,
    double? examplePanelMaxWidth,
    double? examplePanelPadding,
    double? examplePanelRadius,
    double? collapsedExamplePanelMaxWidth,
    double? collapsedExamplePanelPadding,
    double? collapsedExamplePanelRadius,
    double? minTouchTarget,
  }) {
    return ChimeLayoutTokens(
      cardCornerRadius: cardCornerRadius ?? this.cardCornerRadius,
      cardPadding: cardPadding ?? this.cardPadding,
      expandedContentMaxWidth:
          expandedContentMaxWidth ?? this.expandedContentMaxWidth,
      examplePanelMaxWidth: examplePanelMaxWidth ?? this.examplePanelMaxWidth,
      examplePanelPadding: examplePanelPadding ?? this.examplePanelPadding,
      examplePanelRadius: examplePanelRadius ?? this.examplePanelRadius,
      collapsedExamplePanelMaxWidth:
          collapsedExamplePanelMaxWidth ?? this.collapsedExamplePanelMaxWidth,
      collapsedExamplePanelPadding:
          collapsedExamplePanelPadding ?? this.collapsedExamplePanelPadding,
      collapsedExamplePanelRadius:
          collapsedExamplePanelRadius ?? this.collapsedExamplePanelRadius,
      minTouchTarget: minTouchTarget ?? this.minTouchTarget,
    );
  }

  @override
  ThemeExtension<ChimeLayoutTokens> lerp(
    ThemeExtension<ChimeLayoutTokens>? other,
    double t,
  ) {
    if (other is! ChimeLayoutTokens) {
      return this;
    }
    double l(double a, double b) => a + (b - a) * t;
    return ChimeLayoutTokens(
      cardCornerRadius: l(cardCornerRadius, other.cardCornerRadius),
      cardPadding: l(cardPadding, other.cardPadding),
      expandedContentMaxWidth:
          l(expandedContentMaxWidth, other.expandedContentMaxWidth),
      examplePanelMaxWidth: l(examplePanelMaxWidth, other.examplePanelMaxWidth),
      examplePanelPadding: l(examplePanelPadding, other.examplePanelPadding),
      examplePanelRadius: l(examplePanelRadius, other.examplePanelRadius),
      collapsedExamplePanelMaxWidth: l(
        collapsedExamplePanelMaxWidth,
        other.collapsedExamplePanelMaxWidth,
      ),
      collapsedExamplePanelPadding: l(
        collapsedExamplePanelPadding,
        other.collapsedExamplePanelPadding,
      ),
      collapsedExamplePanelRadius: l(
        collapsedExamplePanelRadius,
        other.collapsedExamplePanelRadius,
      ),
      minTouchTarget: l(minTouchTarget, other.minTouchTarget),
    );
  }
}

extension ChimeLayoutTokensContext on BuildContext {
  ChimeLayoutTokens get chimeLayout =>
      Theme.of(this).extension<ChimeLayoutTokens>() ??
      ChimeLayoutTokens.standard;
}
