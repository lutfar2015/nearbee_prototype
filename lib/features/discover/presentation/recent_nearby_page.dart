import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/nb_theme.dart';
import '../../../core/widgets/nb_components.dart';
import '../domain/nearby_profile.dart';
import 'discovery_controller.dart';

class RecentNearbyPage extends ConsumerStatefulWidget {
  const RecentNearbyPage({super.key});

  @override
  ConsumerState<RecentNearbyPage> createState() => _RecentNearbyPageState();
}

class _RecentNearbyPageState extends ConsumerState<RecentNearbyPage> {
  late Future<List<RecentProfile>> _recent;

  @override
  void initState() {
    super.initState();
    _recent = ref.read(discoveryControllerProvider.notifier).fetchRecent();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(
        leading: const BackButton(),
        title: Text(strings.recentlyNearby),
        actions: [
          TextButton(
            onPressed: () async {
              await ref
                  .read(discoveryControllerProvider.notifier)
                  .clearRecent();
              if (mounted) setState(() => _recent = Future.value(const []));
            },
            child: Text(
              'Clear',
              style: context.nbText.caption.copyWith(
                color: context.nbColors.error,
              ),
            ),
          ),
        ],
      ),
      body: FutureBuilder<List<RecentProfile>>(
        future: _recent,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: NbSpinner());
          }
          final entries = snapshot.data ?? const <RecentProfile>[];
          if (entries.isEmpty) {
            return NbEmptyState(
              title: strings.emptyRecentTitle,
              message: strings.emptyRecentBody,
            );
          }
          final groups = <String, List<RecentProfile>>{};
          for (final entry in entries) {
            groups.putIfAbsent(entry.dayLabel, () => []).add(entry);
          }
          return ListView(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 96),
            children: [
              for (final group in groups.entries) ...[
                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(0, 16, 0, 8),
                  child: Text(
                    group.key.toUpperCase(),
                    style: context.nbText.overline,
                  ),
                ),
                for (final entry in group.value)
                  _RecentProfileRow(profile: entry.profile),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _RecentProfileRow extends StatelessWidget {
  const _RecentProfileRow({required this.profile});
  final NearbyProfile profile;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsetsDirectional.only(bottom: 12),
    child: Row(
      children: [
        NbAvatar(
          initials: profile.initials,
          size: 48,
          semanticLabel: profile.name,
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
            ],
          ),
        ),
        NbButton(
          label: profile.isFollowing ? 'Following' : 'Follow',
          variant: profile.isFollowing
              ? NbButtonVariant.secondary
              : NbButtonVariant.compact,
          expand: false,
          onPressed: () {},
        ),
      ],
    ),
  );
}
