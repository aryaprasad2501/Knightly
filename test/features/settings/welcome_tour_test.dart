import 'package:flutter_test/flutter_test.dart';
import 'package:knightly/core/design/components/k_button.dart';
import 'package:knightly/features/notifications/data/notification_gateway.dart';

import '../../helpers/pump_app.dart';

/// Allows reminders when asked, and counts the asks.
class _AskingGateway extends NoNotifications {
  var asked = 0;

  @override
  Future<bool> requestPermission() async {
    asked++;
    return true;
  }
}

void main() {
  final now = DateTime(2026, 11, 29, 9);

  Future<void> tapButton(WidgetTester tester, String label) async {
    final button = find.widgetWithText(KButton, label);
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  testWidgets('first run: five steps, reminders asked from the last, then gone', (tester) async {
    usePhoneViewport(tester);
    final gateway = _AskingGateway();
    await pumpKnightlyApp(
      tester,
      now: now,
      showWelcome: true,
      overrides: [notificationGatewayProvider.overrideWithValue(gateway)],
    );
    await settleWithDatabase(tester);
    expect(find.text('Step 1 of 5'), findsOneWidget);
    expect(find.text('Three nights. Choose yours.'), findsOneWidget);

    await tapButton(tester, 'Next');
    expect(find.text('Five places, one dock'), findsOneWidget);
    await tapButton(tester, 'Back');
    expect(find.text('Step 1 of 5'), findsOneWidget);
    await tapButton(tester, 'Next');
    await tapButton(tester, 'Next');
    expect(find.text('Add anything with +'), findsOneWidget);
    await tapButton(tester, 'Next');
    expect(find.text('Your data stays with you'), findsOneWidget);
    await tapButton(tester, 'Next');
    expect(find.text('Step 5 of 5'), findsOneWidget);
    expect(find.text('Skip'), findsNothing, reason: 'the last step has nothing to skip');

    await tapButton(tester, 'Allow reminders');
    expect(gateway.asked, 1);
    expect(find.text('Reminders allowed'), findsOneWidget);

    await tapButton(tester, 'Enter the night');
    expect(find.text('Welcome to Knightly'), findsNothing);
  });

  testWidgets('Skip closes it for good', (tester) async {
    usePhoneViewport(tester);
    await pumpKnightlyApp(tester, now: now, showWelcome: true);
    await settleWithDatabase(tester);
    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome to Knightly'), findsNothing);
  });
}
