import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:timeago/timeago.dart' as timeago;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:share_plus/share_plus.dart';
import '../domain/post_model.dart';
import '../data/post_service.dart';
import '../../moderation/presentation/report_sheet.dart';
import '../../../shared/widgets/w_avatar.dart';
import '../../../shared/widgets/hashtag_text.dart';
import '../../../shared/widgets/w_gif_image.dart';
import '../presentation/post_video_player.dart';
import 'package:whispr/app/palette.dart';

class PostCard extends ConsumerStatefulWidget {
  final WPost post;
  final int index;
  final VoidCallback? onTap;

  const PostCard({super.key, required this.post, this.index = 0, this.onTap});

  @override
  ConsumerState<PostCard> createState() => _PostCardState();
}

class _PostCardState extends ConsumerState<PostCard> {
  late WPost _post;
  bool _isLiked = false;
  int _likeCount = 0;
  bool _isProcessingLike = false;

  @override
  void initState() {
    super.initState();
    _post = widget.post;

    try {
      _likeCount = (_post as dynamic).likeCount ?? 0;
    } catch (_) {
      _likeCount = 0;
    }
  }

  @override
  void didUpdateWidget(PostCard old) {
    super.didUpdateWidget(old);
    if (widget.post != old.post) {
      // The framework calls build() right after didUpdateWidget(), so there is
      // no need to schedule another rebuild with setState here.
      _post = widget.post;
      try {
        _likeCount = (_post as dynamic).likeCount ?? 0;
      } catch (_) {}
    }
  }

  Future<void> _toggleLike() async {
    if (_isProcessingLike) return;

    setState(() {
      _isProcessingLike = true;
      if (_isLiked) {
        _isLiked = false;
        _likeCount = max(0, _likeCount - 1);
      } else {
        _isLiked = true;
        _likeCount += 1;
      }
    });

    try {
      await ref.read(postServiceProvider).likePost(_post.id);
    } catch (e) {
      if (mounted) {
        setState(() {
          if (_isLiked) {
            _isLiked = false;
            _likeCount = max(0, _likeCount - 1);
          } else {
            _isLiked = true;
            _likeCount += 1;
          }
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isProcessingLike = false;
        });
      }
    }
  }

  void _showContextMenu(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: NewPalette.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            Container(
              width: 44,
              height: 5,
              decoration: BoxDecoration(
                color: NewPalette.glassBorder,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
            const SizedBox(height: 12),
            _MenuTile(
              emoji: '🔗',
              label: 'Share post',
              onTap: () async {
                Navigator.pop(context);
                final url = 'https://undertone.app/post/${_post.id}';
                final preview = _post.content.length > 100
                    ? '${_post.content.substring(0, 100)}…'
                    : _post.content;
                await SharePlus.instance.share(ShareParams(
                    text: '$preview\n\n$url',
                    subject: 'Check this out on Undertone'));
              },
            ),
            _MenuTile(
              emoji: '🏳️',
              label: 'Report post',
              color: Colors.redAccent,
              onTap: () {
                Navigator.pop(context);
                showReportSheet(context, _post.id);
              },
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    NewPalette.sync(context);
    // Decode images at (roughly) their on-screen size instead of loading full
    // resolution originals for every card in the feed.
    final imageCacheWidth = min(
      1440,
      max(
        320,
        (MediaQuery.sizeOf(context).width *
                MediaQuery.devicePixelRatioOf(context))
            .round(),
      ),
    );
    // Trust the flag, but also fall back to the URL extension so older posts
    // (saved before isGif existed) still animate.
    final isGif = _post.isGif || isAnimatedImageUrl(_post.imageUrl);
    return GestureDetector(
      onTap: widget.onTap ?? () => context.push('/post/${_post.id}'),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: NewPalette.background,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: NewPalette.glassBorder, width: 1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Section: Identity header row
            Row(
              children: [
                WAvatar(
                  pseudonym: _post.authorPseudonym,
                  colorIndex: _post.authorColorIndex,
                  isPremium: _post.authorIsPremium,
                  size: 28,
                ),
                const SizedBox(width: 8),
                Text(
                  'u/${_post.communityName.replaceAll(' ', '')}',
                  style: TextStyle(
                    fontFamily: 'Nunito',
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: NewPalette.white,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  timeago.format(_post.createdAt, locale: 'en_short'),
                  style: TextStyle(
                    fontFamily: 'Nunito',
                    fontSize: 12,
                    color: NewPalette.textMuted,
                  ),
                ),
                const Spacer(),
                IconButton(
                  icon: Icon(Icons.more_horiz_rounded,
                      color: NewPalette.textMuted, size: 20),
                  onPressed: () => _showContextMenu(context),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Content Video Frame
            if (_post.hasVideo)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: PostVideoPlayer(videoUrl: _post.videoUrl!),
              ),

            // Content Image Frame
            if (_post.imageUrl != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: isGif
                          ? WGifImage(
                              imageUrl: _post.imageUrl!,
                              width: double.infinity,
                              fit: BoxFit.cover,
                              placeholderColor: NewPalette.buttonBg,
                            )
                          : CachedNetworkImage(
                              imageUrl: _post.imageUrl!,
                              width: double.infinity,
                              fit: BoxFit.cover,
                              memCacheWidth: imageCacheWidth,
                              placeholder: (_, __) => Container(
                                  height: 180, color: NewPalette.buttonBg),
                              errorWidget: (_, __, ___) => Container(
                                height: 180,
                                color: NewPalette.buttonBg,
                                child: Icon(Icons.broken_image_outlined,
                                    color: NewPalette.textMuted),
                              ),
                            ),
                    ),
                    if (isGif)
                      Positioned(
                        bottom: 8,
                        left: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.6),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: NewPalette.white),
                          ),
                          child: const Text('GIF',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  fontFamily: 'Nunito')),
                        ),
                      ),
                  ],
                ),
              ),

            // Main Body Content Text
            HashtagText(
              text: _post.content,
              maxLines: 4,
            ),
            const SizedBox(height: 16),

            // Tray bar layout styled cleanly with thin borders
            Row(
              children: [
                GestureDetector(
                  onTap: _toggleLike,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    height: 32,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: _isLiked ? NewPalette.white : NewPalette.buttonBg,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: NewPalette.glassBorder,
                        width: 1,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          _isLiked
                              ? Icons.favorite_rounded
                              : Icons.favorite_border_rounded,
                          size: 15,
                          color: _isLiked ? Colors.white : NewPalette.white,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '$_likeCount',
                          style: TextStyle(
                            fontFamily: 'Nunito',
                            fontSize: 12,
                            color: _isLiked ? Colors.white : NewPalette.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap:
                      widget.onTap ?? () => context.push('/post/${_post.id}'),
                  child: Container(
                    height: 32,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: NewPalette.buttonBg,
                      borderRadius: BorderRadius.circular(8),
                      border:
                          Border.all(color: NewPalette.glassBorder, width: 1),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.chat_bubble_outline_rounded,
                            size: 15, color: NewPalette.white),
                        const SizedBox(width: 6),
                        Text(
                          '${_post.commentCount}',
                          style: TextStyle(
                            fontFamily: 'Nunito',
                            fontSize: 12,
                            color: NewPalette.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const Spacer(),
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: NewPalette.buttonBg,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: NewPalette.glassBorder, width: 1),
                  ),
                  child: Icon(Icons.emoji_events_outlined,
                      size: 16, color: NewPalette.white),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: () async {
                    final url = 'https://undertone.app/post/${_post.id}';
                    await SharePlus.instance
                        .share(ShareParams(text: '${_post.content}\n\n$url'));
                  },
                  child: Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: NewPalette.buttonBg,
                      borderRadius: BorderRadius.circular(8),
                      border:
                          Border.all(color: NewPalette.glassBorder, width: 1),
                    ),
                    child: Icon(Icons.ios_share_rounded,
                        size: 15, color: NewPalette.white),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MenuTile extends StatelessWidget {
  final String emoji;
  final String label;
  final VoidCallback onTap;
  final Color? color;
  const _MenuTile(
      {required this.emoji,
      required this.label,
      required this.onTap,
      this.color});

  @override
  Widget build(BuildContext context) {
    NewPalette.sync(context);
    final col = color ?? NewPalette.white;
    return ListTile(
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: col.withOpacity(0.08),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Center(child: Text(emoji, style: const TextStyle(fontSize: 18))),
      ),
      title: Text(
        label,
        style: TextStyle(
            fontFamily: 'Nunito',
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: col),
      ),
      onTap: onTap,
    );
  }
}
