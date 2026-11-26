import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nearbee/core/l10n/app_localizations.dart';
import 'package:nearbee/core/theme/nb_theme.dart';
import 'package:nearbee/core/widgets/nb_components.dart';
import 'package:nearbee/features/auth/domain/app_session.dart';
import 'package:nearbee/features/discover/domain/discovery_state.dart';
import 'package:nearbee/features/discover/domain/nearby_profile.dart';
import 'package:nearbee/features/discover/presentation/discover_page.dart';
import 'package:nearbee/features/discover/presentation/discovery_controller.dart';

var _pumpSequence = 0;

void main() {
  setUp(() {
    appSession.mockLocationGranted = true;
  });

  testWidgets(
    'renders the fixture orbit count without displaying distance values',
    (tester) async {
      await _pumpDiscover(tester, const DiscoveryState(profiles: _profiles));

      expect(find.text('Nearby · 2 people'), findsOneWidget);
      expect(find.textContaining('m away'), findsNothing);
      expect(find.textContaining('km away'), findsNothing);
      expect(
        find.bySemanticsLabel(RegExp('shared interests, nearby')),
        findsWidgets,
      );
    },
  );

  testWidgets('renders empty, loading, error and offline states', (
    tester,
  ) async {
    await _pumpDiscover(
      tester,
      const DiscoveryState(viewState: DiscoveryViewState.empty),
    );
    expect(find.text('No one nearby right now'), findsOneWidget);

    await _pumpDiscover(
      tester,
      const DiscoveryState(viewState: DiscoveryViewState.loading),
    );
    expect(find.byType(NbOrbitLoader), findsOneWidget);

    await _pumpDiscover(
      tester,
      const DiscoveryState(viewState: DiscoveryViewState.error),
    );
    expect(find.text('Couldn\'t look for people nearby'), findsOneWidget);

    await _pumpDiscover(
      tester,
      const DiscoveryState(
        viewState: DiscoveryViewState.offline,
        profiles: _profiles,
      ),
    );
    expect(
      find.text('You\'re offline — some things may not load.'),
      findsOneWidget,
    );
    expect(find.text('Offline'), findsOneWidget);
  });

  testWidgets('renders location denied state with settings action', (
    tester,
  ) async {
    await _pumpDiscover(
      tester,
      const DiscoveryState(viewState: DiscoveryViewState.locationDenied),
    );
    expect(find.text('Location is off'), findsOneWidget);
    expect(find.text('Others never see where you are.'), findsNothing);
    expect(find.text('Open Settings'), findsOneWidget);
  });
}

Future<void> _pumpDiscover(WidgetTester tester, DiscoveryState initial) async {
  await tester.pumpWidget(
    ProviderScope(
      key: ValueKey(++_pumpSequence),
      overrides: [
        discoveryControllerProvider.overrideWith(
          () => _FixedDiscoveryController(initial),
        ),
      ],
      child: MaterialApp(
        theme: buildNbTheme(dark: true),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const DiscoverPage(),
      ),
    ),
  );
  await tester.pump();
}

class _FixedDiscoveryController extends DiscoveryController {
  _FixedDiscoveryController(this.initial);
  final DiscoveryState initial;

  @override
  DiscoveryState build() => initial;
}

const _profiles = [
  NearbyProfile(
    id: 'one',
    username: 'one',
    name: 'One Person',
    initials: 'OP',
    occupation: 'Designer',
    interests: ['Design'],
    sharedInterestCount: 1,
    hasActiveStory: false,
    verified: false,
    isFriend: false,
    isFollowing: false,
  ),
  NearbyProfile(
    id: 'two',
    username: 'two',
    name: 'Two Person',
    initials: 'TP',
    occupation: 'Artist',
    interests: ['Art'],
    sharedInterestCount: 1,
    hasActiveStory: false,
    verified: false,
    isFriend: false,
    isFollowing: false,
  ),
];
