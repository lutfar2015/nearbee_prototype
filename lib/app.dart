import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'core/l10n/app_localizations.dart';
import 'core/theme/nb_theme.dart';
import 'core/widgets/nb_components.dart';
import 'features/auth/domain/app_session.dart';
import 'features/auth/presentation/auth_pages.dart';
import 'features/discover/presentation/discover_page.dart';
import 'features/discover/presentation/recent_nearby_page.dart';
import 'features/feed/presentation/feed_page.dart';
import 'features/profile/presentation/profile_page.dart';

String _firstIncompleteStep() => switch (appSession.onboardingStep) {
  0 => '/onboarding/details',
  1 => '/onboarding/interests',
  2 => '/onboarding/occupation',
  3 => '/onboarding/profile',
  _ => '/onboarding/permissions',
};

bool _isOnboarding(String path) => path.startsWith('/onboarding/');

final appRouter = GoRouter(
  initialLocation: '/splash',
  refreshListenable: appSession,
  redirect: (context, state) {
    final path = state.matchedLocation;
    final isAuthScreen = const [
      '/welcome',
      '/register',
      '/login',
    ].contains(path);
    if (!appSession.authenticated) {
      if (path == '/underage') return null;
      return _isOnboarding(path) ||
              path == '/verify' ||
              path.startsWith('/discover') ||
              path == '/feed' ||
              path == '/notifications' ||
              path.startsWith('/me')
          ? '/welcome'
          : null;
    }
    if (path == '/underage') return null;
    if (_isOnboarding(path) && appSession.ageGateLocked) return '/underage';
    if (path == '/welcome' || path == '/register' || path == '/login') {
      return appSession.emailVerified
          ? (appSession.onboarded ? '/discover' : _firstIncompleteStep())
          : '/verify';
    }
    if (path == '/verify' && appSession.emailVerified) {
      return _firstIncompleteStep();
    }
    if (path.startsWith('/discover') ||
        path == '/feed' ||
        path == '/notifications' ||
        path.startsWith('/me')) {
      if (!appSession.emailVerified) return '/verify';
      if (!appSession.onboarded) return _firstIncompleteStep();
    }
    if (_isOnboarding(path)) {
      if (!appSession.emailVerified) return '/verify';
      if (appSession.onboarded) return '/discover';
    } else if (isAuthScreen) {
      return null;
    }
    return null;
  },
  routes: [
    GoRoute(path: '/', redirect: (context, state) => '/splash'),
    GoRoute(path: '/splash', builder: (context, state) => const SplashPage()),
    GoRoute(path: '/welcome', builder: (context, state) => const WelcomePage()),
    GoRoute(
      path: '/register',
      builder: (context, state) => const RegistrationPage(),
    ),
    GoRoute(path: '/login', builder: (context, state) => const LoginPage()),
    GoRoute(
      path: '/verify',
      builder: (context, state) => const VerifyEmailPage(),
    ),
    GoRoute(
      path: '/underage',
      builder: (context, state) => const UnderageBlockPage(),
    ),
    GoRoute(
      path: '/onboarding/details',
      builder: (context, state) => const BasicDetailsPage(),
    ),
    GoRoute(
      path: '/onboarding/interests',
      builder: (context, state) => const InterestsPage(),
    ),
    GoRoute(
      path: '/onboarding/occupation',
      builder: (context, state) => const OccupationPage(),
    ),
    GoRoute(
      path: '/onboarding/profile',
      builder: (context, state) => const ProfileSetupPage(),
    ),
    GoRoute(
      path: '/onboarding/permissions',
      builder: (context, state) => const PermissionPrimingPage(),
    ),
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) =>
          AppNavigationShell(navigationShell: navigationShell),
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/discover',
              builder: (context, state) => const DiscoverPage(),
              routes: [
                GoRoute(
                  path: 'recent',
                  builder: (context, state) => const RecentNearbyPage(),
                ),
                GoRoute(
                  path: 'nearby/:userId',
                  builder: (context, state) => NearbyProfileRoutePage(
                    userId: state.pathParameters['userId']!,
                  ),
                ),
              ],
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/feed',
              builder: (context, state) => const FeedPage(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/create',
              builder: (context, state) => PlaceholderPage(
                title: AppLocalizations.of(context)!.createTab,
              ),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/notifications',
              builder: (context, state) => PlaceholderPage(
                title: AppLocalizations.of(context)!.notificationsTab,
              ),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/me',
              builder: (context, state) => const ProfilePage(),
              routes: [
                GoRoute(
                  path: 'edit',
                  builder: (context, state) => const EditProfilePage(),
                ),
              ],
            ),
          ],
        ),
      ],
    ),
    GoRoute(
      path: '/search',
      builder: (context, state) =>
          PlaceholderPage(title: AppLocalizations.of(context)!.searchLabel),
    ),
    GoRoute(
      path: '/messages',
      builder: (context, state) =>
          PlaceholderPage(title: AppLocalizations.of(context)!.messagesLabel),
    ),
    GoRoute(
      path: '/u/:username',
      builder: (context, state) =>
          ProfilePage(username: state.pathParameters['username']),
    ),
  ],
);

class NearBeeApp extends StatelessWidget {
  const NearBeeApp({super.key});

  @override
  Widget build(BuildContext context) => ProviderScope(
    child: MaterialApp.router(
      debugShowCheckedModeBanner: false,
      onGenerateTitle: (context) => AppLocalizations.of(context)!.appTitle,
      theme: buildNbTheme(dark: false),
      darkTheme: buildNbTheme(dark: true),
      themeMode: ThemeMode.dark,
      routerConfig: appRouter,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, child) {
        final media = MediaQuery.of(context);
        return MediaQuery(
          data: media.copyWith(
            textScaler: media.textScaler.clamp(maxScaleFactor: 1.3),
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
    ),
  );
}

class AppNavigationShell extends StatelessWidget {
  const AppNavigationShell({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: TickerMode(
      enabled: navigationShell.currentIndex == 0,
      child: navigationShell,
    ),
    bottomNavigationBar: SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 12),
        child: Container(
          height: 64,
          decoration: BoxDecoration(
            color: context.nbColors.surface1.withValues(alpha: 0.94),
            borderRadius: BorderRadius.circular(context.nbRadii.pill),
            border: Border.all(color: context.nbColors.borderSubtle),
            boxShadow: Theme.of(context).brightness == Brightness.light
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.08),
                      blurRadius: 16,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : null,
          ),
          child: Row(
            children: [
              _TabButton(
                label: AppLocalizations.of(context)!.discoverTab,
                icon: Icons.circle_outlined,
                activeIcon: Icons.track_changes,
                selected: navigationShell.currentIndex == 0,
                onTap: () => _goBranch(0),
              ),
              _TabButton(
                label: AppLocalizations.of(context)!.feedTab,
                icon: Icons.home_outlined,
                activeIcon: Icons.home,
                selected: navigationShell.currentIndex == 1,
                onTap: () => _goBranch(1),
              ),
              Expanded(
                child: Semantics(
                  button: true,
                  label: AppLocalizations.of(context)!.createTab,
                  child: IconButton(
                    onPressed: () =>
                        showNbSheet<void>(context, const _CreateSheet()),
                    icon: CircleAvatar(
                      radius: 24,
                      backgroundColor: context.nbColors.primary,
                      child: Icon(
                        Icons.add,
                        color: context.nbColors.onPrimary,
                        size: 28,
                      ),
                    ),
                  ),
                ),
              ),
              _TabButton(
                label: AppLocalizations.of(context)!.notificationsTab,
                icon: Icons.notifications_none,
                activeIcon: Icons.notifications,
                selected: navigationShell.currentIndex == 3,
                onTap: () => _goBranch(3),
                showDot: true,
              ),
              _TabButton(
                label: AppLocalizations.of(context)!.profileTab,
                icon: Icons.person_outline,
                activeIcon: Icons.person,
                selected: navigationShell.currentIndex == 4,
                onTap: () => _goBranch(4),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  void _goBranch(int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }
}

class _TabButton extends StatelessWidget {
  const _TabButton({
    required this.label,
    required this.icon,
    required this.activeIcon,
    required this.selected,
    required this.onTap,
    this.showDot = false,
  });

  final String label;
  final IconData icon;
  final IconData activeIcon;
  final bool selected;
  final VoidCallback onTap;
  final bool showDot;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Semantics(
      button: true,
      selected: selected,
      label: label,
      child: InkResponse(
        onTap: onTap,
        radius: 28,
        child: SizedBox(
          height: 64,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                selected ? activeIcon : icon,
                size: 24,
                color: context.nbColors.textPrimary,
              ),
              const SizedBox(height: 4),
              AnimatedContainer(
                duration: context.nbMotion.base,
                width: selected ? 4 : 0,
                height: 4,
                decoration: BoxDecoration(
                  color: context.nbColors.accent,
                  shape: BoxShape.circle,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _CreateSheet extends StatelessWidget {
  const _CreateSheet();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsetsDirectional.fromSTEB(20, 12, 20, 24),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 36,
          height: 4,
          decoration: BoxDecoration(
            color: context.nbColors.borderStrong,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(height: 20),
        for (final (title, subtitle, icon) in [
          (
            AppLocalizations.of(context)!.post,
            AppLocalizations.of(context)!.postDescription,
            Icons.image_outlined,
          ),
          (
            AppLocalizations.of(context)!.story,
            AppLocalizations.of(context)!.storyDescription,
            Icons.auto_stories_outlined,
          ),
          (
            AppLocalizations.of(context)!.reel,
            AppLocalizations.of(context)!.reelDescription,
            Icons.movie_outlined,
          ),
          (
            AppLocalizations.of(context)!.poll,
            AppLocalizations.of(context)!.pollDescription,
            Icons.poll_outlined,
          ),
        ])
          ListTile(
            leading: CircleAvatar(
              backgroundColor: context.nbColors.surface2,
              child: Icon(icon),
            ),
            title: Text(title, style: context.nbText.title),
            subtitle: Text(
              subtitle,
              style: context.nbText.caption.copyWith(
                color: context.nbColors.textSecondary,
              ),
            ),
            onTap: () => Navigator.pop(context),
          ),
      ],
    ),
  );
}

class PlaceholderPage extends StatelessWidget {
  const PlaceholderPage({required this.title, super.key});
  final String title;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(title)),
    body: Center(
      child: Text(
        AppLocalizations.of(context)!.prototypePlaceholder,
        style: context.nbText.body,
      ),
    ),
  );
}

class NearbyProfileRoutePage extends StatelessWidget {
  const NearbyProfileRoutePage({required this.userId, super.key});
  final String userId;

  @override
  Widget build(BuildContext context) =>
      PlaceholderPage(title: AppLocalizations.of(context)!.nearbyProfile);
}
