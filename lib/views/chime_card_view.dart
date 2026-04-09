import 'dart:async';
import 'dart:io' show Platform;
import 'dart:math';
import 'dart:ui';

import 'package:chime/app/chime_layout_tokens.dart';
import 'package:chime/app/chime_runtime_config.dart';
import 'package:chime/app/chime_text_theme.dart';
import 'package:chime/domain/chime_models.dart';
import 'package:chime/services/view_layout_metrics.dart';
import 'package:chime/services/window_layout_policy.dart';
import 'package:chime/viewmodels/card_view_model.dart';
import 'package:chime/viewmodels/shell_view_model.dart';
import 'package:chime/widgets/typewriter_text.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class ChimeCardView extends StatelessWidget {
  const ChimeCardView({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer2<ShellViewModel, CardViewModel>(
      builder: (context, shellViewModel, cardViewModel, _) {
        final visuals = _CardVisuals.fromSettings(shellViewModel.settings);
        final typography =
            _TypographyScale.fromStyle(shellViewModel.settings.fontStyle);
        final entry = cardViewModel.entry;
        final hasError = cardViewModel.errorMessage != null && entry == null;
        final shouldUseExpandedWindow = cardViewModel.isExpanded ||
            hasError ||
            (cardViewModel.isLoading && entry == null);
        final isYesOrNoFeedbackActive = cardViewModel.isShowingYesOrNoFeedback;
        final yesOrNoFeedbackCorrect = cardViewModel.lastYesOrNoAnswerCorrect;
        final studyCardKey = ValueKey<String>(
          'study-${entry?.word ?? 'none'}-${entry?.sourceId ?? ''}-${entry?.example.hashCode ?? 0}',
        );

        return _WindowLayoutSyncLayer(
          expanded: shouldUseExpandedWindow,
          child: MouseRegion(
            opaque: true,
            onEnter: (_) => cardViewModel.setHovering(true),
            onExit: (_) => cardViewModel.setHovering(false),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onPanStart: (_) => shellViewModel.startDragging(),
              child: _CardFeedbackShake(
                isActive: isYesOrNoFeedbackActive,
                isCorrect: yesOrNoFeedbackCorrect,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(
                    context.chimeLayout.cardCornerRadius,
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 240),
                      curve: Curves.easeOutCubic,
                      width: double.infinity,
                      height: double.infinity,
                      padding: EdgeInsets.all(context.chimeLayout.cardPadding),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: visuals.backgroundGradient(
                            cardViewModel.isExpanded,
                          ),
                        ),
                        borderRadius: BorderRadius.circular(
                          context.chimeLayout.cardCornerRadius,
                        ),
                        border: Border.all(
                          color: _feedbackBorderColor(
                            visuals: visuals,
                            expanded: cardViewModel.isExpanded,
                            isActive: isYesOrNoFeedbackActive,
                            isCorrect: yesOrNoFeedbackCorrect,
                          ),
                          width: isYesOrNoFeedbackActive ? 1.5 : 1,
                        ),
                        boxShadow: Platform.isMacOS
                            ? const <BoxShadow>[]
                            : <BoxShadow>[
                                BoxShadow(
                                  blurRadius: isYesOrNoFeedbackActive ? 36 : 30,
                                  spreadRadius: isYesOrNoFeedbackActive ? 3 : 1,
                                  color: _feedbackShadowColor(
                                    visuals: visuals,
                                    isActive: isYesOrNoFeedbackActive,
                                    isCorrect: yesOrNoFeedbackCorrect,
                                  ),
                                ),
                              ],
                      ),
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: <Widget>[
                          Positioned.fill(
                            child: IgnorePointer(
                              child: _FeedbackTintOverlay(
                                isActive: isYesOrNoFeedbackActive,
                                isCorrect: yesOrNoFeedbackCorrect,
                              ),
                            ),
                          ),
                          Positioned.fill(
                            child: IgnorePointer(
                              child: _FeedbackSweepOverlay(
                                isActive: isYesOrNoFeedbackActive,
                                isCorrect: yesOrNoFeedbackCorrect,
                              ),
                            ),
                          ),
                          Positioned.fill(
                            child: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 220),
                              switchInCurve: Curves.easeOutCubic,
                              switchOutCurve: Curves.easeInCubic,
                              transitionBuilder:
                                  (Widget child, Animation<double> animation) {
                                final curved = CurvedAnimation(
                                  parent: animation,
                                  curve: Curves.easeOutCubic,
                                  reverseCurve: Curves.easeInCubic,
                                );
                                final key = child.key;
                                final isStudyCard = key is ValueKey<String> &&
                                    key.value.startsWith('study-');
                                if (!isStudyCard) {
                                  return FadeTransition(
                                    opacity: curved,
                                    child: child,
                                  );
                                }
                                return FadeTransition(
                                  opacity: curved,
                                  child: SlideTransition(
                                    position: Tween<Offset>(
                                      begin: const Offset(0, 0.08),
                                      end: Offset.zero,
                                    ).animate(curved),
                                    child: ScaleTransition(
                                      scale: Tween<double>(
                                        begin: 0.985,
                                        end: 1,
                                      ).animate(curved),
                                      child: child,
                                    ),
                                  ),
                                );
                              },
                              child: cardViewModel.isSettingsOpen
                                  ? _SettingsCard(
                                      key: const ValueKey('settings-card'),
                                      settings: shellViewModel.settings,
                                      visuals: visuals,
                                      typography: typography,
                                      onClose: cardViewModel.closeSettings,
                                      onApply: shellViewModel.applySettings,
                                    )
                                  : hasError
                                      ? _ErrorCard(
                                          key: const ValueKey('error-card'),
                                          errorMessage:
                                              cardViewModel.errorMessage!,
                                          visuals: visuals,
                                          typography: typography,
                                          onRetry: cardViewModel.refresh,
                                          onOpenSettings:
                                              cardViewModel.toggleSettings,
                                        )
                                      : cardViewModel.isLoading && entry == null
                                          ? _LoadingCard(
                                              key: const ValueKey(
                                                'loading-card',
                                              ),
                                              visuals: visuals,
                                              typography: typography,
                                              onOpenSettings:
                                                  cardViewModel.toggleSettings,
                                            )
                                          : _StudyCard(
                                              key: studyCardKey,
                                              entry: entry ??
                                                  ChimeEntry(
                                                    word: 'No Entry',
                                                    translation:
                                                        'The selected source did not return any card.',
                                                    sourceType: shellViewModel
                                                        .settings.activeSource,
                                                  ),
                                              errorMessage:
                                                  cardViewModel.errorMessage,
                                              visuals: visuals,
                                              typography: typography,
                                              settings: shellViewModel.settings,
                                              isExpanded:
                                                  cardViewModel.isExpanded,
                                              yesOrNoQuestion:
                                                  cardViewModel.yesOrNoQuestion,
                                              isPreparingYesOrNo: cardViewModel
                                                  .isPreparingYesOrNo,
                                              selectedYesOrNoAnswer:
                                                  cardViewModel
                                                      .lastYesOrNoAnswer,
                                              isLastYesOrNoAnswerCorrect:
                                                  cardViewModel
                                                      .lastYesOrNoAnswerCorrect,
                                              onRefresh: cardViewModel.refresh,
                                              onAnswerYesOrNo:
                                                  cardViewModel.answerYesOrNo,
                                              onPronounce: cardViewModel
                                                  .reportPronunciation,
                                              onOpenSettings:
                                                  cardViewModel.toggleSettings,
                                            ),
                            ),
                          ),
                          if (ChimeRuntimeConfig.current.showDebugOverlay)
                            Positioned(
                              right: 4,
                              bottom: 4,
                              child: _LayoutDebugOverlay(
                                expanded: shouldUseExpandedWindow,
                                settings: shellViewModel.settings,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _WindowLayoutSyncLayer extends StatefulWidget {
  const _WindowLayoutSyncLayer({
    required this.expanded,
    required this.child,
  });

  final bool expanded;
  final Widget child;

  @override
  State<_WindowLayoutSyncLayer> createState() => _WindowLayoutSyncLayerState();
}

class _WindowLayoutSyncLayerState extends State<_WindowLayoutSyncLayer>
    with WidgetsBindingObserver {
  Timer? _reconcileDebounce;
  bool _didScheduleFirstFrameReconcile = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    _reconcileDebounce?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant _WindowLayoutSyncLayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.expanded != widget.expanded) {
      unawaited(_lightSync());
      _scheduleHeavyReconcile();
    }
  }

  @override
  void didChangeMetrics() {
    _scheduleHeavyReconcile();
  }

  void _scheduleHeavyReconcile() {
    _reconcileDebounce?.cancel();
    _reconcileDebounce = Timer(const Duration(milliseconds: 72), () {
      if (!mounted) {
        return;
      }
      unawaited(_syncWithNativeReconcile());
    });
  }

  Future<void> _syncWithNativeReconcile() async {
    if (!mounted) {
      return;
    }
    final view = View.of(context);
    final mq = MediaQuery.of(context);
    final metrics = ViewLayoutMetrics.fromViewAndMediaQuery(
      view: view,
      mediaQuery: mq,
    );
    final shell = context.read<ShellViewModel>();
    Size? target;
    final logicalView = metrics.viewLogicalSize;
    if (logicalView != null) {
      try {
        final native = await shell.readNativeWindowLogicalSize();
        const eps = 4.0;
        if (native.width + eps < logicalView.width ||
            native.height + eps < logicalView.height) {
          target = logicalView;
        }
      } catch (_) {
        // Ignore: window_manager may be unavailable during teardown/tests.
      }
    }
    if (!mounted) {
      return;
    }
    await shell.syncWindowLayout(
      expanded: widget.expanded,
      metrics: metrics,
      targetLogicalSize: target,
    );
  }

  Future<void> _lightSync() async {
    if (!mounted) {
      return;
    }
    final view = View.of(context);
    final mq = MediaQuery.of(context);
    final metrics = ViewLayoutMetrics.fromViewAndMediaQuery(
      view: view,
      mediaQuery: mq,
    );
    await context.read<ShellViewModel>().syncWindowLayout(
          expanded: widget.expanded,
          metrics: metrics,
        );
  }

  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      if (!_didScheduleFirstFrameReconcile) {
        _didScheduleFirstFrameReconcile = true;
        _scheduleHeavyReconcile();
      }
      unawaited(_lightSync());
    });
    return widget.child;
  }
}

class _StudyCard extends StatelessWidget {
  const _StudyCard({
    super.key,
    required this.entry,
    required this.errorMessage,
    required this.visuals,
    required this.typography,
    required this.settings,
    required this.isExpanded,
    required this.yesOrNoQuestion,
    required this.isPreparingYesOrNo,
    required this.selectedYesOrNoAnswer,
    required this.isLastYesOrNoAnswerCorrect,
    required this.onRefresh,
    required this.onAnswerYesOrNo,
    required this.onPronounce,
    required this.onOpenSettings,
  });

  final ChimeEntry entry;
  final String? errorMessage;
  final _CardVisuals visuals;
  final _TypographyScale typography;
  final ChimeSettings settings;
  final bool isExpanded;
  final YesOrNoQuestion? yesOrNoQuestion;
  final bool isPreparingYesOrNo;
  final bool? selectedYesOrNoAnswer;
  final bool? isLastYesOrNoAnswerCorrect;
  final VoidCallback onRefresh;
  final Future<void> Function(bool answer) onAnswerYesOrNo;
  final VoidCallback onPronounce;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final showCollapsedTranslation = settings.showTranslationWhenCollapsed &&
        !settings.enableYesOrNo &&
        entry.translation.isNotEmpty;
    final showCollapsedExample =
        settings.showExampleWhenCollapsed && entry.example.isNotEmpty;
    const collapsedTextAlign = TextAlign.center;
    const cardAlignment = CrossAxisAlignment.center;
    const contentAlignment = Alignment.topCenter;

    return Column(
      key: key,
      crossAxisAlignment: cardAlignment,
      children: <Widget>[
        Text(
          entry.word,
          textAlign: collapsedTextAlign,
          style: typography.wordStyle.copyWith(color: visuals.primaryTextColor),
        ),
        if (entry.phonetic.isNotEmpty) ...<Widget>[
          const SizedBox(height: 8),
          Text(
            entry.phonetic,
            textAlign: collapsedTextAlign,
            style: typography.phoneticStyle.copyWith(
              color: visuals.secondaryTextColor,
            ),
          ),
        ],
        const SizedBox(height: 12),
        Flexible(
          child: ClipRect(
            child: SingleChildScrollView(
              physics: const ClampingScrollPhysics(),
              child: Align(
                alignment: contentAlignment,
                child: AnimatedSize(
                  duration: const Duration(milliseconds: 240),
                  curve: Curves.easeInOutCubic,
                  alignment: Alignment.topCenter,
                  child: isExpanded
                      ? _ExpandedEntry(
                          entry: entry,
                          errorMessage: errorMessage,
                          visuals: visuals,
                          typography: typography,
                          settings: settings,
                          yesOrNoQuestion: yesOrNoQuestion,
                          isPreparingYesOrNo: isPreparingYesOrNo,
                          selectedYesOrNoAnswer: selectedYesOrNoAnswer,
                          isLastYesOrNoAnswerCorrect:
                              isLastYesOrNoAnswerCorrect,
                          onAnswerYesOrNo: onAnswerYesOrNo,
                        )
                      : _CollapsedDetails(
                          translation:
                              showCollapsedTranslation ? entry.translation : '',
                          example: showCollapsedExample ? entry.example : '',
                          visuals: visuals,
                          typography: typography,
                        ),
                ),
              ),
            ),
          ),
        ),
        if (isExpanded) ...<Widget>[
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              _CircleActionButton(
                icon: Icons.volume_up_rounded,
                onPressed: onPronounce,
              ),
              const SizedBox(width: 6),
              _CircleActionButton(
                icon: Icons.refresh_rounded,
                onPressed: onRefresh,
              ),
              const SizedBox(width: 6),
              _CircleActionButton(
                icon: Icons.tune_rounded,
                onPressed: onOpenSettings,
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _ExpandedEntry extends StatelessWidget {
  const _ExpandedEntry({
    required this.entry,
    required this.errorMessage,
    required this.visuals,
    required this.typography,
    required this.settings,
    required this.yesOrNoQuestion,
    required this.isPreparingYesOrNo,
    required this.selectedYesOrNoAnswer,
    required this.isLastYesOrNoAnswerCorrect,
    required this.onAnswerYesOrNo,
  });

  final ChimeEntry entry;
  final String? errorMessage;
  final _CardVisuals visuals;
  final _TypographyScale typography;
  final ChimeSettings settings;
  final YesOrNoQuestion? yesOrNoQuestion;
  final bool isPreparingYesOrNo;
  final bool? selectedYesOrNoAnswer;
  final bool? isLastYesOrNoAnswerCorrect;
  final Future<void> Function(bool answer) onAnswerYesOrNo;

  @override
  Widget build(BuildContext context) {
    final layout = context.chimeLayout;
    final shouldShowTranslation =
        !settings.enableYesOrNo && entry.translation.isNotEmpty;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        Divider(height: 1, color: visuals.dividerColor),
        const SizedBox(height: 12),
        if (shouldShowTranslation) ...<Widget>[
          ConstrainedBox(
            constraints:
                BoxConstraints(maxWidth: layout.expandedContentMaxWidth),
            child: SizedBox(
              width: double.infinity,
              child: Text(
                entry.translation,
                textAlign: TextAlign.center,
                style: typography.translationStyle.copyWith(
                  color: visuals.primaryTextColor,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],
        Align(
          alignment: Alignment.center,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: layout.examplePanelMaxWidth),
            child: Container(
              width: double.infinity,
              padding: EdgeInsets.all(layout.examplePanelPadding),
              decoration: BoxDecoration(
                color: visuals.surfaceColor,
                borderRadius: BorderRadius.circular(layout.examplePanelRadius),
                border: Border.all(color: visuals.surfaceBorderColor),
              ),
              child: settings.enableYesOrNo
                  ? _YesOrNoPanel(
                      visuals: visuals,
                      typography: typography,
                      question: yesOrNoQuestion,
                      isPreparing: isPreparingYesOrNo,
                      selectedAnswer: selectedYesOrNoAnswer,
                      isAnswerCorrect: isLastYesOrNoAnswerCorrect,
                      onAnswer: onAnswerYesOrNo,
                    )
                  : entry.example.isEmpty
                      ? _AdaptiveText(
                          text: '(No example available)',
                          maxLines: 4,
                          minFontSize:
                              (typography.bodyStyle.fontSize ?? 14) * 0.84,
                          textAlign: TextAlign.start,
                          style: typography.bodyStyle.copyWith(
                            color: visuals.secondaryTextColor,
                          ),
                        )
                      : TypewriterText(
                          entry.example,
                          duration: const Duration(milliseconds: 700),
                          maxLines: 6,
                          minFontSize:
                              (typography.bodyStyle.fontSize ?? 14) * 0.82,
                          textAlign: TextAlign.start,
                          style: typography.bodyStyle.copyWith(
                            color: visuals.primaryTextColor,
                          ),
                        ),
            ),
          ),
        ),
        if (errorMessage != null) ...<Widget>[
          const SizedBox(height: 12),
          ConstrainedBox(
            constraints:
                BoxConstraints(maxWidth: layout.expandedContentMaxWidth),
            child: SizedBox(
              width: double.infinity,
              child: Text(
                errorMessage!,
                textAlign: TextAlign.center,
                style: typography.captionStyle.copyWith(
                  color: Colors.orange.shade200,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _YesOrNoPanel extends StatelessWidget {
  const _YesOrNoPanel({
    required this.visuals,
    required this.typography,
    required this.question,
    required this.isPreparing,
    required this.selectedAnswer,
    required this.isAnswerCorrect,
    required this.onAnswer,
  });

  final _CardVisuals visuals;
  final _TypographyScale typography;
  final YesOrNoQuestion? question;
  final bool isPreparing;
  final bool? selectedAnswer;
  final bool? isAnswerCorrect;
  final Future<void> Function(bool answer) onAnswer;

  @override
  Widget build(BuildContext context) {
    final hintColor = visuals.secondaryTextColor;
    final questionText = question?.sentence.trim() ?? '';

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          'Yes Or No',
          style: typography.captionStyle.copyWith(
            color: hintColor,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.8,
          ),
        ),
        const SizedBox(height: 8),
        if (questionText.isNotEmpty)
          Text(
            questionText,
            style:
                typography.bodyStyle.copyWith(color: visuals.primaryTextColor),
          )
        else
          Text(
            isPreparing
                ? 'Generating a usage judgment...'
                : 'No cached question for this word yet.',
            style: typography.bodyStyle.copyWith(color: hintColor),
          ),
        if (isPreparing) ...<Widget>[
          const SizedBox(height: 10),
          const LinearProgressIndicator(minHeight: 2),
        ],
        if (questionText.isNotEmpty) ...<Widget>[
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Expanded(
                child: _YesOrNoAnswerButton(
                  label: 'Yes',
                  selected: selectedAnswer == true,
                  isCorrect: selectedAnswer == true ? isAnswerCorrect : null,
                  onPressed:
                      selectedAnswer == null ? () => onAnswer(true) : null,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _YesOrNoAnswerButton(
                  label: 'No',
                  selected: selectedAnswer == false,
                  isCorrect: selectedAnswer == false ? isAnswerCorrect : null,
                  onPressed:
                      selectedAnswer == null ? () => onAnswer(false) : null,
                ),
              ),
            ],
          ),
        ],
        if ((question?.explanation ?? '').trim().isNotEmpty &&
            selectedAnswer != null) ...<Widget>[
          const SizedBox(height: 10),
          Text(
            question!.explanation,
            style: typography.captionStyle.copyWith(color: hintColor),
          ),
        ],
      ],
    );
  }
}

class _YesOrNoAnswerButton extends StatelessWidget {
  const _YesOrNoAnswerButton({
    required this.label,
    required this.selected,
    required this.isCorrect,
    required this.onPressed,
  });

  final String label;
  final bool selected;
  final bool? isCorrect;
  final Future<void> Function()? onPressed;

  @override
  Widget build(BuildContext context) {
    final Color fillColor;
    if (!selected) {
      fillColor = Colors.white.withValues(alpha: 0.08);
    } else if (isCorrect == true) {
      fillColor = const Color(0xCC1F9D61);
    } else {
      fillColor = const Color(0xCCB54545);
    }

    return AnimatedScale(
      scale: selected ? 0.94 : 1,
      duration: const Duration(milliseconds: 140),
      curve: Curves.easeOutCubic,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          color: fillColor,
          borderRadius: BorderRadius.circular(14),
        ),
        child: TextButton(
          onPressed: onPressed == null ? null : () => unawaited(onPressed!()),
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          child: Text(label),
        ),
      ),
    );
  }
}

class _CollapsedDetails extends StatelessWidget {
  const _CollapsedDetails({
    required this.translation,
    required this.example,
    required this.visuals,
    required this.typography,
  });

  final String translation;
  final String example;
  final _CardVisuals visuals;
  final _TypographyScale typography;

  @override
  Widget build(BuildContext context) {
    final layout = context.chimeLayout;
    final hasTranslation = translation.trim().isNotEmpty;
    final hasExample = example.trim().isNotEmpty;

    if (!hasTranslation && !hasExample) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        if (hasTranslation)
          Text(
            translation,
            maxLines: hasExample ? 2 : 3,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: typography.translationStyle.copyWith(
              color: visuals.secondaryTextColor,
            ),
          ),
        if (hasTranslation && hasExample) const SizedBox(height: 10),
        if (hasExample)
          ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: layout.collapsedExamplePanelMaxWidth,
            ),
            child: Container(
              width: double.infinity,
              padding: EdgeInsets.all(layout.collapsedExamplePanelPadding),
              decoration: BoxDecoration(
                color: visuals.surfaceColor,
                borderRadius: BorderRadius.circular(
                  layout.collapsedExamplePanelRadius,
                ),
                border: Border.all(color: visuals.surfaceBorderColor),
              ),
              child: _AdaptiveText(
                text: example,
                maxLines: hasTranslation ? 3 : 4,
                minFontSize: (typography.bodyStyle.fontSize ?? 14) * 0.84,
                textAlign: TextAlign.start,
                style: typography.bodyStyle.copyWith(
                  color: visuals.primaryTextColor,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _AdaptiveText extends StatelessWidget {
  const _AdaptiveText({
    required this.text,
    required this.maxLines,
    required this.minFontSize,
    required this.textAlign,
    required this.style,
  });

  final String text;
  final int maxLines;
  final double minFontSize;
  final TextAlign textAlign;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final fittedStyle = _resolveFittedStyle(
          context: context,
          maxWidth: constraints.maxWidth,
        );
        return Text(
          text,
          maxLines: maxLines,
          overflow: TextOverflow.ellipsis,
          textAlign: textAlign,
          style: fittedStyle,
        );
      },
    );
  }

  TextStyle _resolveFittedStyle({
    required BuildContext context,
    required double maxWidth,
  }) {
    final baseFontSize = style.fontSize;
    if (baseFontSize == null || !maxWidth.isFinite) {
      return style;
    }

    final textDirection = Directionality.of(context);
    final textScaler = MediaQuery.textScalerOf(context);
    var currentFontSize = baseFontSize;
    while (currentFontSize > minFontSize) {
      final painter = TextPainter(
        text: TextSpan(
          text: text,
          style: style.copyWith(fontSize: currentFontSize),
        ),
        textAlign: textAlign,
        textDirection: textDirection,
        textScaler: textScaler,
        ellipsis: '…',
      )..layout(maxWidth: maxWidth);
      if (!painter.didExceedMaxLines) {
        return style.copyWith(fontSize: currentFontSize);
      }
      currentFontSize -= 0.5;
    }
    return style.copyWith(fontSize: minFontSize);
  }
}

class _SettingsCard extends StatefulWidget {
  const _SettingsCard({
    super.key,
    required this.settings,
    required this.visuals,
    required this.typography,
    required this.onClose,
    required this.onApply,
  });

  final ChimeSettings settings;
  final _CardVisuals visuals;
  final _TypographyScale typography;
  final VoidCallback onClose;
  final Future<void> Function(ChimeSettings settings) onApply;

  @override
  State<_SettingsCard> createState() => _SettingsCardState();
}

class _SettingsCardState extends State<_SettingsCard> {
  late ChimeThemeStyle _themeStyle;
  late int _rotationInterval;
  late WordPlaybackMode _wordPlaybackMode;
  late bool _autoPlayPronunciationOnWordChange;
  late bool _enableYesOrNo;
  late bool _showCollapsedTranslation;
  late bool _showCollapsedExample;
  late ChimeLanguage _nativeLanguage;
  late ChimeLanguage _learningLanguage;
  late ChimeSourceType _activeSource;
  late LocalDictionaryMode _localMode;

  late final TextEditingController _localFileController;
  late final TextEditingController _managedDictionaryFolderController;
  Timer? _applyDebounce;

  @override
  void initState() {
    super.initState();
    _localFileController = TextEditingController();
    _managedDictionaryFolderController = TextEditingController();
    _syncFromSettings(widget.settings);
  }

  @override
  void didUpdateWidget(covariant _SettingsCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.settings != widget.settings) {
      _syncFromSettings(widget.settings);
    }
  }

  @override
  void dispose() {
    _applyDebounce?.cancel();
    _localFileController.dispose();
    _managedDictionaryFolderController.dispose();
    super.dispose();
  }

  Future<void> _pickLocalFile() async {
    final filePath =
        await context.read<ShellViewModel>().importLocalDictionaryFile();
    if (filePath == null) {
      return;
    }
    setState(() {
      _localMode = LocalDictionaryMode.customFile;
      _localFileController.text = filePath;
    });
    _scheduleApply();
  }

  Future<void> _applySettings() async {
    await widget.onApply(_buildDraftSettings());
  }

  ChimeSettings _buildDraftSettings() {
    return widget.settings.copyWith(
      activeSource: _activeSource,
      ghostMode: widget.settings.ghostMode,
      themeStyle: _themeStyle,
      fontStyle: widget.settings.fontStyle,
      rotationIntervalSeconds: _rotationInterval,
      wordPlaybackMode: _wordPlaybackMode,
      autoPlayPronunciationOnWordChange: _autoPlayPronunciationOnWordChange,
      enableYesOrNo: _enableYesOrNo,
      showTranslationWhenCollapsed: _showCollapsedTranslation,
      showExampleWhenCollapsed: _showCollapsedExample,
      nativeLanguage: _nativeLanguage,
      learningLanguage: _learningLanguage,
      localDictionaryMode: _localMode,
      localDictionaryFilePath: _localFileController.text.trim(),
      managedDictionaryFolder: _managedDictionaryFolderController.text.trim(),
    );
  }

  void _scheduleApply({Duration delay = const Duration(milliseconds: 220)}) {
    _applyDebounce?.cancel();
    _applyDebounce = Timer(delay, () {
      if (mounted) {
        _applySettings();
      }
    });
  }

  void _syncFromSettings(ChimeSettings settings) {
    _themeStyle = settings.themeStyle;
    _rotationInterval = settings.rotationIntervalSeconds;
    _wordPlaybackMode = settings.wordPlaybackMode;
    _autoPlayPronunciationOnWordChange =
        settings.autoPlayPronunciationOnWordChange;
    _enableYesOrNo = settings.enableYesOrNo;
    _showCollapsedTranslation = settings.showTranslationWhenCollapsed;
    _showCollapsedExample = settings.showExampleWhenCollapsed;
    _nativeLanguage = settings.nativeLanguage;
    _learningLanguage = settings.learningLanguage;
    _activeSource = settings.activeSource;
    _localMode = settings.localDictionaryMode;
    _localFileController.text = settings.localDictionaryFilePath;
    _managedDictionaryFolderController.text = settings.managedDictionaryFolder;
  }

  @override
  Widget build(BuildContext context) {
    final shellViewModel = context.watch<ShellViewModel>();
    final fieldStyle = widget.typography.bodyStyle.copyWith(
      color: widget.visuals.primaryTextColor,
    );

    return Column(
      key: widget.key,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Text(
              'Card settings',
              style: widget.typography.titleStyle.copyWith(
                color: widget.visuals.primaryTextColor,
              ),
            ),
            const Spacer(),
            _CircleActionButton(
              icon: Icons.arrow_back_rounded,
              onPressed: widget.onClose,
            ),
          ],
        ),
        const SizedBox(height: 12),
        Expanded(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                _SettingsSection(
                  title: 'Appearance',
                  child: Column(
                    children: <Widget>[
                      _DropdownField<ChimeThemeStyle>(
                        label: 'Theme',
                        value: _themeStyle,
                        values: ChimeThemeStyle.values,
                        getLabel: (value) => value.displayName,
                        onChanged: (value) => setState(() {
                          _themeStyle = value;
                          _scheduleApply();
                        }),
                      ),
                      const SizedBox(height: 10),
                      _ReadOnlySettingField(
                        label: 'Font style',
                        value: widget.settings.fontStyle.displayName,
                      ),
                    ],
                  ),
                ),
                _SettingsSection(
                  title: 'Behavior',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Rotation interval: ${_rotationInterval}s',
                        style: fieldStyle,
                      ),
                      Slider(
                        value: _rotationInterval.toDouble(),
                        min: 3,
                        max: 60,
                        divisions: 19,
                        onChanged: (value) => setState(() {
                          _rotationInterval = value.round();
                          _scheduleApply();
                        }),
                      ),
                      const SizedBox(height: 8),
                      _DropdownField<WordPlaybackMode>(
                        label: 'Word switching mode',
                        value: _wordPlaybackMode,
                        values: WordPlaybackMode.values,
                        getLabel: (value) => value.displayName,
                        onChanged: (value) => setState(() {
                          _wordPlaybackMode = value;
                          _scheduleApply();
                        }),
                      ),
                      SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          'Auto-play pronunciation on word change',
                          style: fieldStyle,
                        ),
                        value: _autoPlayPronunciationOnWordChange,
                        onChanged: (value) => setState(
                          () {
                            _autoPlayPronunciationOnWordChange = value;
                            _scheduleApply();
                          },
                        ),
                      ),
                      SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          'Enable Yes Or No',
                          style: fieldStyle,
                        ),
                        subtitle: Text(
                          'Use local cache first; new questions are generated as JSON and linked to the current word.',
                          style:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: widget.visuals.secondaryTextColor,
                                  ),
                        ),
                        value: _enableYesOrNo,
                        onChanged: (value) => setState(
                          () {
                            _enableYesOrNo = value;
                            _scheduleApply();
                          },
                        ),
                      ),
                      SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          'Show translation when collapsed',
                          style: fieldStyle,
                        ),
                        value: _showCollapsedTranslation,
                        onChanged: (value) => setState(
                          () {
                            _showCollapsedTranslation = value;
                            _scheduleApply();
                          },
                        ),
                      ),
                      SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          'Show example when collapsed',
                          style: fieldStyle,
                        ),
                        value: _showCollapsedExample,
                        onChanged: (value) => setState(
                          () {
                            _showCollapsedExample = value;
                            _scheduleApply();
                          },
                        ),
                      ),
                    ],
                  ),
                ),
                _SettingsSection(
                  title: 'Language mode',
                  child: Column(
                    children: <Widget>[
                      _DropdownField<ChimeLanguage>(
                        label: 'Native language',
                        value: _nativeLanguage,
                        values: ChimeLanguage.values,
                        getLabel: (value) => value.displayName,
                        onChanged: (value) => setState(() {
                          _nativeLanguage = value;
                          _scheduleApply();
                        }),
                      ),
                      const SizedBox(height: 10),
                      _DropdownField<ChimeLanguage>(
                        label: 'Learning language',
                        value: _learningLanguage,
                        values: ChimeLanguage.values,
                        getLabel: (value) => value.displayName,
                        onChanged: (value) => setState(() {
                          _learningLanguage = value;
                          _scheduleApply();
                        }),
                      ),
                    ],
                  ),
                ),
                _SettingsSection(
                  title: 'Dictionary',
                  child: _LocalDictionarySettings(
                    mode: _localMode,
                    controller: _localFileController,
                    managedFolderController:
                        _managedDictionaryFolderController,
                    nativeLanguage: _nativeLanguage,
                    learningLanguage: _learningLanguage,
                    shellErrorMessage: shellViewModel.errorMessage,
                    onModeChanged: (value) => setState(() {
                      _localMode = value;
                      _scheduleApply();
                    }),
                    onPickFile: _pickLocalFile,
                    onManagedFolderChanged: (_) => _scheduleApply(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _LayoutDebugOverlay extends StatelessWidget {
  const _LayoutDebugOverlay({
    required this.expanded,
    required this.settings,
  });

  final bool expanded;
  final ChimeSettings settings;

  @override
  Widget build(BuildContext context) {
    final view = View.of(context);
    final mq = MediaQuery.of(context);
    final metrics = ViewLayoutMetrics.fromViewAndMediaQuery(
      view: view,
      mediaQuery: mq,
    );
    final policySize = const DefaultWindowLayoutPolicy().resolve(
      expanded: expanded,
      settings: settings,
      metrics: metrics,
    );
    final viewLogicalSize = metrics.viewLogicalSize;
    final viewLabel = viewLogicalSize == null
        ? 'none'
        : 'x'
            '';
    return IgnorePointer(
      child: Material(
        color: Colors.black54,
        borderRadius: BorderRadius.circular(6),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: DefaultTextStyle(
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 10,
              height: 1.25,
              fontFamily: 'monospace',
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text('dpr ${metrics.devicePixelRatio.toStringAsFixed(3)}'),
                Text('text ${metrics.textScale.toStringAsFixed(3)}'),
                Text('view $viewLabel'),
                Text(
                  'policy ${policySize.width.toStringAsFixed(0)}×'
                  '${policySize.height.toStringAsFixed(0)}',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LoadingCard extends StatelessWidget {
  const _LoadingCard({
    super.key,
    required this.visuals,
    required this.typography,
    required this.onOpenSettings,
  });

  final _CardVisuals visuals;
  final _TypographyScale typography;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    return _StatusCard(
      key: key,
      title: 'Loading Chime',
      visuals: visuals,
      typography: typography,
      trailing: _CircleActionButton(
        icon: Icons.tune_rounded,
        onPressed: onOpenSettings,
      ),
      child: const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Center(
          child: CircularProgressIndicator(color: Colors.tealAccent),
        ),
      ),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({
    super.key,
    required this.errorMessage,
    required this.visuals,
    required this.typography,
    required this.onRetry,
    required this.onOpenSettings,
  });

  final String errorMessage;
  final _CardVisuals visuals;
  final _TypographyScale typography;
  final VoidCallback onRetry;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    return _StatusCard(
      key: key,
      title: 'Unable to load card',
      visuals: visuals,
      typography: typography,
      trailing: _CircleActionButton(
        icon: Icons.tune_rounded,
        onPressed: onOpenSettings,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            errorMessage,
            style: typography.bodyStyle.copyWith(
              color: visuals.secondaryTextColor,
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.tonalIcon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Try again'),
          ),
        ],
      ),
    );
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({
    super.key,
    required this.title,
    required this.visuals,
    required this.typography,
    required this.child,
    required this.trailing,
  });

  final String title;
  final _CardVisuals visuals;
  final _TypographyScale typography;
  final Widget child;
  final Widget trailing;

  @override
  Widget build(BuildContext context) {
    return Column(
      key: key,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Text(
              title,
              style: typography.titleStyle.copyWith(
                color: visuals.primaryTextColor,
              ),
            ),
            const Spacer(),
            trailing,
          ],
        ),
        const SizedBox(height: 14),
        Expanded(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: child,
          ),
        ),
      ],
    );
  }
}

class _LocalDictionarySettings extends StatefulWidget {
  const _LocalDictionarySettings({
    required this.mode,
    required this.controller,
    required this.managedFolderController,
    required this.nativeLanguage,
    required this.learningLanguage,
    required this.shellErrorMessage,
    required this.onModeChanged,
    required this.onPickFile,
    required this.onManagedFolderChanged,
  });

  final LocalDictionaryMode mode;
  final TextEditingController controller;
  final TextEditingController managedFolderController;
  final ChimeLanguage nativeLanguage;
  final ChimeLanguage learningLanguage;
  final String? shellErrorMessage;
  final ValueChanged<LocalDictionaryMode> onModeChanged;
  final Future<void> Function() onPickFile;
  final ValueChanged<String> onManagedFolderChanged;

  @override
  State<_LocalDictionarySettings> createState() =>
      _LocalDictionarySettingsState();
}

class _LocalDictionarySettingsState extends State<_LocalDictionarySettings> {
  Future<List<String>>? _managedFoldersFuture;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _managedFoldersFuture ??= _loadManagedFolders();
  }

  @override
  void didUpdateWidget(covariant _LocalDictionarySettings oldWidget) {
    super.didUpdateWidget(oldWidget);
    final languagesChanged =
        oldWidget.nativeLanguage != widget.nativeLanguage ||
            oldWidget.learningLanguage != widget.learningLanguage;
    final switchedToManaged = oldWidget.mode != widget.mode &&
        widget.mode == LocalDictionaryMode.bundledAsset;
    if (languagesChanged || switchedToManaged) {
      _managedFoldersFuture = _loadManagedFolders();
    }
  }

  Future<List<String>> _loadManagedFolders() {
    return context.read<ShellViewModel>().listManagedDictionaryFolderNames(
          nativeLanguage: widget.nativeLanguage,
          learningLanguage: widget.learningLanguage,
        );
  }

  static String _languagePairFolderLabel(
    ChimeLanguage native,
    ChimeLanguage learning,
  ) {
    String code(ChimeLanguage x) {
      switch (x) {
        case ChimeLanguage.english:
          return 'EN';
        case ChimeLanguage.chinese:
          return 'CN';
        case ChimeLanguage.japanese:
          return 'JA';
        case ChimeLanguage.french:
          return 'FR';
        case ChimeLanguage.german:
          return 'DE';
        case ChimeLanguage.spanish:
          return 'ES';
      }
    }

    return '${code(learning)}-${code(native)}';
  }

  static String _managedDropdownValue(
    String currentRaw,
    List<String> folders,
  ) {
    final trimmed = currentRaw.trim();
    if (trimmed.isEmpty) {
      return folders.first;
    }
    for (final f in folders) {
      if (f.toLowerCase() == trimmed.toLowerCase()) {
        return f;
      }
    }
    return folders.first;
  }

  @override
  Widget build(BuildContext context) {
    final hintStyle = Theme.of(context).textTheme.bodySmall?.copyWith(
          color: Colors.white.withValues(alpha: 0.65),
        );
    return Column(
      children: <Widget>[
        _DropdownField<LocalDictionaryMode>(
          label: 'Local library mode',
          value: widget.mode,
          values: LocalDictionaryMode.values,
          getLabel: (value) => value.displayName,
          onChanged: widget.onModeChanged,
        ),
        if (widget.mode == LocalDictionaryMode.bundledAsset) ...<Widget>[
          const SizedBox(height: 10),
          FutureBuilder<List<String>>(
            future: _managedFoldersFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const LinearProgressIndicator(minHeight: 2);
              }
              final folders = snapshot.data ?? const <String>[];
              if (folders.isEmpty) {
                return Text(
                  'No bundled dictionaries for '
                  '${_languagePairFolderLabel(widget.nativeLanguage, widget.learningLanguage)}. '
                  'Use Imported to select a folder on disk.',
                  style: hintStyle,
                );
              }
              final dropdownValue = _managedDropdownValue(
                widget.managedFolderController.text,
                folders,
              );
              if (widget.managedFolderController.text != dropdownValue) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (!mounted) {
                    return;
                  }
                  widget.managedFolderController.text = dropdownValue;
                  widget.onManagedFolderChanged(dropdownValue);
                });
              }
              return DropdownButtonFormField<String>(
                key: ValueKey<String>('${folders.join('|')}#$dropdownValue'),
                initialValue: dropdownValue,
                decoration: const InputDecoration(
                  labelText: 'Managed dictionary',
                  border: OutlineInputBorder(),
                ),
                items: folders
                    .map(
                      (f) => DropdownMenuItem<String>(
                        value: f,
                        child: Text(f),
                      ),
                    )
                    .toList(growable: false),
                onChanged: (next) {
                  if (next == null) {
                    return;
                  }
                  widget.managedFolderController.text = next;
                  widget.onManagedFolderChanged(next);
                },
              );
            },
          ),
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Only folders with both dictionary.json and resource are listed.',
              style: hintStyle,
            ),
          ),
        ],
        if (widget.mode == LocalDictionaryMode.customFile) ...<Widget>[
          const SizedBox(height: 10),
          _ReadOnlySettingField(
            label: 'Imported dictionary path',
            value: widget.controller.text.trim().isEmpty
                ? 'No imported dictionary selected.'
                : widget.controller.text.trim(),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              onPressed: widget.onPickFile,
              icon: const Icon(Icons.folder_open_rounded),
              label: const Text('Import dictionary folder...'),
            ),
          ),
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Choose a folder that contains dictionary.json and resource.',
              style: hintStyle,
            ),
          ),
        ],
        if (widget.shellErrorMessage != null) ...<Widget>[
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              widget.shellErrorMessage!,
              style: TextStyle(
                color: Colors.orange.shade200,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _DropdownField<T> extends StatelessWidget {
  const _DropdownField({
    required this.label,
    required this.value,
    required this.values,
    required this.getLabel,
    required this.onChanged,
  });

  final String label;
  final T value;
  final List<T> values;
  final String Function(T value) getLabel;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<T>(
      initialValue: value,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
      items: values
          .map(
            (item) => DropdownMenuItem<T>(
              value: item,
              child: Text(getLabel(item)),
            ),
          )
          .toList(growable: false),
      onChanged: (nextValue) {
        if (nextValue != null) {
          onChanged(nextValue);
        }
      },
    );
  }
}

class _ReadOnlySettingField extends StatelessWidget {
  const _ReadOnlySettingField({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return InputDecorator(
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
      child: Text(value),
    );
  }
}

class _SettingsSection extends StatelessWidget {
  const _SettingsSection({
    required this.title,
    required this.child,
  });

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            title,
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }
}

class _CircleActionButton extends StatelessWidget {
  const _CircleActionButton({
    required this.icon,
    required this.onPressed,
  });

  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final minSide = context.chimeLayout.minTouchTarget;
    return ConstrainedBox(
      constraints: BoxConstraints(
        minWidth: minSide,
        minHeight: minSide,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(999),
        ),
        child: IconButton(
          onPressed: onPressed,
          splashRadius: 18,
          icon: Icon(icon, size: 18),
          color: Colors.white.withValues(alpha: 0.9),
        ),
      ),
    );
  }
}

class _CardVisuals {
  const _CardVisuals({
    required this.primaryTextColor,
    required this.secondaryTextColor,
    required this.surfaceColor,
    required this.surfaceBorderColor,
    required this.shadowColor,
    required this.collapsedTop,
    required this.collapsedBottom,
    required this.expandedTop,
    required this.expandedBottom,
    required this.borderCollapsed,
    required this.borderExpanded,
  });

  factory _CardVisuals.fromSettings(ChimeSettings settings) {
    switch (settings.themeStyle) {
      case ChimeThemeStyle.aurora:
        return _CardVisuals(
          primaryTextColor: Colors.white,
          secondaryTextColor: Colors.white.withValues(alpha: 0.74),
          surfaceColor: const Color(0x1AFFFFFF),
          surfaceBorderColor: const Color(0x22FFFFFF),
          shadowColor: const Color(0x2A00131A),
          collapsedTop: const Color(0x2428D1B2),
          collapsedBottom: const Color(0x2A09111A),
          expandedTop: const Color(0x3A35E6C2),
          expandedBottom: const Color(0x44111C28),
          borderCollapsed: const Color(0x2BFFFFFF),
          borderExpanded: const Color(0x42FFFFFF),
        );
      case ChimeThemeStyle.graphite:
        return _CardVisuals(
          primaryTextColor: Colors.white,
          secondaryTextColor: Colors.white.withValues(alpha: 0.72),
          surfaceColor: const Color(0x161B1D22),
          surfaceBorderColor: const Color(0x26424A56),
          shadowColor: const Color(0x32000000),
          collapsedTop: const Color(0x221F252B),
          collapsedBottom: const Color(0x30121518),
          expandedTop: const Color(0x3A343E48),
          expandedBottom: const Color(0x4021252C),
          borderCollapsed: const Color(0x2CFFFFFF),
          borderExpanded: const Color(0x40FFFFFF),
        );
      case ChimeThemeStyle.paper:
        return const _CardVisuals(
          primaryTextColor: Color(0xFF1B1B1B),
          secondaryTextColor: Color(0xC4252525),
          surfaceColor: Color(0xCCFFFFFF),
          surfaceBorderColor: Color(0x20FFFFFF),
          shadowColor: Color(0x18000000),
          collapsedTop: Color(0xE5FFF8EE),
          collapsedBottom: Color(0xD6FFF5E8),
          expandedTop: Color(0xF6FFFDF8),
          expandedBottom: Color(0xEBF5F1E4),
          borderCollapsed: Color(0x14FFFFFF),
          borderExpanded: Color(0x22FFFFFF),
        );
    }
  }

  final Color primaryTextColor;
  final Color secondaryTextColor;
  final Color surfaceColor;
  final Color surfaceBorderColor;
  final Color shadowColor;
  final Color collapsedTop;
  final Color collapsedBottom;
  final Color expandedTop;
  final Color expandedBottom;
  final Color borderCollapsed;
  final Color borderExpanded;

  List<Color> backgroundGradient(bool expanded) {
    return expanded
        ? <Color>[expandedTop, expandedBottom]
        : <Color>[collapsedTop, collapsedBottom];
  }

  Color borderColor(bool expanded) {
    return expanded ? borderExpanded : borderCollapsed;
  }

  Color get dividerColor => primaryTextColor.withValues(alpha: 0.12);
}

class _TypographyScale {
  const _TypographyScale({
    required this.wordStyle,
    required this.phoneticStyle,
    required this.translationStyle,
    required this.bodyStyle,
    required this.captionStyle,
    required this.titleStyle,
  });

  factory _TypographyScale.fromStyle(ChimeFontStyle style) {
    switch (style) {
      case ChimeFontStyle.balanced:
        return _TypographyScale(
          wordStyle: const TextStyle(
              fontSize: 30, fontWeight: FontWeight.w700, letterSpacing: 1),
          phoneticStyle: phoneticTextStyle(
            const TextStyle(fontSize: 15, fontStyle: FontStyle.italic),
          ),
          translationStyle: const TextStyle(fontSize: 15, height: 1.42),
          bodyStyle: const TextStyle(fontSize: 14, height: 1.45),
          captionStyle: const TextStyle(fontSize: 12),
          titleStyle:
              const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
        );
      case ChimeFontStyle.reading:
        return _TypographyScale(
          wordStyle: const TextStyle(
              fontSize: 32, fontWeight: FontWeight.w700, letterSpacing: 0.6),
          phoneticStyle: phoneticTextStyle(
            const TextStyle(fontSize: 16, fontStyle: FontStyle.italic),
          ),
          translationStyle: const TextStyle(fontSize: 16, height: 1.5),
          bodyStyle: const TextStyle(fontSize: 15, height: 1.55),
          captionStyle: const TextStyle(fontSize: 12),
          titleStyle:
              const TextStyle(fontSize: 23, fontWeight: FontWeight.w700),
        );
      case ChimeFontStyle.compact:
        return _TypographyScale(
          wordStyle: const TextStyle(
              fontSize: 27, fontWeight: FontWeight.w700, letterSpacing: 1.2),
          phoneticStyle: phoneticTextStyle(
            const TextStyle(fontSize: 14, fontStyle: FontStyle.italic),
          ),
          translationStyle: const TextStyle(fontSize: 14, height: 1.35),
          bodyStyle: const TextStyle(fontSize: 13, height: 1.4),
          captionStyle: const TextStyle(fontSize: 11),
          titleStyle:
              const TextStyle(fontSize: 21, fontWeight: FontWeight.w700),
        );
    }
  }

  final TextStyle wordStyle;
  final TextStyle phoneticStyle;
  final TextStyle translationStyle;
  final TextStyle bodyStyle;
  final TextStyle captionStyle;
  final TextStyle titleStyle;
}

class _FeedbackSweepOverlay extends StatelessWidget {
  const _FeedbackSweepOverlay({
    required this.isActive,
    required this.isCorrect,
  });

  final bool isActive;
  final bool? isCorrect;

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      opacity: isActive ? 1 : 0,
      child: TweenAnimationBuilder<double>(
        key: ValueKey<String>('sweep-$isActive-$isCorrect'),
        tween: Tween<double>(
          begin: isActive ? -1.15 : 0.15,
          end: isActive ? 1.15 : 1.35,
        ),
        duration: Duration(milliseconds: isCorrect == false ? 340 : 420),
        curve: isCorrect == false ? Curves.easeOutCubic : Curves.easeOutQuart,
        builder: (context, progress, child) {
          return LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              final height = constraints.maxHeight;
              final bandWidth = width * 0.42;
              final diagonal = sqrt(width * width + height * height);
              final startX =
                  isCorrect == false ? width + bandWidth : -bandWidth;
              final endX = isCorrect == false ? -bandWidth : width + bandWidth;
              final startY = height + bandWidth;
              final endY = -bandWidth;
              final offset = Offset(
                lerpDouble(startX, endX, progress) ?? endX,
                lerpDouble(startY, endY, progress) ?? endY,
              );
              final sweepAngle = isCorrect == false ? -pi / 4 : pi / 4;
              return Stack(
                children: <Widget>[
                  Transform.translate(
                    offset: offset,
                    child: Transform.rotate(
                      angle: sweepAngle,
                      child: Container(
                        width: bandWidth,
                        height: diagonal + bandWidth * 2,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                            colors: _feedbackSweepColors(isCorrect: isCorrect),
                            stops: const <double>[0, 0.35, 0.5, 0.65, 1],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

class _FeedbackTintOverlay extends StatelessWidget {
  const _FeedbackTintOverlay({
    required this.isActive,
    required this.isCorrect,
  });

  final bool isActive;
  final bool? isCorrect;

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 140),
      curve: Curves.easeOutCubic,
      opacity: isActive ? 1 : 0,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: _feedbackTintColors(isCorrect: isCorrect),
          ),
        ),
      ),
    );
  }
}

class _CardFeedbackShake extends StatelessWidget {
  const _CardFeedbackShake({
    required this.isActive,
    required this.isCorrect,
    required this.child,
  });

  final bool isActive;
  final bool? isCorrect;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final shouldShake = isActive && isCorrect == false;
    return TweenAnimationBuilder<double>(
      key: ValueKey<String>('shake-$isActive-$isCorrect'),
      tween: Tween<double>(
        begin: 0,
        end: shouldShake ? 1 : 0,
      ),
      duration: Duration(milliseconds: shouldShake ? 220 : 120),
      curve: Curves.easeOutCubic,
      builder: (context, progress, widgetChild) {
        final damped = sin(progress * pi * 5) * (1 - progress);
        final dx = shouldShake ? damped * 8 : 0.0;
        return Transform.translate(
          offset: Offset(dx, 0),
          child: widgetChild,
        );
      },
      child: child,
    );
  }
}

Color _feedbackBorderColor({
  required _CardVisuals visuals,
  required bool expanded,
  required bool isActive,
  required bool? isCorrect,
}) {
  if (!isActive) {
    return visuals.borderColor(expanded);
  }
  if (isCorrect == true) {
    return const Color(0xE85EF0A8);
  }
  return const Color(0xF0FF8E8E);
}

Color _feedbackShadowColor({
  required _CardVisuals visuals,
  required bool isActive,
  required bool? isCorrect,
}) {
  if (!isActive) {
    return visuals.shadowColor;
  }
  if (isCorrect == true) {
    return const Color(0x8A32D18A);
  }
  return const Color(0x96B54545);
}

List<Color> _feedbackSweepColors({required bool? isCorrect}) {
  if (isCorrect == true) {
    return const <Color>[
      Color(0x0033D98A),
      Color(0x1033D98A),
      Color(0xA0EFFFF8),
      Color(0x1C33D98A),
      Color(0x0033D98A),
    ];
  }
  return const <Color>[
    Color(0x00D85A5A),
    Color(0x14D85A5A),
    Color(0x88FFE9E9),
    Color(0x20D85A5A),
    Color(0x00D85A5A),
  ];
}

List<Color> _feedbackTintColors({required bool? isCorrect}) {
  if (isCorrect == true) {
    return const <Color>[
      Color(0x2033D98A),
      Color(0x0A33D98A),
    ];
  }
  return const <Color>[
    Color(0x26D85A5A),
    Color(0x10D85A5A),
  ];
}
