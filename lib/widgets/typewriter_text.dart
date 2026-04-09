import 'package:flutter/material.dart';

/// Reveals text progressively using a single animation controller.
class TypewriterText extends StatefulWidget {
  const TypewriterText(
    this.text, {
    super.key,
    this.duration = const Duration(milliseconds: 800),
    this.style,
    this.textAlign,
    this.maxLines,
    this.minFontSize,
  });

  final String text;
  final Duration duration;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final double? minFontSize;

  @override
  State<TypewriterText> createState() => _TypewriterTextState();
}

class _TypewriterTextState extends State<TypewriterText> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<int> _length;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
    final len = widget.text.length;
    _length = IntTween(begin: 0, end: len).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );
    _controller.forward();
  }

  @override
  void didUpdateWidget(TypewriterText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text || oldWidget.duration != widget.duration) {
      _controller.duration = widget.duration;
      _controller.reset();
      _length = IntTween(begin: 0, end: widget.text.length).animate(
        CurvedAnimation(parent: _controller, curve: Curves.easeOut),
      );
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _length,
      builder: (context, _) {
        final n = _length.value.clamp(0, widget.text.length);
        final text = widget.text.substring(0, n);
        return LayoutBuilder(
          builder: (context, constraints) {
            final fittedStyle = _resolveFittedStyle(
              context: context,
              text: text,
              maxWidth: constraints.maxWidth,
            );
            return Text(
              text,
              style: fittedStyle,
              textAlign: widget.textAlign,
              maxLines: widget.maxLines,
              overflow:
                  widget.maxLines == null ? null : TextOverflow.ellipsis,
            );
          },
        );
      },
    );
  }

  TextStyle? _resolveFittedStyle({
    required BuildContext context,
    required String text,
    required double maxWidth,
  }) {
    final baseStyle = widget.style;
    final baseFontSize = baseStyle?.fontSize;
    final minFontSize = widget.minFontSize;
    if (baseStyle == null ||
        baseFontSize == null ||
        minFontSize == null ||
        widget.maxLines == null ||
        !maxWidth.isFinite) {
      return baseStyle;
    }

    final textDirection = Directionality.of(context);
    final textScaler = MediaQuery.textScalerOf(context);
    var currentFontSize = baseFontSize;
    while (currentFontSize > minFontSize) {
      final painter = TextPainter(
        text: TextSpan(
          text: text,
          style: baseStyle.copyWith(fontSize: currentFontSize),
        ),
        textAlign: widget.textAlign ?? TextAlign.start,
        textDirection: textDirection,
        textScaler: textScaler,
        maxLines: widget.maxLines,
        ellipsis: '…',
      )..layout(maxWidth: maxWidth);
      if (!painter.didExceedMaxLines) {
        return baseStyle.copyWith(fontSize: currentFontSize);
      }
      currentFontSize -= 0.5;
    }

    return baseStyle.copyWith(fontSize: minFontSize);
  }
}
