import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/nb_theme.dart';
import '../../../core/widgets/nb_components.dart';

class FeedPage extends StatelessWidget {
  const FeedPage({super.key});

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: strings.searchLabel,
          onPressed: () => context.push('/search'),
          icon: const Icon(Icons.search),
        ),
        title: Text(strings.feedTab),
        actions: [
          IconButton(
            tooltip: strings.messagesLabel,
            onPressed: () => context.push('/messages'),
            icon: const Icon(Icons.chat_bubble_outline),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 96),
        children: [
          NbBanner(
            message: strings.mockFeedNotice,
            variant: NbBannerVariant.info,
          ),
          const SizedBox(height: 12),
          for (final post in _samplePosts) ...[
            _FeedPost(post: post),
            const SizedBox(height: 20),
          ],
        ],
      ),
    );
  }
}

class _FeedPostData {
  const _FeedPostData({
    required this.username,
    required this.name,
    required this.initials,
    required this.occupation,
    required this.caption,
    required this.likes,
    required this.paletteIndex,
  });

  final String username;
  final String name;
  final String initials;
  final String occupation;
  final String caption;
  final int likes;
  final int paletteIndex;
}

const _samplePosts = [
  _FeedPostData(
    username: 'maya.rahman',
    name: 'Maya Rahman',
    initials: 'MR',
    occupation: 'Designer',
    caption: 'A slow morning, a good coffee, and a fresh sketchbook.',
    likes: 24,
    paletteIndex: 0,
  ),
  _FeedPostData(
    username: 'samir.h',
    name: 'Samir Hasan',
    initials: 'SH',
    occupation: 'Engineer',
    caption: 'Made time for a run before the day got busy.',
    likes: 18,
    paletteIndex: 1,
  ),
  _FeedPostData(
    username: 'nora.creates',
    name: 'Nora Ali',
    initials: 'NA',
    occupation: 'Artist',
    caption: 'Collecting little bits of inspiration everywhere.',
    likes: 31,
    paletteIndex: 2,
  ),
];

class _FeedPost extends StatefulWidget {
  const _FeedPost({required this.post});

  final _FeedPostData post;

  @override
  State<_FeedPost> createState() => _FeedPostState();
}

class _FeedPostState extends State<_FeedPost> {
  late bool _liked = false;
  late bool _following = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.nbColors;
    final post = widget.post;
    final strings = AppLocalizations.of(context)!;
    final mediaColor = switch (post.paletteIndex) {
      0 => colors.accentSubtle,
      1 => colors.info.withValues(alpha: 0.16),
      _ => colors.success.withValues(alpha: 0.16),
    };
    return Container(
      decoration: BoxDecoration(
        color: colors.surface1,
        border: Border.all(color: colors.borderSubtle),
        borderRadius: BorderRadius.circular(context.nbRadii.lg),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(12, 12, 8, 12),
            child: Row(
              children: [
                GestureDetector(
                  onTap: () => context.push('/u/${post.username}'),
                  child: NbAvatar(
                    initials: post.initials,
                    size: 40,
                    semanticLabel: post.name,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: GestureDetector(
                    onTap: () => context.push('/u/${post.username}'),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(post.name, style: context.nbText.bodyStrong),
                        Text(
                          '@${post.username}',
                          style: context.nbText.caption.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (!_following)
                  TextButton(
                    onPressed: () => setState(() => _following = true),
                    child: Text(strings.follow),
                  )
                else
                  Text(
                    strings.following,
                    style: context.nbText.caption.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                IconButton(
                  tooltip: strings.moreOptions,
                  onPressed: () => showNbToast(context, strings.samplePostMenu),
                  icon: const Icon(Icons.more_horiz),
                ),
              ],
            ),
          ),
          AspectRatio(
            aspectRatio: 4 / 5,
            child: ColoredBox(
              color: colors.surface2,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Align(
                    alignment: AlignmentDirectional.bottomCenter,
                    child: Container(height: 110, color: mediaColor),
                  ),
                  Align(
                    alignment: const Alignment(0.35, -0.15),
                    child: Container(
                      width: 156,
                      height: 156,
                      decoration: BoxDecoration(
                        color: mediaColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                  Align(
                    alignment: AlignmentDirectional.bottomStart,
                    child: Padding(
                      padding: const EdgeInsetsDirectional.all(16),
                      child: Text(
                        strings.samplePhoto,
                        style: context.nbText.caption.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(12, 8, 12, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    IconButton(
                      tooltip: _liked ? strings.unlike : strings.like,
                      onPressed: () => setState(() => _liked = !_liked),
                      icon: Icon(
                        _liked ? Icons.favorite : Icons.favorite_border,
                        color: _liked ? colors.error : colors.textPrimary,
                      ),
                    ),
                    IconButton(
                      tooltip: strings.comments,
                      onPressed: () =>
                          showNbToast(context, strings.commentsPrototypeNotice),
                      icon: const Icon(Icons.mode_comment_outlined),
                    ),
                    IconButton(
                      tooltip: strings.shareProfile,
                      onPressed: () =>
                          showNbToast(context, strings.sharingPrototypeNotice),
                      icon: const Icon(Icons.ios_share_outlined),
                    ),
                  ],
                ),
                Text(
                  strings.likeCount(post.likes + (_liked ? 1 : 0)),
                  style: context.nbText.bodyStrong,
                ),
                const SizedBox(height: 4),
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: '@${post.username} ',
                        style: context.nbText.bodyStrong,
                      ),
                      TextSpan(text: post.caption, style: context.nbText.body),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  post.occupation,
                  style: context.nbText.caption.copyWith(
                    color: colors.textTertiary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
