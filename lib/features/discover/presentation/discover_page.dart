import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/nb_theme.dart';
import '../../../core/widgets/nb_components.dart';
import '../../auth/data/api_auth_gateway.dart';
import '../../auth/domain/app_session.dart';
import '../../relationships/domain/relationship_state.dart';
import '../domain/discovery_state.dart';
import '../domain/nearby_profile.dart';
import 'discovery_controller.dart';

class DiscoverPage extends ConsumerStatefulWidget {
  const DiscoverPage({super.key});

  @override
  ConsumerState<DiscoverPage> createState() => _DiscoverPageState();
}

class _DiscoverPageState extends ConsumerState<DiscoverPage>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _orbit = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 33),
  )..repeat();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (!appSession.mockLocationGranted) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          ref
              .read(discoveryControllerProvider.notifier)
              .showPreviewState(DiscoveryViewState.locationDenied);
        }
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_refreshLocationAccess());
    }
  }

  Future<void> _refreshLocationAccess() async {
    if (!appSession.locationPermissionHandled) return;
    final granted = await appSession.refreshLocationPermission();
    if (granted && mounted) {
      await ref.read(discoveryControllerProvider.notifier).refreshNearby();
    } else if (!granted &&
        appSession.authGateway is ApiAuthGateway &&
        mounted &&
        ref.read(discoveryControllerProvider).availability ==
            AvailabilityMode.available) {
      final controller = ref.read(discoveryControllerProvider.notifier);
      await controller.setAvailability(AvailabilityMode.invisible);
      controller.showPreviewState(DiscoveryViewState.locationDenied);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _orbit.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(discoveryControllerProvider);
    final strings = AppLocalizations.of(context)!;
    final reducedMotion =
        state.reduceMotion || MediaQuery.disableAnimationsOf(context);
    final profiles =
        state.availability == AvailabilityMode.available &&
            state.viewState != DiscoveryViewState.empty &&
            state.viewState != DiscoveryViewState.locationDenied
        ? state.profiles.take(13).toList(growable: false)
        : const <NearbyProfile>[];
    final colors = context.nbColors;

    return Scaffold(
      backgroundColor: colors.bgCanvas,
      body: SafeArea(
        child: Column(
          children: [
            _DiscoverAppBar(
              availability: state.availability,
              onAvailabilityTap: () =>
                  showNbSheet<void>(context, const AvailabilitySheet()),
              onSearchTap: () => context.push('/search'),
              onMessagesTap: () => context.push('/messages'),
              onPreviewState: (viewState) => ref
                  .read(discoveryControllerProvider.notifier)
                  .showPreviewState(viewState),
            ),
            if (state.viewState == DiscoveryViewState.offline)
              NbBanner(
                message: strings.offlineBanner,
                variant: NbBannerVariant.warning,
              ),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final minSide = math.min(
                    constraints.maxWidth,
                    constraints.maxHeight,
                  );
                  final k = math.min(
                    1.0,
                    math.max(0.55, (minSide / 2 - 6) / 188),
                  );
                  return Stack(
                    fit: StackFit.expand,
                    children: [
                      RepaintBoundary(
                        child: CustomPaint(
                          painter: _OrbitPainter(
                            colors: colors,
                            availability: state.availability,
                            reducedMotion: reducedMotion,
                            scale: k,
                          ),
                        ),
                      ),
                      if (state.viewState == DiscoveryViewState.locationDenied)
                        _LocationDeniedState(
                          onOpenSettings: () async {
                            final opened = await appSession
                                .openLocationSettings();
                            if (!opened && context.mounted) {
                              showNbToast(context, strings.openSettings);
                            }
                          },
                        )
                      else if (state.viewState == DiscoveryViewState.error)
                        NbErrorState(
                          title: strings.discoverError,
                          message: strings.discoverErrorBody,
                          onRetry: () => ref
                              .read(discoveryControllerProvider.notifier)
                              .refreshNearby(),
                        )
                      else if (state.viewState == DiscoveryViewState.loading)
                        Center(
                          child: NbOrbitLoader(reduceMotion: reducedMotion),
                        )
                      else if (state.availability != AvailabilityMode.available)
                        _UnavailableCanvas(
                          state: state,
                          onGoAvailable: () => ref
                              .read(discoveryControllerProvider.notifier)
                              .setAvailability(AvailabilityMode.available),
                        )
                      else if (state.viewState == DiscoveryViewState.empty ||
                          profiles.isEmpty)
                        _NoPeopleState(
                          onRecent: () => context.push('/discover/recent'),
                        )
                      else
                        AnimatedBuilder(
                          animation: _orbit,
                          builder: (context, child) {
                            final elapsed =
                                _orbit.lastElapsedDuration?.inMicroseconds ?? 0;
                            final time =
                                elapsed / Duration.microsecondsPerSecond;
                            final center = Offset(
                              constraints.maxWidth / 2,
                              constraints.maxHeight / 2,
                            );
                            final innerCount = math.min(profiles.length, 5);
                            final outerCount = math.max(
                              0,
                              profiles.length - innerCount,
                            );
                            return Stack(
                              clipBehavior: Clip.none,
                              children: [
                                Positioned(
                                  left: center.dx - 48,
                                  top: center.dy - 48,
                                  child: GestureDetector(
                                    onTap: () => showNbSheet<void>(
                                      context,
                                      const AvailabilitySheet(),
                                    ),
                                    child: _SelfAvatar(
                                      availability: state.availability,
                                    ),
                                  ),
                                ),
                                for (
                                  var index = 0;
                                  index < profiles.length;
                                  index++
                                )
                                  _orbitAvatar(
                                    context: context,
                                    profile: profiles[index],
                                    center: center,
                                    time: reducedMotion ? 0 : time,
                                    ring: index < 5 ? 1 : 2,
                                    index: index < 5 ? index : index - 5,
                                    count: index < 5 ? innerCount : outerCount,
                                    scale: k,
                                    onTap: () => showNbSheet<void>(
                                      context,
                                      ProfilePreviewSheet(
                                        profile: profiles[index],
                                      ),
                                    ),
                                  ),
                                if (state.profiles.length > 13)
                                  Positioned(
                                    left: center.dx - 22,
                                    top: center.dy + 60,
                                    child: TextButton(
                                      onPressed: () => _showNearbySheet(
                                        context,
                                        state.profiles,
                                      ),
                                      child: Text(
                                        '+${state.profiles.length - 13}',
                                      ),
                                    ),
                                  ),
                                if (state.viewState ==
                                    DiscoveryViewState.offline)
                                  Positioned(
                                    top: 12,
                                    left: 0,
                                    right: 0,
                                    child: Center(
                                      child: Text(
                                        'Offline',
                                        style: context.nbText.caption.copyWith(
                                          color: colors.textTertiary,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            );
                          },
                        ),
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        child: _NearbyPeek(
                          count:
                              state.availability == AvailabilityMode.available
                              ? state.profiles.length
                              : 0,
                          onTap: () =>
                              _showNearbySheet(context, state.profiles),
                        ),
                      ),
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 78,
                        child: Center(
                          child: Text(
                            strings.mockDataNotice,
                            style: context.nbText.caption.copyWith(
                              color: colors.textTertiary,
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _orbitAvatar({
    required BuildContext context,
    required NearbyProfile profile,
    required Offset center,
    required double time,
    required int ring,
    required int index,
    required int count,
    required double scale,
    required VoidCallback onTap,
  }) {
    if (count == 0) return const SizedBox.shrink();
    final period = ring == 1 ? 90.0 : 140.0;
    final direction = ring == 1 ? 1.0 : -1.0;
    final start = ring == 1 ? 0.45 : 1.1;
    final angle =
        start +
        (2 * math.pi * index / count) +
        direction * 2 * math.pi * time / period;
    final size = (ring == 1 ? 60.0 : 56.0) * scale;
    final radius = (ring == 1 ? 98.0 : 160.0) * scale;
    final point = center + Offset(math.cos(angle), math.sin(angle)) * radius;
    return Positioned(
      left: point.dx - size / 2,
      top: point.dy - size / 2,
      width: size,
      height: size,
      child: Semantics(
        button: true,
        label:
            '${profile.name}, ${profile.occupation}, ${AppLocalizations.of(context)!.sharedInterests(profile.sharedInterestCount)}, nearby',
        child: GestureDetector(
          onTap: onTap,
          child: NbAvatar(
            initials: profile.initials,
            size: size,
            semanticLabel:
                '${profile.name}, ${profile.occupation}, ${AppLocalizations.of(context)!.sharedInterests(profile.sharedInterestCount)}, nearby',
            hasStory: profile.hasActiveStory,
          ),
        ),
      ),
    );
  }

  void _showNearbySheet(BuildContext context, List<NearbyProfile> profiles) {
    showNbSheet<void>(
      context,
      NearbyListSheet(
        profiles: profiles,
        onProfileTap: (profile) {
          Navigator.of(context).pop();
          showNbSheet<void>(context, ProfilePreviewSheet(profile: profile));
        },
        onRecentTap: () {
          Navigator.of(context).pop();
          context.push('/discover/recent');
        },
      ),
    );
  }
}

class _DiscoverAppBar extends StatelessWidget {
  const _DiscoverAppBar({
    required this.availability,
    required this.onAvailabilityTap,
    required this.onSearchTap,
    required this.onMessagesTap,
    required this.onPreviewState,
  });

  final AvailabilityMode availability;
  final VoidCallback onAvailabilityTap;
  final VoidCallback onSearchTap;
  final VoidCallback onMessagesTap;
  final ValueChanged<DiscoveryViewState> onPreviewState;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final label = switch (availability) {
      AvailabilityMode.available => strings.available,
      AvailabilityMode.invisible => strings.invisible,
      AvailabilityMode.paused => strings.paused,
    };
    final dotColor = switch (availability) {
      AvailabilityMode.available => context.nbColors.accent,
      AvailabilityMode.invisible => context.nbColors.textTertiary,
      AvailabilityMode.paused => context.nbColors.warning,
    };
    return SizedBox(
      height: 56,
      child: Row(
        children: [
          IconButton(
            tooltip: strings.searchLabel,
            onPressed: onSearchTap,
            icon: const Icon(Icons.search),
          ),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(strings.nearby, style: context.nbText.h3),
                Semantics(
                  button: true,
                  label: strings.availabilityLabel(label),
                  child: InkWell(
                    onTap: onAvailabilityTap,
                    borderRadius: BorderRadius.circular(context.nbRadii.pill),
                    child: Padding(
                      padding: const EdgeInsetsDirectional.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.circle, size: 8, color: dotColor),
                          const SizedBox(width: 4),
                          Text(label, style: context.nbText.caption),
                          const Icon(Icons.expand_more, size: 14),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: strings.messagesLabel,
            onPressed: onMessagesTap,
            icon: const Icon(Icons.chat_bubble_outline),
          ),
          PopupMenuButton<DiscoveryViewState>(
            tooltip: strings.previewState,
            icon: const Icon(Icons.more_vert),
            onSelected: onPreviewState,
            itemBuilder: (context) => [
              PopupMenuItem(
                value: DiscoveryViewState.ready,
                child: Text(strings.sampleProfiles),
              ),
              PopupMenuItem(
                value: DiscoveryViewState.loading,
                child: Text(strings.loadingState),
              ),
              PopupMenuItem(
                value: DiscoveryViewState.empty,
                child: Text(strings.emptyState),
              ),
              PopupMenuItem(
                value: DiscoveryViewState.error,
                child: Text(strings.errorState),
              ),
              PopupMenuItem(
                value: DiscoveryViewState.offline,
                child: Text(strings.offlineState),
              ),
              PopupMenuItem(
                value: DiscoveryViewState.locationDenied,
                child: Text(strings.locationOffState),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SelfAvatar extends StatelessWidget {
  const _SelfAvatar({required this.availability});
  final AvailabilityMode availability;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 96,
    height: 96,
    child: Stack(
      alignment: Alignment.center,
      children: [
        Container(
          width: 96,
          height: 96,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: availability == AvailabilityMode.available
                  ? context.nbColors.accent
                  : availability == AvailabilityMode.paused
                  ? context.nbColors.warning
                  : context.nbColors.borderStrong,
              width: 3,
            ),
            boxShadow: availability == AvailabilityMode.available
                ? [
                    BoxShadow(
                      color: context.nbColors.accent.withValues(alpha: 0.16),
                      blurRadius: 28,
                    ),
                  ]
                : null,
          ),
          padding: const EdgeInsets.all(5),
          child: CircleAvatar(
            backgroundColor: context.nbColors.surface3,
            child: Text(
              AppLocalizations.of(context)!.selfLabel,
              style: context.nbText.h3,
            ),
          ),
        ),
        if (availability != AvailabilityMode.available)
          PositionedDirectional(
            bottom: 0,
            end: 0,
            child: CircleAvatar(
              radius: 13,
              backgroundColor: context.nbColors.surface3,
              child: Icon(
                availability == AvailabilityMode.paused
                    ? Icons.pause
                    : Icons.visibility_off,
                size: 16,
                color: context.nbColors.textSecondary,
              ),
            ),
          ),
      ],
    ),
  );
}

class _OrbitPainter extends CustomPainter {
  const _OrbitPainter({
    required this.colors,
    required this.availability,
    required this.reducedMotion,
    required this.scale,
  });

  final NbColors colors;
  final AvailabilityMode availability;
  final bool reducedMotion;
  final double scale;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final background = Paint()
      ..shader = RadialGradient(
        colors: [colors.canvasGlow, colors.bgCanvas],
        stops: const [0, 1],
      ).createShader(Rect.fromCircle(center: center, radius: size.width * 0.6));
    canvas.drawRect(Offset.zero & size, background);
    final opacity = availability == AvailabilityMode.available ? 0.12 : 0.05;
    final rings = Paint()
      ..color = colors.textPrimary.withValues(alpha: opacity)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    canvas.drawCircle(center, 72 * scale, rings);
    canvas.drawCircle(center, 98 * scale, rings);
    canvas.drawCircle(center, 160 * scale, rings);
    if (availability == AvailabilityMode.available) {
      final halo = Paint()
        ..color = colors.accent.withValues(alpha: reducedMotion ? 0.12 : 0.08)
        ..style = PaintingStyle.stroke
        ..strokeWidth = reducedMotion ? 1.5 : 2;
      canvas.drawCircle(center, 58 * scale, halo);
    }
  }

  @override
  bool shouldRepaint(covariant _OrbitPainter oldDelegate) =>
      oldDelegate.colors != colors ||
      oldDelegate.availability != availability ||
      oldDelegate.reducedMotion != reducedMotion ||
      oldDelegate.scale != scale;
}

class _NearbyPeek extends StatelessWidget {
  const _NearbyPeek({required this.count, required this.onTap});
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: context.nbColors.surface1,
    borderRadius: BorderRadius.vertical(
      top: Radius.circular(context.nbRadii.xl),
    ),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(context.nbRadii.xl),
      ),
      child: SizedBox(
        height: 72,
        child: Column(
          children: [
            const SizedBox(height: 8),
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: context.nbColors.borderStrong,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  AppLocalizations.of(context)!.nearbyPeople(count),
                  style: context.nbText.bodyStrong,
                ),
                const SizedBox(width: 4),
                Icon(
                  Icons.keyboard_arrow_up,
                  color: context.nbColors.textSecondary,
                  size: 20,
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

class NearbyListSheet extends StatelessWidget {
  const NearbyListSheet({
    required this.profiles,
    required this.onProfileTap,
    required this.onRecentTap,
    super.key,
  });

  final List<NearbyProfile> profiles;
  final ValueChanged<NearbyProfile> onProfileTap;
  final VoidCallback onRecentTap;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      const _SheetHandle(),
      Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(20, 12, 12, 8),
        child: Row(
          children: [
            Expanded(
              child: Text(
                AppLocalizations.of(context)!.nearbyPeople(profiles.length),
                style: context.nbText.h3,
              ),
            ),
            IconButton(
              tooltip: AppLocalizations.of(context)!.howNearbyWorks,
              onPressed: () =>
                  showNbSheet<void>(context, const PrivacyExplainerSheet()),
              icon: const Icon(Icons.info_outline),
            ),
            IconButton(
              tooltip: AppLocalizations.of(context)!.recentlyNearby,
              onPressed: onRecentTap,
              icon: const Icon(Icons.history),
            ),
          ],
        ),
      ),
      Expanded(
        child: profiles.isEmpty
            ? NbEmptyState(
                title: AppLocalizations.of(context)!.noOneNearby,
                message: AppLocalizations.of(context)!.noOneNearbyBody,
                action: NbButton(
                  label: AppLocalizations.of(context)!.recentlyNearby,
                  variant: NbButtonVariant.secondary,
                  onPressed: onRecentTap,
                ),
              )
            : ListView.separated(
                padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 24),
                itemCount: profiles.length,
                separatorBuilder: (context, index) =>
                    const SizedBox(height: 12),
                itemBuilder: (context, index) => _ProfileRow(
                  profile: profiles[index],
                  onTap: () => onProfileTap(profiles[index]),
                ),
              ),
      ),
    ],
  );
}

class ProfilePreviewSheet extends StatefulWidget {
  const ProfilePreviewSheet({required this.profile, super.key});
  final NearbyProfile profile;

  @override
  State<ProfilePreviewSheet> createState() => _ProfilePreviewSheetState();
}

class _ProfilePreviewSheetState extends State<ProfilePreviewSheet> {
  late bool _following = widget.profile.isFollowing;
  late bool _requestedFriend = false;

  @override
  Widget build(BuildContext context) {
    final profile = widget.profile;
    final follow = _following ? FollowState.following : FollowState.none;
    final relation = RelationshipState(
      follow: follow,
      friend: profile.isFriend
          ? FriendState.friends
          : (_requestedFriend ? FriendState.requestSent : FriendState.none),
    );
    return SingleChildScrollView(
      padding: const EdgeInsetsDirectional.fromSTEB(20, 12, 20, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SheetHandle(),
          const SizedBox(height: 24),
          Center(
            child: NbAvatar(
              initials: profile.initials,
              size: 80,
              semanticLabel: profile.name,
              hasStory: profile.hasActiveStory,
            ),
          ),
          const SizedBox(height: 12),
          Center(child: Text(profile.name, style: context.nbText.h3)),
          Center(
            child: Text(
              '@${profile.username}',
              style: context.nbText.body.copyWith(
                color: context.nbColors.textSecondary,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Center(child: Text(profile.occupation, style: context.nbText.body)),
          const SizedBox(height: 16),
          Center(
            child: Container(
              decoration: BoxDecoration(
                color: context.nbColors.surface2,
                borderRadius: BorderRadius.circular(context.nbRadii.pill),
              ),
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: 10,
                vertical: 6,
              ),
              child: Text(
                AppLocalizations.of(context)!.nearbyNow,
                style: context.nbText.caption,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            AppLocalizations.of(context)!.othersSeeNearby,
            style: context.nbText.body,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final interest in profile.interests.take(4))
                NbChip(label: interest, selected: false),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: NbButton(
                  label: relation.followLabel,
                  variant: relation.follow == FollowState.following
                      ? NbButtonVariant.secondary
                      : NbButtonVariant.primary,
                  onPressed: () => setState(() => _following = !_following),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: NbButton(
                  label: relation.friendLabel,
                  variant: NbButtonVariant.secondary,
                  onPressed: relation.friend == FriendState.none
                      ? () {
                          setState(() => _requestedFriend = true);
                          showNbToast(
                            context,
                            AppLocalizations.of(context)!.requestSent,
                          );
                        }
                      : relation.friend == FriendState.requestSent
                      ? () => setState(() => _requestedFriend = false)
                      : null,
                  enabled: relation.friend != FriendState.friends,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Center(
            child: TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(AppLocalizations.of(context)!.viewFullProfile),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileRow extends StatelessWidget {
  const _ProfileRow({required this.profile, required this.onTap});
  final NearbyProfile profile;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label:
        '${profile.name}, ${profile.occupation}, ${AppLocalizations.of(context)!.sharedInterests(profile.sharedInterestCount)}',
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(context.nbRadii.md),
      child: Row(
        children: [
          NbAvatar(
            initials: profile.initials,
            size: 48,
            semanticLabel: profile.name,
            hasStory: profile.hasActiveStory,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(profile.name, style: context.nbText.title),
                Text(
                  '@${profile.username}',
                  style: context.nbText.body.copyWith(
                    color: context.nbColors.textSecondary,
                  ),
                ),
                Text(
                  profile.occupation,
                  style: context.nbText.caption.copyWith(
                    color: context.nbColors.textTertiary,
                  ),
                ),
              ],
            ),
          ),
          NbButton(
            label: profile.isFollowing
                ? AppLocalizations.of(context)!.following
                : AppLocalizations.of(context)!.follow,
            variant: profile.isFollowing
                ? NbButtonVariant.secondary
                : NbButtonVariant.compact,
            expand: false,
            onPressed: () {},
          ),
        ],
      ),
    ),
  );
}

class AvailabilitySheet extends ConsumerWidget {
  const AvailabilitySheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(discoveryControllerProvider);
    final notifier = ref.read(discoveryControllerProvider.notifier);
    final strings = AppLocalizations.of(context)!;
    return SingleChildScrollView(
      padding: const EdgeInsetsDirectional.fromSTEB(20, 12, 20, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SheetHandle(),
          const SizedBox(height: 20),
          Text(strings.availabilityTitle, style: context.nbText.h3),
          const SizedBox(height: 12),
          _AvailabilityOption(
            mode: AvailabilityMode.available,
            title: strings.available,
            description: strings.availableDescription,
            selected: state.availability == AvailabilityMode.available,
            onTap: () => notifier.setAvailability(AvailabilityMode.available),
          ),
          _AvailabilityOption(
            mode: AvailabilityMode.invisible,
            title: strings.invisible,
            description: strings.invisibleDescription,
            selected: state.availability == AvailabilityMode.invisible,
            onTap: () => notifier.setAvailability(AvailabilityMode.invisible),
          ),
          _AvailabilityOption(
            mode: AvailabilityMode.paused,
            title: strings.paused,
            description: strings.pausedDescription,
            selected: state.availability == AvailabilityMode.paused,
            onTap: () => notifier.setAvailability(
              AvailabilityMode.paused,
              pauseUntil: DateTime.now().add(const Duration(hours: 1)),
            ),
          ),
          if (state.availability == AvailabilityMode.paused) ...[
            const SizedBox(height: 8),
            Text(strings.pauseFor, style: context.nbText.caption),
            Wrap(
              spacing: 8,
              children: [
                for (final duration in [
                  ('15 min', const Duration(minutes: 15)),
                  ('1 hour', const Duration(hours: 1)),
                  ('4 hours', const Duration(hours: 4)),
                ])
                  NbChip(
                    label: duration.$1,
                    selected: false,
                    onTap: () => notifier.setAvailability(
                      AvailabilityMode.paused,
                      pauseUntil: DateTime.now().add(duration.$2),
                    ),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 16),
          Text(
            strings.othersSeeNearby,
            style: context.nbText.body.copyWith(
              color: context.nbColors.textSecondary,
            ),
          ),
          if (state.availability != AvailabilityMode.available) ...[
            const SizedBox(height: 20),
            NbButton(
              label: strings.goAvailable,
              variant: NbButtonVariant.accent,
              onPressed: () =>
                  notifier.setAvailability(AvailabilityMode.available),
            ),
          ],
        ],
      ),
    );
  }
}

class _AvailabilityOption extends StatelessWidget {
  const _AvailabilityOption({
    required this.mode,
    required this.title,
    required this.description,
    required this.selected,
    required this.onTap,
  });

  final AvailabilityMode mode;
  final String title;
  final String description;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    inMutuallyExclusiveGroup: true,
    selected: selected,
    button: true,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(context.nbRadii.lg),
      child: Container(
        width: double.infinity,
        margin: const EdgeInsetsDirectional.only(bottom: 8),
        padding: const EdgeInsetsDirectional.all(16),
        decoration: BoxDecoration(
          color: context.nbColors.surface2,
          borderRadius: BorderRadius.circular(context.nbRadii.lg),
          border: selected
              ? Border.all(color: context.nbColors.accent, width: 1.5)
              : null,
        ),
        child: Row(
          children: [
            Icon(
              mode == AvailabilityMode.available
                  ? Icons.circle
                  : mode == AvailabilityMode.invisible
                  ? Icons.visibility_off
                  : Icons.pause_circle_outline,
              color: mode == AvailabilityMode.available
                  ? context.nbColors.accent
                  : context.nbColors.textSecondary,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: context.nbText.title),
                  Text(
                    description,
                    style: context.nbText.body.copyWith(
                      color: context.nbColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            if (selected)
              Icon(Icons.check_circle, color: context.nbColors.accent),
          ],
        ),
      ),
    ),
  );
}

class PrivacyExplainerSheet extends StatelessWidget {
  const PrivacyExplainerSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(20, 12, 20, 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SheetHandle(),
          const SizedBox(height: 20),
          Text(strings.howNearbyWorks, style: context.nbText.h3),
          const SizedBox(height: 16),
          _PrivacyPoint(
            title: strings.onlyAvailableTitle,
            body: strings.onlyAvailableBody,
          ),
          _PrivacyPoint(
            title: strings.neverYourLocationTitle,
            body: strings.neverYourLocationBody,
          ),
          _PrivacyPoint(
            title: strings.inControlTitle,
            body: strings.inControlBody,
          ),
          _PrivacyPoint(title: strings.noTrailTitle, body: strings.noTrailBody),
        ],
      ),
    );
  }
}

class _PrivacyPoint extends StatelessWidget {
  const _PrivacyPoint({required this.title, required this.body});
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsetsDirectional.only(bottom: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: context.nbText.bodyStrong),
        const SizedBox(height: 4),
        Text(
          body,
          style: context.nbText.body.copyWith(
            color: context.nbColors.textSecondary,
          ),
        ),
      ],
    ),
  );
}

class _LocationDeniedState extends StatelessWidget {
  const _LocationDeniedState({required this.onOpenSettings});
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    return NbEmptyState(
      title: strings.locationOff,
      message: strings.locationOffBody,
      icon: Icons.location_off_outlined,
      action: NbButton(label: strings.openSettings, onPressed: onOpenSettings),
    );
  }
}

class _UnavailableCanvas extends StatelessWidget {
  const _UnavailableCanvas({required this.state, required this.onGoAvailable});
  final DiscoveryState state;
  final VoidCallback onGoAvailable;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    return Center(
      child: Padding(
        padding: const EdgeInsetsDirectional.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _SelfAvatar(availability: state.availability),
            const SizedBox(height: 20),
            Text(
              state.availability == AvailabilityMode.invisible
                  ? strings.invisibleBody
                  : AppLocalizations.of(context)!.pausedResumeBody,
              textAlign: TextAlign.center,
              style: context.nbText.body.copyWith(
                color: context.nbColors.textSecondary,
              ),
            ),
            const SizedBox(height: 16),
            NbButton(
              label: state.availability == AvailabilityMode.paused
                  ? strings.resumeNow
                  : strings.goAvailable,
              variant: NbButtonVariant.accent,
              onPressed: onGoAvailable,
            ),
          ],
        ),
      ),
    );
  }
}

class _NoPeopleState extends StatelessWidget {
  const _NoPeopleState({required this.onRecent});
  final VoidCallback onRecent;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    return Center(
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(32, 24, 32, 96),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _SelfAvatar(availability: AvailabilityMode.available),
            const SizedBox(height: 28),
            Text(
              strings.noOneNearby,
              style: context.nbText.h3,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              strings.noOneNearbyBody,
              style: context.nbText.body.copyWith(
                color: context.nbColors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            NbButton(
              label: strings.recentlyNearby,
              variant: NbButtonVariant.secondary,
              onPressed: onRecent,
            ),
          ],
        ),
      ),
    );
  }
}

class _SheetHandle extends StatelessWidget {
  const _SheetHandle();

  @override
  Widget build(BuildContext context) => Center(
    child: Container(
      width: 36,
      height: 4,
      decoration: BoxDecoration(
        color: context.nbColors.borderStrong,
        borderRadius: BorderRadius.circular(2),
      ),
    ),
  );
}
