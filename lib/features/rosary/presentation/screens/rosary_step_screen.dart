import 'package:salakatoliki/core/localization/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/localization/localization_providers.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/services/share_image_service.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/app_error_state.dart';
import '../../../../shared/widgets/app_loading.dart';
import '../../../../shared/widgets/litany_text_view.dart';
import '../../../../shared/widgets/prayer_text_view.dart';
import '../../../../shared/widgets/share_actions.dart';
import '../../domain/rosary_state.dart';
import '../providers/rosary_providers.dart';

class RosaryStepScreen extends ConsumerWidget {
  const RosaryStepScreen({required this.mysteryId, super.key});

  final String mysteryId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final languageCode = ref.watch(activeLanguageProvider);
    final strings = AppStrings(languageCode);
    final sessionState = ref.watch(rosarySessionProvider(mysteryId));

    return Scaffold(
      body: SafeArea(
        child: sessionState.when(
          loading: () => AppLoading(label: strings.rosaryStepLoading),
          error: (error, stackTrace) => AppErrorState(
            title: strings.rosaryStepErrorTitle,
            message: strings.rosaryStepErrorMessage,
            actionLabel: strings.rosaryStepBack,
            onAction: () => _goBack(context),
          ),
          data: (session) {
            if (session == null) {
              return AppErrorState(
                title: strings.rosaryStepMissingTitle,
                message: strings.rosaryStepMissingMessage,
                actionLabel: strings.rosaryStepBack,
                onAction: () => _goBack(context),
              );
            }

            final step = session.currentStep;

            return Column(
              children: [
                _TopBar(
                  title: session.mystery.title,
                  strings: strings,
                  onBack: () => _goBack(context),
                  onRestart: () => _restart(context, ref),
                  onShareText: () => ShareImageService.shareText(
                    context: context,
                    text:
                        '${step.prayer.title()}\n\n${step.prayer.text()}\n\n'
                        '${strings.shareSource}: Sala Katoliki App',
                    subject: step.prayer.title(),
                    failureMessage: strings.shareFailed,
                  ),
                  onShareImage: () => ShareImageService.shareImage(
                    context: context,
                    content: ShareCardContent(
                      title: step.prayer.title(),
                      eyebrow: [
                        session.mystery.title,
                        if (step.mysteryTitle != null)
                          step.mysteryTitle!.split(':').first.trim(),
                        strings.rosaryStepStepLabel(
                          session.stepIndex + 1,
                          session.steps.length,
                        ),
                      ].join(' • '),
                      body: step.prayer.readingText,
                      readingStyle: ShareImageService.readingStyleForPrayer(
                        step.prayer.style,
                      ),
                      footerText: strings.shareFooter,
                      endLabel: strings.shareEnd,
                    ),
                    shareText:
                        '${step.prayer.title()}\n\n${step.prayer.text()}\n\n'
                        '${strings.shareSource}: Sala Katoliki App',
                    subject: step.prayer.title(),
                    failureMessage: strings.shareImageFailed,
                  ),
                ),
                Divider(height: 1, color: Theme.of(context).dividerTheme.color),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.screenHorizontal,
                      AppSpacing.xl,
                      AppSpacing.screenHorizontal,
                      AppSpacing.screenBottom,
                    ),
                    children: [
                      _ProgressHeader(session: session, strings: strings),
                      const SizedBox(height: AppSpacing.xl),
                      _BeadProgress(step: step, strings: strings),
                      const SizedBox(height: AppSpacing.xl),
                      if (step.mysteryTitle != null) ...[
                        _MysteryMeditation(step: step),
                        const SizedBox(height: AppSpacing.lg),
                      ],
                      if (step.prayer.usesLitanyStyle)
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (step.prayer.showTitle) ...[
                              Text(
                                step.prayer.title(),
                                style: Theme.of(
                                  context,
                                ).textTheme.headlineMedium,
                              ),
                              const SizedBox(height: AppSpacing.lg),
                            ],
                            LitanyTextView(
                              text: step.prayer.readingText,
                              stRitaStyle: step.prayer.usesStRitaStyle,
                            ),
                          ],
                        )
                      else
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (step.prayer.showTitle) ...[
                              Text(
                                step.prayer.title(),
                                style: Theme.of(
                                  context,
                                ).textTheme.headlineMedium,
                              ),
                              const SizedBox(height: AppSpacing.lg),
                            ],
                            PrayerTextView(text: step.prayer.readingText),
                          ],
                        ),
                    ],
                  ),
                ),
                _StepControls(
                  session: session,
                  strings: strings,
                  onPrevious: () => _move(ref, session, session.stepIndex - 1),
                  onPause: () => context.go('/rosary'),
                  onNext: () => _next(context, ref, session),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Future<void> _move(
    WidgetRef ref,
    RosarySession session,
    int stepIndex,
  ) async {
    await ref
        .read(rosaryProgressProvider.notifier)
        .save(mysteryId: session.mystery.id, stepIndex: stepIndex);
  }

  Future<void> _next(
    BuildContext context,
    WidgetRef ref,
    RosarySession session,
  ) async {
    if (session.canGoNext) {
      await _move(ref, session, session.stepIndex + 1);
      return;
    }

    await ref.read(rosaryProgressProvider.notifier).clear();
    if (context.mounted) {
      context.go('/rosary');
    }
  }

  Future<void> _restart(BuildContext context, WidgetRef ref) async {
    await ref.read(rosaryProgressProvider.notifier).start(mysteryId);
    ref.invalidate(rosarySessionProvider(mysteryId));
  }

  void _goBack(BuildContext context) {
    if (context.canPop()) {
      context.pop();
      return;
    }

    context.go('/rosary');
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.title,
    required this.strings,
    required this.onBack,
    required this.onRestart,
    required this.onShareText,
    required this.onShareImage,
  });

  final String title;
  final AppStrings strings;
  final VoidCallback onBack;
  final VoidCallback onRestart;
  final VoidCallback onShareText;
  final VoidCallback onShareImage;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        children: [
          IconButton(
            tooltip: strings.rosaryStepBack,
            onPressed: onBack,
            icon: const Icon(Icons.arrow_back),
          ),
          Expanded(
            child: Text(
              title,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          ShareActionButton(
            strings: strings,
            onShareText: onShareText,
            onShareImage: onShareImage,
          ),
          IconButton(
            tooltip: strings.rosaryStepRestart,
            onPressed: onRestart,
            icon: const Icon(Icons.restart_alt),
          ),
        ],
      ),
    );
  }
}

class _ProgressHeader extends StatelessWidget {
  const _ProgressHeader({required this.session, required this.strings});

  final RosarySession session;
  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          strings.rosaryStepStepLabel(
            session.stepIndex + 1,
            session.steps.length,
          ),
          style: Theme.of(context).textTheme.labelSmall,
        ),
        const SizedBox(height: AppSpacing.sm),
        LinearProgressIndicator(
          value: session.progress,
          minHeight: 8,
          borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
        ),
      ],
    );
  }
}

class _BeadProgress extends StatelessWidget {
  const _BeadProgress({required this.step, required this.strings});

  final RosaryStep step;
  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    final label = step.isIntro
        ? 'Mwanzo - ${step.beadNumber}/${step.beadTotal}'
        : step.decadeIndex > 5
        ? (step.prayer.usesLitanyStyle
              ? strings.rosaryStepLitany
              : strings.rosaryStepClosing)
        : 'Tendo ${step.decadeIndex} - ${step.beadNumber}/${step.beadTotal}';

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              for (var index = 1; index <= step.beadTotal; index += 1)
                Container(
                  width: 18,
                  height: 18,
                  decoration: BoxDecoration(
                    color: index <= step.beadNumber
                        ? AppColors.gold
                        : Theme.of(context).colorScheme.surfaceContainerHighest,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color:
                          Theme.of(context).dividerTheme.color ??
                          Theme.of(context).colorScheme.outlineVariant,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MysteryMeditation extends StatelessWidget {
  const _MysteryMeditation({required this.step});

  final RosaryStep step;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _ColonSeparatedText(
          text: step.mysteryTitle!,
          style: Theme.of(context).textTheme.titleLarge,
        ),
        if (step.mysteryVirtue != null) ...[
          const SizedBox(height: AppSpacing.sm),
          _ColonSeparatedText(
            text: step.mysteryVirtue!,
            style: Theme.of(
              context,
            ).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
        ],
      ],
    );
  }
}

class _ColonSeparatedText extends StatelessWidget {
  const _ColonSeparatedText({required this.text, required this.style});

  final String text;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final colonIndex = text.indexOf(':');
    if (colonIndex < 0) {
      return Text(text, style: style);
    }

    return Text.rich(
      TextSpan(
        style: style,
        children: [
          TextSpan(text: text.substring(0, colonIndex + 1)),
          TextSpan(
            text: text.substring(colonIndex + 1),
            style: style?.copyWith(fontStyle: FontStyle.italic),
          ),
        ],
      ),
    );
  }
}

class _StepControls extends StatelessWidget {
  const _StepControls({
    required this.session,
    required this.strings,
    required this.onPrevious,
    required this.onPause,
    required this.onNext,
  });

  final RosarySession session;
  final AppStrings strings;
  final VoidCallback onPrevious;
  final VoidCallback onPause;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final borderColor =
        Theme.of(context).dividerTheme.color ??
        Theme.of(context).colorScheme.outlineVariant;

    return SafeArea(
      top: false,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          border: Border(top: BorderSide(color: borderColor)),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.lg,
          ),
          child: Row(
            children: [
              IconButton(
                tooltip: strings.rosaryStepPrevious,
                onPressed: session.canGoPrevious ? onPrevious : null,
                icon: const Icon(Icons.chevron_left),
              ),
              const SizedBox(width: AppSpacing.sm),
              IconButton(
                tooltip: strings.rosaryStepPause,
                onPressed: onPause,
                icon: const Icon(Icons.pause),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: FilledButton.icon(
                  onPressed: onNext,
                  icon: Icon(
                    session.canGoNext ? Icons.chevron_right : Icons.check,
                  ),
                  label: Text(
                    session.canGoNext
                        ? strings.rosaryStepNext
                        : strings.rosaryStepFinish,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
