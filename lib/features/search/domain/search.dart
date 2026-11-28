/// Search across every module: plain Dart, fed with each module's records.
library;

/// Which module a hit comes from (in result order).
enum SearchKind {
  mission('Missions'),
  habit('Habits'),
  event('Calendar'),
  routine('Routines'),
  careJob('Home care'),
  food('Foods'),
  workoutTemplate('Workout templates'),
  wish('Wishlist');

  const SearchKind(this.label);

  final String label;
}

/// One searchable record: its own words, plus extra text that should match
/// too (notes, checklist, steps…), and the record itself for opening it.
class Searchable {
  const Searchable({
    required this.kind,
    required this.title,
    required this.source,
    this.detail = '',
    this.extra = const [],
  });

  final SearchKind kind;
  final String title;

  /// A short line under the title (date, schedule, area…).
  final String detail;

  /// Other text to search in, e.g. notes or checklist lines.
  final List<String> extra;

  /// The module's own record (a Task, Habit, CalendarEvent…), for opening it.
  final Object source;
}

/// A match, with what matched when it wasn't the title.
class SearchHit {
  const SearchHit(this.item, {this.matchedIn});

  final Searchable item;

  /// The extra line that matched (shown under the title), or null.
  final String? matchedIn;
}

/// Every [items] entry where each word of [query] appears (case-insensitive)
/// in its title, detail or extra text. Title matches come first within each
/// module; modules keep [SearchKind] order. A blank query finds nothing.
Map<SearchKind, List<SearchHit>> searchAll(String query, Iterable<Searchable> items) {
  final words = query.toLowerCase().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
  if (words.isEmpty) return const {};
  final byKind = <SearchKind, List<(int, SearchHit)>>{};
  for (final item in items) {
    final title = item.title.toLowerCase();
    final all = [title, item.detail.toLowerCase(), for (final e in item.extra) e.toLowerCase()].join('\n');
    if (!words.every(all.contains)) continue;
    final inTitle = words.every(title.contains);
    String? matchedIn;
    if (!inTitle) {
      matchedIn = item.extra.where((e) => words.any(e.toLowerCase().contains)).firstOrNull;
    }
    (byKind[item.kind] ??= []).add((inTitle ? 0 : 1, SearchHit(item, matchedIn: matchedIn)));
  }
  return {
    for (final kind in SearchKind.values)
      if (byKind[kind] case final hits?)
        kind: [for (final (_, hit) in hits..sort((a, b) => a.$1.compareTo(b.$1))) hit],
  };
}
