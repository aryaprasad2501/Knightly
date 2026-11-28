import 'package:material_ui/material_ui.dart';

import '../../../core/design/components/k_bottom_sheet.dart';
import '../../../core/design/components/k_card.dart';
import '../../../core/design/components/k_section_header.dart';
import '../../../core/design/components/k_text_field.dart';
import '../../../core/design/icons/k_glyph.dart';
import '../../../core/design/icons/k_glyphs.dart';
import '../../../core/design/layout/k_page.dart';
import '../../../core/design/theme/theme_context.dart';
import '../../../core/design/tokens/k_spacing.dart';
import '../../demo/presentation/demo_widgets.dart';
import '../domain/help_guides.dart';
import 'report_bug_sheet.dart';
import 'welcome_sheet.dart';

/// Settings › Help: offline guides, common questions, the welcome tour and
/// Report a bug. Everything is written in the app; nothing is fetched.
class HelpScreen extends StatefulWidget {
  const HelpScreen({super.key});

  @override
  State<HelpScreen> createState() => _HelpScreenState();
}

class _HelpScreenState extends State<HelpScreen> {
  String _query = '';

  static KGlyphData _glyph(BuildContext context, HelpTopic topic) => switch (topic) {
    HelpTopic.basics => KGlyphs.home,
    HelpTopic.missions => KGlyphs.tasks,
    HelpTopic.repeats => KGlyphs.repeat,
    HelpTopic.habits => KGlyphs.habit,
    HelpTopic.trackers => KGlyphs.track,
    HelpTopic.sleep => KGlyphs.moon,
    HelpTopic.wishlist => KGlyphs.spark,
    HelpTopic.places => KGlyphs.pin,
    HelpTopic.widgets => KGlyphs.progress,
    HelpTopic.sync => KGlyphs.shield,
    HelpTopic.backup => KGlyphs.backup,
    HelpTopic.looks => context.byStyle(KGlyphs.bolt, KGlyphs.paw),
  };

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final text = context.textStyles;
    final chevron = KIcon(KGlyphs.chevronRight, size: 20, color: p.textMuted);
    final guides = [
      for (final g in helpGuides)
        if (g.matches(_query)) g,
    ];
    final faq = [
      for (final q in helpFaq)
        if (helpMatches(_query, [q.question, q.answer])) q,
    ];
    return KSubpage(
      title: 'Help',
      children: [
        Text(
          'How Knightly works, part by part. All of it is on this phone, so it works offline.',
          style: text.bodyMedium?.copyWith(color: p.textSecondary),
        ),
        const SizedBox(height: KSpacing.md),
        KTextField(
          label: 'Search help',
          hint: 'e.g. repeat, backup, sleep',
          glyph: KGlyphs.search,
          textInputAction: TextInputAction.search,
          onChanged: (value) => setState(() => _query = value.trim()),
        ),
        if (guides.isEmpty && faq.isEmpty) ...[
          const SizedBox(height: KSpacing.lg),
          Text(
            'Nothing in Help matches "$_query". Try another word, or report it below.',
            style: text.bodyMedium?.copyWith(color: p.textMuted),
          ),
        ],
        if (guides.isNotEmpty) ...[
          const SizedBox(height: KSpacing.xl),
          const KSectionHeader('Guides'),
          for (final g in guides) ...[
            KCard(
              glyph: _glyph(context, g.topic),
              title: g.title,
              subtitle: g.summary,
              trailing: chevron,
              onTap: () => showKBottomSheet<void>(
                context: context,
                title: g.title,
                subtitle: g.summary,
                child: _GuideBody(g),
              ),
            ),
            const SizedBox(height: KSpacing.md),
          ],
        ],
        if (faq.isNotEmpty) ...[
          const SizedBox(height: KSpacing.lg),
          const KSectionHeader('Common questions'),
          for (final q in faq) ...[_Question(q), const SizedBox(height: KSpacing.sm)],
        ],
        const SizedBox(height: KSpacing.lg),
        const KSectionHeader('More'),
        KCard(
          glyph: KGlyphs.info,
          title: 'Welcome tour',
          subtitle: 'The five short steps from the first start: themes, tabs, +, your data, reminders',
          trailing: chevron,
          onTap: () => showWelcomeTour(context),
        ),
        const SizedBox(height: KSpacing.md),
        const DemoCard(),
        const SizedBox(height: KSpacing.md),
        const ReportBugCard(),
      ],
    );
  }
}

class _GuideBody extends StatelessWidget {
  const _GuideBody(this.guide);

  final HelpGuide guide;

  @override
  Widget build(BuildContext context) {
    final text = context.textStyles;
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final part in guide.parts) ...[
            Semantics(header: true, child: Text(part.heading, style: text.titleSmall)),
            const SizedBox(height: KSpacing.xxs),
            Text(part.body, style: text.bodyMedium?.copyWith(color: context.palette.textSecondary)),
            const SizedBox(height: KSpacing.lg),
          ],
        ],
      ),
    );
  }
}

/// A question that opens to its answer.
class _Question extends StatefulWidget {
  const _Question(this.question);

  final HelpQuestion question;

  @override
  State<_Question> createState() => _QuestionState();
}

class _QuestionState extends State<_Question> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      container: true,
      expanded: _open,
      child: KCard(
        title: widget.question.question,
        trailing: KIcon(_open ? KGlyphs.chevronDown : KGlyphs.chevronRight, size: 20, color: p.textMuted),
        onTap: () => setState(() => _open = !_open),
        child: _open
            ? Text(
                widget.question.answer,
                style: context.textStyles.bodyMedium?.copyWith(color: p.textSecondary),
              )
            : null,
      ),
    );
  }
}
