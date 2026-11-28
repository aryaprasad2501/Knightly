import 'package:flutter_test/flutter_test.dart';
import 'package:knightly/core/design/components/k_text_field.dart';
import 'package:knightly/features/settings/domain/help_guides.dart';
import 'package:knightly/features/settings/presentation/help_screen.dart';

import '../../helpers/pump_app.dart';

void main() {
  group('help content', () {
    test('every word must appear; case does not matter; empty matches all', () {
      expect(helpMatches('', ['anything']), isTrue);
      expect(helpMatches('Backup FILE', ['Save a backup to a file']), isTrue);
      expect(helpMatches('backup cloud', ['Save a backup to a file']), isFalse);
    });

    test('every topic has one guide, each with parts', () {
      expect({for (final g in helpGuides) g.topic}, HelpTopic.values.toSet());
      expect(helpGuides.length, HelpTopic.values.length);
      for (final g in helpGuides) {
        expect(g.parts, isNotEmpty, reason: g.title);
      }
      expect(helpFaq, isNotEmpty);
    });

    test('the brand word rule holds in Help', () {
      final all = [
        for (final g in helpGuides) ...[
          g.title,
          g.summary,
          for (final p in g.parts) ...[p.heading, p.body],
        ],
        for (final q in helpFaq) ...[q.question, q.answer],
      ].join(' ').toLowerCase();
      expect(all.contains('gotham'), isFalse);
    });
  });

  Future<void> openHelp(WidgetTester tester) async {
    await openSettings(tester);
    await scrollTo(tester, find.text('Help'));
    await tester.tap(find.text('Help').hitTestable());
    await settleWithDatabase(tester);
    expect(find.byType(HelpScreen), findsOneWidget);
  }

  testWidgets('Settings › Help: search, open a guide, open a question', (tester) async {
    usePhoneViewport(tester);
    await pumpKnightlyApp(tester, now: DateTime(2026, 11, 29, 9));
    await openHelp(tester);
    expect(find.text('Getting around'), findsOneWidget);

    await tester.enterText(find.byType(KTextField), 'repeat');
    await tester.pumpAndSettle();
    expect(find.text('How repeats work'), findsOneWidget);
    expect(find.text('Wishlist and budget'), findsNothing);

    await tester.tap(find.text('How repeats work'));
    await tester.pumpAndSettle();
    expect(find.text('Editing a repeating mission'), findsOneWidget);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(KTextField), 'internet');
    await tester.pumpAndSettle();
    final question = find.text('Does Knightly need the internet?');
    await scrollTo(tester, question);
    await tester.tap(question);
    await tester.pumpAndSettle();
    expect(find.textContaining('Everything works offline'), findsOneWidget);

    await tester.enterText(find.byType(KTextField), 'zzzz');
    await tester.pumpAndSettle();
    expect(find.textContaining('Nothing in Help matches'), findsOneWidget);
  });

  testWidgets('the welcome tour replays from Help', (tester) async {
    usePhoneViewport(tester);
    await pumpKnightlyApp(tester, now: DateTime(2026, 11, 29, 9));
    await openHelp(tester);
    await scrollTo(tester, find.text('Welcome tour'));
    await tester.tap(find.text('Welcome tour'));
    await tester.pumpAndSettle();
    expect(find.text('Step 1 of 5'), findsOneWidget);
  });
}
