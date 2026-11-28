import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:knightly/core/time/calendar_date.dart';
import 'package:knightly/core/time/habit_schedule.dart';
import 'package:knightly/features/habits/data/habit_repository.dart';
import 'package:knightly/features/habits/domain/habit.dart';
import 'package:knightly/features/routines/data/routine_repository.dart';
import 'package:knightly/features/routines/domain/routine.dart';
import 'package:knightly/features/search/domain/search.dart';
import 'package:knightly/features/search/presentation/search_screen.dart';
import 'package:knightly/features/tasks/data/task_repository.dart';
import 'package:knightly/features/tasks/domain/task.dart';

import '../../helpers/pump_app.dart';

void main() {
  final now = DateTime(2026, 11, 28, 18);

  group('searchAll', () {
    Searchable item(SearchKind kind, String title, {List<String> extra = const []}) =>
        Searchable(kind: kind, title: title, extra: extra, source: title);

    final items = [
      item(SearchKind.habit, 'Read'),
      item(SearchKind.mission, 'Trip prep', extra: ['Book train', 'Pack bag']),
      item(SearchKind.mission, 'Book club'),
      item(SearchKind.routine, 'Night', extra: ['Read a book']),
    ];

    test('every word must match; modules keep their order; title matches first', () {
      final r = searchAll('book', items);
      expect(r.keys, [SearchKind.mission, SearchKind.routine]);
      expect([for (final h in r[SearchKind.mission]!) h.item.title], ['Book club', 'Trip prep']);
      expect(r[SearchKind.mission]![1].matchedIn, 'Book train');
      expect(searchAll('book train', items)[SearchKind.mission]!.single.item.title, 'Trip prep');
    });

    test('a blank query finds nothing', () => expect(searchAll('  ', items), isEmpty));
  });

  testWidgets('the search button opens Search; it finds a mission by its checklist and a routine by a step', (
    tester,
  ) async {
    usePhoneViewport(tester);
    await pumpSeededKnightlyApp(
      tester,
      now: now,
      seed: (db) async {
        await TaskRepository(db, clock: () => now).create(
          TaskDraft(title: 'Weekend trip', dueDate: CalendarDate.of(now)),
          checks: const [TaskCheckDraft(title: 'Pack the passport')],
        );
        await RoutineRepository(db, clock: () => now).create(
          const RoutineDraft(
            name: 'Leaving home',
            schedule: EveryDay(),
            steps: [StepDraft(title: 'Check passport')],
          ),
        );
        await HabitRepository(
          db,
          clock: () => now,
        ).create(const HabitDraft(name: 'Stretch', schedule: EveryDay()));
      },
    );
    await tester.tap(find.byTooltip('Search everything').hitTestable().first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'passport');
    await settleWithDatabase(tester);

    expect(find.text('MISSIONS · 1'), findsOneWidget);
    expect(find.text('ROUTINES · 1'), findsOneWidget);
    expect(find.text('“Pack the passport”'), findsOneWidget);
    Finder inSearch(Finder f) => find.descendant(of: find.byType(SearchScreen), matching: f);
    expect(inSearch(find.text('Stretch')), findsNothing);

    await tester.tap(inSearch(find.text('Weekend trip')));
    await tester.pumpAndSettle();
    expect(find.text('Edit mission'), findsOneWidget);
  });
}
