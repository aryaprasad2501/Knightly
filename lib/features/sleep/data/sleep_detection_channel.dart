import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/sleep_detection.dart';

/// The Android side of automatic sleep detection (SleepTracker.kt,
/// "knightly/sleep"). Behind an interface so tests use a fake.
abstract interface class SleepDetector {
  Future<bool> isEnabled();

  /// Asks for the "Physical activity" permission if needed and starts
  /// detection. Returns null on success, or `permission` / another reason.
  Future<String?> start();
  Future<void> stop();

  /// Segments detected since the last call (they are handed over once).
  Future<List<SleepSegment>> take();
}

class AndroidSleepDetector implements SleepDetector {
  const AndroidSleepDetector();

  static const _channel = MethodChannel('knightly/sleep');

  @override
  Future<bool> isEnabled() async {
    try {
      return await _channel.invokeMethod<bool>('isEnabled') ?? false;
    } on Object {
      return false;
    }
  }

  @override
  Future<String?> start() async {
    try {
      return await _channel.invokeMethod<String>('start');
    } on Object catch (e) {
      return '$e';
    }
  }

  @override
  Future<void> stop() async {
    try {
      await _channel.invokeMethod<void>('stop');
    } on Object {
      // Not running anyway.
    }
  }

  @override
  Future<List<SleepSegment>> take() async {
    try {
      final raw = await _channel.invokeListMethod<Map<Object?, Object?>>('take') ?? const [];
      return [
        for (final m in raw)
          if (m['start'] case final int start)
            if (m['end'] case final int end)
              SleepSegment(
                start: DateTime.fromMillisecondsSinceEpoch(start),
                end: DateTime.fromMillisecondsSinceEpoch(end),
                status: m['status'] as int? ?? -1,
              ),
      ];
    } on Object {
      return const [];
    }
  }
}

final sleepDetectorProvider = Provider<SleepDetector>((ref) => const AndroidSleepDetector());
