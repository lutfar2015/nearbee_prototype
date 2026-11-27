import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/nb_theme.dart';
import '../../../core/widgets/nb_components.dart';
import '../../auth/domain/app_session.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({this.username, super.key});

  final String? username;

  bool get _isOwnProfile => username == null;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: appSession,
    builder: (context, _) => _buildProfile(context),
  );

  Widget _buildProfile(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final publicProfile = _isOwnProfile
        ? null
        : _samplePublicProfiles[username];
    final name = _isOwnProfile
        ? (appSession.fullName.isEmpty
              ? strings.myProfile
              : appSession.fullName)
        : (publicProfile?.name ?? strings.profileUnavailable);
    final handle = _isOwnProfile
        ? (appSession.username.isEmpty ? 'you' : appSession.username)
        : (publicProfile?.username ?? username ?? '');
    final occupation = _isOwnProfile
        ? appSession.occupation
        : (publicProfile?.occupation ?? '');
    final bio = _isOwnProfile ? appSession.bio : (publicProfile?.bio ?? '');
    final initials = _initials(name);

    return Scaffold(
      appBar: AppBar(
        title: Text(_isOwnProfile ? strings.profileTab : '@$handle'),
        actions: [
          if (_isOwnProfile)
            IconButton(
              tooltip: strings.settingsLabel,
              onPressed: () => context.push('/settings'),
              icon: const Icon(Icons.settings_outlined),
            )
          else
            IconButton(
              tooltip: strings.moreOptions,
              onPressed: () => showNbToast(context, strings.sampleProfileMenu),
              icon: const Icon(Icons.more_horiz),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 96),
        children: [
          Container(
            height: 128,
            decoration: BoxDecoration(
              color: context.nbColors.surface2,
              borderRadius: BorderRadius.circular(context.nbRadii.lg),
            ),
            child: Align(
              alignment: AlignmentDirectional.bottomStart,
              child: Padding(
                padding: const EdgeInsetsDirectional.only(start: 16, bottom: 8),
                child: NbAvatar(
                  initials: initials,
                  size: 96,
                  semanticLabel: name,
                  hasStory: publicProfile?.hasStory ?? false,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(name, style: context.nbText.h2),
          Text(
            '@$handle',
            style: context.nbText.body.copyWith(
              color: context.nbColors.textSecondary,
            ),
          ),
          if (occupation.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(occupation, style: context.nbText.body),
          ],
          if (bio.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(bio, style: context.nbText.body),
          ],
          if (!_isOwnProfile && (publicProfile?.interests.isNotEmpty ?? false))
            Padding(
              padding: const EdgeInsetsDirectional.only(top: 12),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final interest in publicProfile!.interests)
                    NbChip(label: interest),
                ],
              ),
            ),
          const SizedBox(height: 16),
          _ProfileStats(
            posts: _isOwnProfile ? 0 : publicProfile?.posts ?? 0,
            followers: _isOwnProfile ? 0 : publicProfile?.followers ?? 0,
            following: _isOwnProfile ? 0 : publicProfile?.following ?? 0,
          ),
          const SizedBox(height: 16),
          if (_isOwnProfile)
            Row(
              children: [
                Expanded(
                  child: NbButton(
                    label: strings.editProfile,
                    variant: NbButtonVariant.secondary,
                    onPressed: () => context.push('/me/edit'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: NbButton(
                    label: strings.shareProfile,
                    variant: NbButtonVariant.secondary,
                    onPressed: () =>
                        showNbToast(context, strings.sharingPrototypeNotice),
                  ),
                ),
              ],
            )
          else
            Row(
              children: [
                Expanded(
                  child: NbButton(
                    label: strings.follow,
                    onPressed: () =>
                        showNbToast(context, strings.followPrototypeNotice),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: NbButton(
                    label: strings.addFriend,
                    variant: NbButtonVariant.secondary,
                    onPressed: () => showNbToast(
                      context,
                      strings.friendRequestPrototypeNotice,
                    ),
                  ),
                ),
              ],
            ),
          const SizedBox(height: 20),
          Container(height: 1, color: context.nbColors.borderSubtle),
          Padding(
            padding: const EdgeInsetsDirectional.symmetric(vertical: 14),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.grid_on_outlined,
                  size: 18,
                  color: context.nbColors.textPrimary,
                ),
                const SizedBox(width: 8),
                Text(
                  strings.postsTab,
                  style: context.nbText.caption.copyWith(
                    color: context.nbColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
          if (_isOwnProfile)
            SizedBox(
              height: 260,
              child: NbEmptyState(
                title: strings.emptyProfilePosts,
                message: strings.emptyProfilePostsBody,
                icon: Icons.photo_library_outlined,
                action: NbButton(
                  label: strings.createPostAction,
                  onPressed: () =>
                      showNbToast(context, strings.createPostPrototypeNotice),
                ),
              ),
            )
          else
            _PublicPostGrid(username: handle),
        ],
      ),
    );
  }
}

class _ProfileStats extends StatelessWidget {
  const _ProfileStats({
    required this.posts,
    required this.followers,
    required this.following,
  });

  final int posts;
  final int followers;
  final int following;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: [
        _Stat(value: posts, label: strings.postsTab),
        _Stat(value: followers, label: strings.followers),
        _Stat(value: following, label: strings.following),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});

  final int value;
  final String label;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text(
        '$value',
        style: context.nbText.title.copyWith(
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
      Text(
        label,
        style: context.nbText.caption.copyWith(
          color: context.nbColors.textSecondary,
        ),
      ),
    ],
  );
}

class EditProfilePage extends StatefulWidget {
  const EditProfilePage({super.key});

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  late final _name = TextEditingController(text: appSession.fullName);
  late final _bio = TextEditingController(text: appSession.bio);
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _bio.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(
        leading: const BackButton(),
        title: Text(strings.editProfile),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsetsDirectional.all(20),
                children: [
                  NbTextInput(
                    label: strings.fullName,
                    controller: _name,
                    textInputAction: TextInputAction.next,
                  ),
                  const SizedBox(height: 16),
                  NbTextInput(
                    label: strings.bioOptional,
                    hint: strings.bioHint,
                    controller: _bio,
                    maxLines: 3,
                    errorText: _error,
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(20, 12, 20, 16),
              child: NbButton(
                label: strings.saveChanges,
                onPressed: _saving
                    ? null
                    : () async {
                        setState(() {
                          _saving = true;
                          _error = null;
                        });
                        try {
                          await appSession.updateProfile(
                            name: _name.text,
                            bio: _bio.text,
                          );
                          if (context.mounted) context.pop();
                        } catch (_) {
                          if (context.mounted) {
                            setState(
                              () => _error = 'Could not save your profile. Check your connection and try again.',
                            );
                          }
                        } finally {
                          if (mounted) setState(() => _saving = false);
                        }
                      },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PublicPostGrid extends StatelessWidget {
  const _PublicPostGrid({required this.username});

  final String username;

  @override
  Widget build(BuildContext context) => GridView.builder(
    shrinkWrap: true,
    physics: const NeverScrollableScrollPhysics(),
    itemCount: 3,
    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: 3,
      crossAxisSpacing: 2,
      mainAxisSpacing: 2,
    ),
    itemBuilder: (context, index) => ColoredBox(
      color: index.isEven
          ? context.nbColors.surface2
          : context.nbColors.surface3,
      child: Center(
        child: Icon(Icons.image_outlined, color: context.nbColors.textTertiary),
      ),
    ),
  );
}

class _SamplePublicProfile {
  const _SamplePublicProfile({
    required this.name,
    required this.username,
    required this.occupation,
    required this.bio,
    required this.interests,
    required this.posts,
    required this.followers,
    required this.following,
    this.hasStory = false,
  });

  final String name;
  final String username;
  final String occupation;
  final String bio;
  final List<String> interests;
  final int posts;
  final int followers;
  final int following;
  final bool hasStory;
}

const _samplePublicProfiles = <String, _SamplePublicProfile>{
  'maya.rahman': _SamplePublicProfile(
    name: 'Maya Rahman',
    username: 'maya.rahman',
    occupation: 'Designer',
    bio: 'Designing little things that make everyday life better.',
    interests: ['Design', 'Coffee', 'Photography', 'Travel'],
    posts: 12,
    followers: 248,
    following: 186,
    hasStory: true,
  ),
  'samir.h': _SamplePublicProfile(
    name: 'Samir Hasan',
    username: 'samir.h',
    occupation: 'Engineer',
    bio: 'Building useful things and finding time to run.',
    interests: ['Music', 'Technology', 'Running'],
    posts: 8,
    followers: 176,
    following: 142,
  ),
  'nora.creates': _SamplePublicProfile(
    name: 'Nora Ali',
    username: 'nora.creates',
    occupation: 'Artist',
    bio: 'Collecting little bits of inspiration everywhere.',
    interests: ['Art & design', 'Books', 'Nature'],
    posts: 19,
    followers: 392,
    following: 210,
    hasStory: true,
  ),
};

String _initials(String name) {
  final parts = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty);
  return parts.take(2).map((part) => part[0].toUpperCase()).join();
}
