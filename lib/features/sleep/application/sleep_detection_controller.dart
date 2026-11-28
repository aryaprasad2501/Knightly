import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/sleep_detection_channel.dart';
import '../data/sleep_repository.dart';
import '../domain/sleep_detection.dart';

/// Whether this phone detects sleep automatically (kept by Android, per
/// phone), with switching it on or off and importing detected nights.
class SleepDetectionController extends AsyncNotifier<bool> {
  @override
  Future<bool> build() => ref.watch(sleepDetectorProvider).isEnabled();

  /// Asks for permission if needed and starts. Returns a message to show, or
  /// null when it's on.
  Future<String?> enable() async {
    final problem = await ref.read(sleepDetectorProvider).start();
    if (problem == null) {
      state = const AsyncData(true);
      return null;
    }
    state = const AsyncData(false);
    if (problem == 'demo') return 'Not in the demo. Leave the demo (top of the screen) to turn this on.';
    return problem == 'permission'
        ? 'Knightly needs the "Physical activity" permission to notice when you sleep.'
        : 'Sleep detection isn\'t available on this phone (it needs Google Play services).';
  }

  Future<void> disable() async {
    await ref.read(sleepDetectorProvider).stop();
    state = const AsyncData(false);
  }

  /// Adds the nights Android detected since last time, never over a night
  /// already logged. Returns how many were added.
  Future<int> importDetected() async {
    final segments = await ref.read(sleepDetectorProvider).take();
    if (segments.isEmpty) return 0;
    final repo = ref.read(sleepRepositoryProvider);
    var added = 0;
    for (final night in nightsFromSegments(segments)) {
      if (await repo.addDetected(night.date, night.bedAt, night.wakeAt)) added++;
    }
    return added;
  }
}

final sleepDetectionProvider = AsyncNotifierProvider<SleepDetectionController, bool>(
  SleepDetectionController.new,
);
