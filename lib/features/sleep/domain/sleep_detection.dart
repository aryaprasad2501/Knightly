import '../../../core/time/calendar_date.dart';

/// One stretch of sleep as Android's Sleep API reported it.
class SleepSegment {
  const SleepSegment({required this.start, required this.end, required this.status});

  /// `SleepSegmentEvent.STATUS_SUCCESSFUL`: the only status worth importing.
  static const successful = 0;

  final DateTime start;
  final DateTime end;
  final int status;
}

/// A night worked out from detected segments, keyed like a logged night by
/// the morning it ended.
typedef DetectedNight = ({CalendarDate date, DateTime bedAt, DateTime wakeAt});

/// Turns segments into nights: only successful ones; segments less than
/// 90 minutes apart join into one stretch; each morning keeps its longest
/// stretch; stretches shorter than 2 h or longer than 16 h are left out (a
/// nap or a misread).
List<DetectedNight> nightsFromSegments(Iterable<SleepSegment> segments) {
  final ok = [
    for (final s in segments)
      if (s.status == SleepSegment.successful && s.end.isAfter(s.start)) s,
  ]..sort((a, b) => a.start.compareTo(b.start));
  final stretches = <(DateTime, DateTime)>[];
  for (final s in ok) {
    if (stretches.isNotEmpty && s.start.difference(stretches.last.$2) < const Duration(minutes: 90)) {
      final (start, end) = stretches.removeLast();
      stretches.add((start, s.end.isAfter(end) ? s.end : end));
    } else {
      stretches.add((s.start, s.end));
    }
  }
  final byMorning = <CalendarDate, (DateTime, DateTime)>{};
  for (final (bed, wake) in stretches) {
    final length = wake.difference(bed);
    if (length < const Duration(hours: 2) || length > const Duration(hours: 16)) continue;
    final day = CalendarDate.of(wake);
    final kept = byMorning[day];
    if (kept == null || length > kept.$2.difference(kept.$1)) byMorning[day] = (bed, wake);
  }
  return [
    for (final MapEntry(key: date, value: (bed, wake)) in byMorning.entries)
      (date: date, bedAt: bed, wakeAt: wake),
  ]..sort((a, b) => a.date.compareTo(b.date));
}
