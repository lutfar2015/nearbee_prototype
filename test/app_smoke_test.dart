import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nearbee/app.dart';
import 'package:nearbee/features/auth/domain/app_session.dart';

void main() {
  testWidgets('splash reveals the NearBee mark before continuing', (
    tester,
  ) async {
    await appSession.signOut();
    await tester.pumpWidget(const NearBeeApp());

    expect(find.byKey(const ValueKey('nearbee-flight-path')), findsOneWidget);
    expect(find.text('nearbee'), findsOneWidget);
    expect(find.text('Create account'), findsNothing);

    await tester.pump(const Duration(milliseconds: 1100));
    expect(find.text('Create account'), findsNothing);

    await tester.pump(const Duration(milliseconds: 150));
    await tester.pumpAndSettle();
    expect(find.text('Create account'), findsOneWidget);
  });

  testWidgets('mock registration and onboarding reach Discover', (
    tester,
  ) async {
    await appSession.signOut();
    appSession.mockLocationGranted = false;
    await tester.pumpWidget(const NearBeeApp());
    await tester.pump(const Duration(milliseconds: 1300));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();
    final registrationFields = find.byType(TextFormField);
    await tester.enterText(registrationFields.at(0), 'person@example.test');
    await tester.enterText(registrationFields.at(1), 'a-very-safe-password');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).first, '123456');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    final details = find.byType(TextFormField);
    await tester.enterText(details.at(0), 'Sample Person');
    await tester.enterText(details.at(1), 'sample.person');
    await tester.tap(find.text('Choose date'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Music'));
    await tester.pump();
    await tester.tap(find.text('Art & design'));
    await tester.pump();
    await tester.tap(find.text('Travel'));
    await tester.pump();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('What do you do?'), findsOneWidget);

    await tester.tap(find.text('Skip for now'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.bySemanticsLabel('Add a profile photo'));
    await tester.tap(find.bySemanticsLabel('Add a profile photo'));
    await tester.pump();
    await tester.ensureVisible(find.text('Finish'));
    await tester.tap(find.text('Finish'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Allow'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Finish'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Nearby · 14 people'), findsOneWidget);
    expect(find.text('Prototype · sample profiles only'), findsOneWidget);
  });
}
