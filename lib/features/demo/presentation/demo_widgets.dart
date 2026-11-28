import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/design/components/k_card.dart';
import '../../../core/design/components/k_confirmation_dialog.dart';
import '../../../core/design/icons/k_glyph.dart';
import '../../../core/design/icons/k_glyphs.dart';
import '../../../core/design/theme/theme_context.dart';
import '../../../core/design/tokens/k_spacing.dart';
import '../application/demo_mode.dart';

/// Asks before leaving, then ends the demo (the samples are wiped).
Future<void> confirmLeaveDemo(BuildContext context, WidgetRef ref) async {
  final ok = await showKConfirmationDialog(
    context,
    title: 'Leave the demo?',
    message: 'The sample data is wiped. Your own data comes back exactly as you left it.',
    confirmLabel: 'Leave demo',
  );
  if (ok) await ref.read(demoSwitchProvider)?.leave();
}

/// A slim "DEMO" band above the whole app while Demo mode is on, with Leave.
/// Public entry point: the app wraps itself in it.
class DemoBand extends ConsumerWidget {
  const DemoBand({super.key, required this.navigatorContext, required this.child});

  /// The app navigator's context: the band sits above it, and the Leave
  /// question is a dialog on it.
  final BuildContext? Function() navigatorContext;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(demoActiveProvider)) return child;
    final p = context.palette;
    final text = context.textStyles;
    final media = MediaQuery.of(context);
    return ColoredBox(
      color: p.canvas,
      child: Column(
        children: [
          Material(
            color: p.warning.withValues(alpha: 0.18),
            child: Padding(
              padding: EdgeInsets.only(top: media.padding.top, left: KSpacing.lg, right: KSpacing.xs),
              child: Row(
                children: [
                  KIcon(KGlyphs.info, size: 16, color: p.warning),
                  const SizedBox(width: KSpacing.sm),
                  Expanded(
                    child: Text(
                      'DEMO · sample data, not saved',
                      style: text.labelMedium?.copyWith(color: p.warning),
                    ),
                  ),
                  Semantics(
                    container: true,
                    child: TextButton(
                      onPressed: () => confirmLeaveDemo(navigatorContext() ?? context, ref),
                      child: Text('Leave', style: text.labelLarge?.copyWith(color: p.warning)),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: MediaQuery(data: media.removePadding(removeTop: true), child: child),
          ),
        ],
      ),
    );
  }
}

/// "Try with sample data" / "Leave the demo" for Help. Shows nothing where
/// demo is not offered.
class DemoCard extends ConsumerWidget {
  const DemoCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final demo = ref.watch(demoSwitchProvider);
    if (demo == null) return const SizedBox.shrink();
    final chevron = KIcon(KGlyphs.chevronRight, size: 20, color: context.palette.textMuted);
    return ref.watch(demoActiveProvider)
        ? KCard(
            glyph: KGlyphs.close,
            title: 'Leave the demo',
            subtitle: 'Wipe the samples and go back to your own data',
            trailing: chevron,
            onTap: () => confirmLeaveDemo(context, ref),
          )
        : KCard(
            glyph: KGlyphs.spark,
            title: 'Try with sample data',
            subtitle:
                'Opens a demo with made-up missions, habits, water, sleep and more. Your own data is kept '
                'safe and untouched; leaving wipes the samples.',
            trailing: chevron,
            onTap: demo.enter,
          );
  }
}
