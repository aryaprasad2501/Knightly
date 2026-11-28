import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/design/components/k_button.dart';
import '../../../../core/design/components/k_chip.dart';
import '../../../../core/design/components/k_section_header.dart';
import '../../../../core/design/components/k_surface.dart';
import '../../../../core/design/components/k_text_field.dart';
import '../../../../core/design/theme/theme_context.dart';
import '../../../../core/design/tokens/k_spacing.dart';
import '../../../../core/modules/app_module.dart';
import '../../../../core/time/clock.dart';
import '../../../habits/application/habits_providers.dart';
import '../../../tasks/application/tasks_providers.dart';
import '../../../tasks/domain/task.dart';
import '../../application/evening_review_providers.dart';
import '../../data/day_review_repository.dart';
import '../../domain/day_review.dart';

/// Home's evening review: from 7 pm, how the day went (done vs planned, open
/// missions with "Move to tomorrow", habits left), a 1–5 rating and a note.
/// Once saved it shrinks to a summary you can edit.
class EveningReviewCard extends ConsumerStatefulWidget {
  const EveningReviewCard({super.key});

  /// Whether the card shows right now (from 7 pm, or once today is reviewed).
  static bool showsNow(WidgetRef ref) =>
      ref.watch(clockProvider)().hour >= eveningReviewFromHour || ref.watch(todayReviewProvider) != null;

  @override
  ConsumerState<EveningReviewCard> createState() => _EveningReviewCardState();
}

class _EveningReviewCardState extends ConsumerState<EveningReviewCard> {
  final _note = TextEditingController();
  int? _rating;
  bool _editing = false;
  String? _problem;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  void _edit(DayReview? existing) => setState(() {
    _editing = true;
    _rating = existing?.rating;
    _note.text = existing?.note ?? '';
  });

  Future<void> _save() async {
    final problem = DayReview.validate(_rating, _note.text);
    if (problem != null) return setState(() => _problem = problem);
    await ref
        .read(dayReviewRepositoryProvider)
        .save(ref.read(todayProvider), rating: _rating, note: _note.text);
    if (mounted) setState(() => _editing = false);
  }

  @override
  Widget build(BuildContext context) {
    if (!EveningReviewCard.showsNow(ref)) return const SizedBox.shrink();
    final p = context.palette;
    final text = context.textStyles;
    final today = ref.watch(todayProvider);
    final review = ref.watch(todayReviewProvider);
    final on = ref.watch(enabledModulesProvider);

    final missions = on.contains(AppModule.missions) ? ref.watch(missionSummaryProvider).value : null;
    final habits = on.contains(AppModule.habits) ? ref.watch(habitSummaryProvider).value : null;
    final openToday = on.contains(AppModule.missions)
        ? [
            for (final t in ref.watch(openTasksProvider).value ?? const <Task>[])
              if (t.dueDate != null && !t.dueDate!.isAfter(today)) t,
          ]
        : const <Task>[];

    final facts = [
      if (missions != null && missions.totalToday > 0)
        '${missions.completedToday} of ${missions.totalToday} missions done',
      if (habits != null && habits.dueToday > 0)
        habits.doneToday == habits.dueToday
            ? 'all habits done'
            : '${habits.dueToday - habits.doneToday} habit${habits.dueToday - habits.doneToday == 1 ? '' : 's'} left',
    ];

    // Saved and not being edited: a small summary.
    if (review != null && !_editing) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const KSectionHeader('Evening review'),
          KSurface(
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        review.rating == null
                            ? 'Today reviewed'
                            : 'Today: ${DayReview.ratingLabel(review.rating!)} (${review.rating}/5)',
                        style: text.titleSmall,
                      ),
                      if (review.note.isNotEmpty) ...[
                        const SizedBox(height: KSpacing.xxs),
                        Text(review.note, style: text.bodySmall?.copyWith(color: p.textSecondary)),
                      ],
                    ],
                  ),
                ),
                KButton(
                  label: 'Edit',
                  variant: KButtonVariant.secondary,
                  size: KButtonSize.compact,
                  onPressed: () => _edit(review),
                ),
              ],
            ),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const KSectionHeader('Evening review'),
        KSurface(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('How did today go?', style: text.titleMedium),
              if (facts.isNotEmpty) ...[
                const SizedBox(height: KSpacing.xxs),
                Text(
                  '${facts.join(' · ')}.'.replaceFirstMapped(RegExp('^.'), (m) => m[0]!.toUpperCase()),
                  style: text.bodySmall?.copyWith(color: p.textSecondary),
                ),
              ],
              if (openToday.isNotEmpty) ...[
                const SizedBox(height: KSpacing.md),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${openToday.length} mission${openToday.length == 1 ? '' : 's'} still open',
                        style: text.bodyMedium,
                      ),
                    ),
                    KButton(
                      label: 'Move to tomorrow',
                      variant: KButtonVariant.secondary,
                      size: KButtonSize.compact,
                      onPressed: () => ref.read(taskActionsProvider).moveTo([
                        for (final t in openToday)
                          if (!t.isRecurring) t.id,
                      ], today.addDays(1)),
                    ),
                  ],
                ),
                if (openToday.any((t) => t.isRecurring))
                  Text(
                    'Repeating missions stay on their day.',
                    style: text.bodySmall?.copyWith(color: p.textMuted),
                  ),
              ],
              const SizedBox(height: KSpacing.md),
              Wrap(
                spacing: KSpacing.sm,
                runSpacing: KSpacing.sm,
                children: [
                  for (var r = 1; r <= 5; r++)
                    KChip(
                      label: '$r · ${DayReview.ratingLabel(r)}',
                      selected: _rating == r,
                      onSelected: (on) => setState(() {
                        _rating = on ? r : null;
                        _problem = null;
                      }),
                    ),
                ],
              ),
              const SizedBox(height: KSpacing.md),
              KTextField(
                label: 'A line about today (optional)',
                controller: _note,
                hint: 'What went well, what to change',
                maxLines: 2,
                maxLength: DayReview.maxNoteLength,
                errorText: _problem,
              ),
              const SizedBox(height: KSpacing.sm),
              KButton(label: 'Save review', expand: true, onPressed: _save),
            ],
          ),
        ),
      ],
    );
  }
}
