import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nearbee/app.dart';
import 'package:nearbee/features/auth/domain/app_session.dart';

void main() {
  setUp(() async {
    await appSession.ready;
    await appSession.signOut();
    await appSession.signIn('person@example.test', 'a-very-safe-password');
    appSession.saveBasicDetails(
      name: 'Sample Tester',
      handle: 'sample.tester',
      dob: DateTime(1995),
    );
    appSession.saveInterests(['Music', 'Art', 'Travel']);
    appSession.saveOccupation('Designer');
    appSession.saveProfilePhoto();
    await appSession.finishOnboarding(locationGranted: true);
  });

  testWidgets('Feed shows sample posts and supports likes and profile links', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    appRouter.go('/feed');
    await tester.pumpWidget(const NearBeeApp());
    await tester.pumpAndSettle();
    expect(appSession.onboarded, isTrue);
    expect(find.text('Prototype · sample posts only'), findsOneWidget);
    expect(find.textContaining('A slow morning'), findsOneWidget);
    expect(find.text('24 likes'), findsOneWidget);

    await tester.ensureVisible(find.byIcon(Icons.favorite_border).first);
    await tester.pump();
    await tester.tap(find.byIcon(Icons.favorite_border).first);
    await tester.pump();
    expect(find.text('25 likes'), findsOneWidget);

    await tester.ensureVisible(find.text('@maya.rahman').first);
    await tester.pump();
    await tester.tap(find.text('@maya.rahman').first);
    await tester.pumpAndSettle();
    expect(find.text('Maya Rahman'), findsOneWidget);
    expect(find.text('248'), findsOneWidget);
  });

  testWidgets('My Profile opens and allows editing the display name and bio', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    appRouter.go('/me');
    await tester.pumpWidget(const NearBeeApp());
    await tester.pumpAndSettle();
    expect(appSession.onboarded, isTrue);
    expect(find.text('Sample Tester'), findsOneWidget);
    expect(find.text('Share your first post'), findsOneWidget);
    await tester.tap(find.text('Edit profile'));
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Updated Tester');
    await tester.enterText(fields.at(1), 'A short profile bio.');
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();

    expect(find.text('Updated Tester'), findsOneWidget);
    expect(find.text('A short profile bio.'), findsOneWidget);
  });
}
