import '../../../core/time/calendar_date.dart';

/// The evening review of one day.
class DayReview {
  const DayReview({required this.date, this.rating, this.note = ''});

  static const maxNoteLength = 500;

  final CalendarDate date;

  /// 1 (rough) to 5 (great), or null.
  final int? rating;
  final String note;

  static String ratingLabel(int rating) => const ['Rough', 'Meh', 'Okay', 'Good', 'Great'][rating - 1];

  /// The first problem with these values, or null.
  static String? validate(int? rating, String note) {
    if (rating != null && (rating < 1 || rating > 5)) return 'Pick a rating from 1 to 5.';
    if (note.trim().length > maxNoteLength) return 'Keep the note under $maxNoteLength characters.';
    if (rating == null && note.trim().isEmpty) return 'Rate the day or write a line.';
    return null;
  }
}
