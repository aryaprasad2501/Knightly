import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/design/components/k_card.dart';
import '../../../core/design/components/k_toggle.dart';
import '../../../core/design/icons/k_glyphs.dart';
import '../../../core/design/theme/theme_context.dart';
import '../../../core/design/tokens/k_spacing.dart';
import '../application/sleep_detection_controller.dart';

/// Imports nights the phone detected when Knightly starts and whenever it
/// comes back to the front. Public entry point: the app wraps itself in it.
class SleepImportHost extends ConsumerStatefulWidget {
  const SleepImportHost({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<SleepImportHost> createState() => _SleepImportHostState();
}

class _SleepImportHostState extends ConsumerState<SleepImportHost> {
  late final AppLifecycleListener _life;

  @override
  void initState() {
    super.initState();
    _life = AppLifecycleListener(onResume: _import);
    WidgetsBinding.instance.addPostFrameCallback((_) => _import());
  }

  Future<void> _import() async {
    if (!mounted) return;
    await ref.read(sleepDetectionProvider.notifier).importDetected();
  }

  @override
  void dispose() {
    _life.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// "Detect sleep automatically": the on/off switch, with what it does and
/// any problem (permission).
class SleepDetectionCard extends ConsumerStatefulWidget {
  const SleepDetectionCard({super.key});

  @override
  ConsumerState<SleepDetectionCard> createState() => _SleepDetectionCardState();
}

class _SleepDetectionCardState extends ConsumerState<SleepDetectionCard> {
  String? _problem;

  Future<void> _set(bool on) async {
    final controller = ref.read(sleepDetectionProvider.notifier);
    String? problem;
    if (on) {
      problem = await controller.enable();
    } else {
      await controller.disable();
    }
    if (mounted) setState(() => _problem = problem);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final on = ref.watch(sleepDetectionProvider).value ?? false;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KCard(
          glyph: KGlyphs.moon,
          title: 'Detect sleep automatically',
          subtitle: on
              ? 'On. Your phone notices when you sleep; each night appears here by itself. You can still '
                    'edit or delete it.'
              : 'Let your phone notice when you sleep (motion and light, on the phone). Nights you enter '
                    'yourself are never changed.',
          onTap: () => _set(!on),
          trailing: KToggle(value: on, semanticLabel: 'Detect sleep automatically', onChanged: _set),
        ),
        if (_problem != null)
          Padding(
            padding: const EdgeInsets.only(top: KSpacing.xs),
            child: Text(_problem!, style: context.textStyles.bodySmall?.copyWith(color: p.warning)),
          ),
      ],
    );
  }
}
