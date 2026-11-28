import 'package:knightly/features/sleep/data/sleep_detection_channel.dart';
import 'package:knightly/features/sleep/domain/sleep_detection.dart';

/// Stands in for Android's Sleep API in tests.
class FakeSleepDetector implements SleepDetector {
  FakeSleepDetector({this.enabled = false, this.startProblem, List<SleepSegment>? segments})
    : segments = segments ?? [];

  bool enabled;

  /// What start() answers: null (granted) or e.g. 'permission'.
  String? startProblem;
  List<SleepSegment> segments;

  @override
  Future<bool> isEnabled() async => enabled;

  @override
  Future<String?> start() async {
    if (startProblem == null) enabled = true;
    return startProblem;
  }

  @override
  Future<void> stop() async => enabled = false;

  @override
  Future<List<SleepSegment>> take() async {
    final out = segments;
    segments = [];
    return out;
  }
}
