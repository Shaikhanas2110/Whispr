import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timeago/timeago.dart' as timeago;
import 'package:flutter_animate/flutter_animate.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:giphy_get/giphy_get.dart';
import '../../post/data/post_service.dart';
import '../../post/domain/post_model.dart';
import '../../auth/data/auth_service.dart';
import '../../moderation/presentation/report_sheet.dart';
import '../presentation/post_video_player.dart';
import '../../../shared/widgets/w_avatar.dart';
import '../../../shared/widgets/w_gif_image.dart';
import '../../../app/constants.dart';
import '../../../app/env.dart';
import 'package:share_plus/share_plus.dart';
import 'package:whispr/app/palette.dart';

class PostDetailScreen extends ConsumerStatefulWidget {
  final String postId;
  const PostDetailScreen({super.key, required this.postId});
  @override
  ConsumerState<PostDetailScreen> createState() => _PostDetailScreenState();
}

class _PostDetailScreenState extends ConsumerState<PostDetailScreen> {
  final _commentCtrl = TextEditingController();
  bool _submitting = false;
  String? _replyingToId;
  String? _replyingToPseudonym;
  String? _commentGifUrl;
  bool _isProcessingLike = false;

  final Set<String> _likedComments = {};
  final Map<String, int> _likeCountOverrides = {};

  void _setReply(String commentId, String pseudonym) {
    setState(() {
      _replyingToId = commentId;
      _replyingToPseudonym = pseudonym;
    });
  }

  void _clearReply() {
    setState(() {
      _replyingToId = null;
      _replyingToPseudonym = null;
    });
  }

  Future<void> _pickCommentGif() async {
    if (!AppEnv.hasGiphy) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('GIF search is not configured for this build.'),
        ),
      );
      return;
    }
    final gif = await GiphyGet.getGif(
      context: context,
      apiKey: AppEnv.giphyApiKey,
      lang: GiphyLanguage.english,
      tabColor: NewPalette.primary,
    );
    if (gif != null) {
      // Giphy's animated WebP is several times smaller than the GIF variant.
      // Fall back to the GIF URL for the rare entries without WebP.
      final url = gif.images?.original?.webp ?? gif.images?.original?.url;
      if (!mounted || url == null) return;
      setState(() => _commentGifUrl = url);
    }
  }

  Future<void> _toggleLike(WComment comment) async {
    if (_isProcessingLike) return;

    final alreadyLiked = _likedComments.contains(comment.id);
    setState(() {
      _isProcessingLike = true;
      if (alreadyLiked) {
        _likedComments.remove(comment.id);
        final rawCount =
            (_likeCountOverrides[comment.id] ?? comment.likeCount) - 1;
        _likeCountOverrides[comment.id] = rawCount.clamp(0, 999999);
      } else {
        _likedComments.add(comment.id);
        _likeCountOverrides[comment.id] =
            (_likeCountOverrides[comment.id] ?? comment.likeCount) + 1;
      }
    });
    try {
      await ref.read(postServiceProvider).likeComment(comment.id);
    } catch (_) {
      setState(() {
        if (alreadyLiked) {
          _likedComments.add(comment.id);
          _likeCountOverrides[comment.id] =
              (_likeCountOverrides[comment.id] ?? comment.likeCount) + 1;
        } else {
          _likedComments.remove(comment.id);
          final rawCount =
              (_likeCountOverrides[comment.id] ?? comment.likeCount) - 1;
          _likeCountOverrides[comment.id] = rawCount.clamp(0, 999999);
        }
      });
    } finally {
      if (mounted) {
        setState(() {
          _isProcessingLike = false;
        });
      }
    }
  }

  Future<void> _submitComment() async {
    final text = _commentCtrl.text.trim();
    if (text.isEmpty && _commentGifUrl == null) return;
    setState(() => _submitting = true);
    try {
      final user = await ref.read(authServiceProvider).signInAnonymously();
      await ref.read(postServiceProvider).addComment(
            author: user,
            postId: widget.postId,
            content: text,
            parentId: _replyingToId,
            gifUrl: _commentGifUrl,
          );
      _commentCtrl.clear();
      setState(() => _commentGifUrl = null);
      _clearReply();
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  void _confirmDeletePost(BuildContext context, WPost post) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: NewPalette.background,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
            side: BorderSide(color: NewPalette.border, width: 1)),
        title: Text('Delete Whisper?',
            style: TextStyle(
                fontFamily: 'Nunito',
                color: NewPalette.white,
                fontWeight: FontWeight.w700)),
        content: Text(
            'This action removes the post permanently from everyone\'s feed views. This cannot be reversed.',
            style: TextStyle(
                fontFamily: 'Nunito',
                color: NewPalette.surfaceMuted,
                fontSize: 13)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Cancel',
                style: TextStyle(
                    fontFamily: 'Nunito',
                    color: NewPalette.surfaceMuted,
                    fontWeight: FontWeight.w600)),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                await ref
                    .read(postServiceProvider)
                    .deletePost(post.id, post.authorId);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: const Text('Post deleted successfully',
                          style: TextStyle(
                              fontFamily: 'Nunito',
                              fontWeight: FontWeight.w600,
                              color: Colors.white)),
                      backgroundColor: NewPalette.primary,
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8)),
                    ),
                  );
                  Navigator.pop(context);
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                        content: Text('Failed to delete post: $e'),
                        backgroundColor: Colors.redAccent),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              elevation: 0,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text('Delete',
                style: TextStyle(
                    fontFamily: 'Nunito',
                    fontWeight: FontWeight.w600,
                    color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _commentCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    NewPalette.sync(context);
    final postAsync = ref.watch(_postDetailProvider(widget.postId));
    final commentsStream = ref.watch(_commentsProvider(widget.postId));
    final currentUserAsync = ref.watch(currentUserProvider);

    return Scaffold(
      backgroundColor: NewPalette.background,
      appBar: AppBar(
        backgroundColor: NewPalette.background,
        elevation: 0,
        iconTheme: IconThemeData(color: NewPalette.white),
        title: Text('Post',
            style: TextStyle(
                fontFamily: 'Nunito',
                fontWeight: FontWeight.w700,
                color: NewPalette.white)),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: NewPalette.border),
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.share_outlined, color: NewPalette.white, size: 20),
            onPressed: () async {
              final post = ref.read(_postDetailProvider(widget.postId)).value;
              if (post != null) {
                final url = 'https://undertone.app/post/${post.id}';
                final preview = post.content.length > 100
                    ? '${post.content.substring(0, 100)}…'
                    : post.content;
                await SharePlus.instance.share(ShareParams(
                    text: '$preview\n\n$url',
                    subject: 'Check this out on Undertone'));
              }
            },
          ),
          postAsync.maybeWhen(
            data: (post) {
              if (post == null) return const SizedBox.shrink();
              final currentUserId = currentUserAsync.value?.uid;
              if (currentUserId == post.authorId) {
                return IconButton(
                  icon: const Icon(Icons.delete_outline_rounded,
                      color: Colors.redAccent, size: 20),
                  onPressed: () => _confirmDeletePost(context, post),
                );
              }
              return IconButton(
                icon: Icon(Icons.flag_outlined,
                    color: NewPalette.surfaceMuted, size: 20),
                onPressed: () => showReportSheet(context, widget.postId),
              );
            },
            orElse: () => IconButton(
              icon: Icon(Icons.flag_outlined,
                  color: NewPalette.surfaceMuted, size: 20),
              onPressed: () => showReportSheet(context, widget.postId),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(
                  child: postAsync.when(
                    loading: () => Padding(
                      padding: const EdgeInsets.all(32),
                      child: Center(
                          child: CircularProgressIndicator(
                              color: NewPalette.primary)),
                    ),
                    error: (e, _) => Center(
                        child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Text('Error: $e',
                                style:
                                    const TextStyle(color: Colors.redAccent)))),
                    data: (post) => (post == null)
                        ? Center(
                            child: Padding(
                                padding: const EdgeInsets.all(32),
                                child: Text('Post not found',
                                    style: TextStyle(color: NewPalette.white))))
                        : _PostDetailBody(post: post),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Container(
                    color: NewPalette.background,
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                    child: Row(
                      children: [
                        Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: NewPalette.primarySoft,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: NewPalette.border),
                          ),
                          child: Icon(Icons.chat_bubble_outline_rounded,
                              size: 14, color: NewPalette.white),
                        ),
                        const SizedBox(width: 10),
                        commentsStream.when(
                          loading: () => Text('Comments',
                              style: TextStyle(
                                  fontFamily: 'Nunito',
                                  fontWeight: FontWeight.w700,
                                  color: NewPalette.white)),
                          error: (_, __) => Text('Comments',
                              style: TextStyle(
                                  fontFamily: 'Nunito',
                                  fontWeight: FontWeight.w700,
                                  color: NewPalette.white)),
                          data: (c) => Text(
                            '${c.length} Total Comments',
                            style: TextStyle(
                                fontFamily: 'Nunito',
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                                color: NewPalette.white),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                    child: Container(height: 1, color: NewPalette.border)),
                commentsStream.when(
                  loading: () => SliverToBoxAdapter(
                      child: Padding(
                          padding: const EdgeInsets.all(32),
                          child: Center(
                              child: CircularProgressIndicator(
                                  color: NewPalette.primary)))),
                  error: (e, _) => SliverToBoxAdapter(
                      child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Text('Error: $e',
                              style:
                                  const TextStyle(color: Colors.redAccent)))),
                  data: (rawComments) {
                    final comments = List<WComment>.from(rawComments);

                    final parentToChildrenMap = <String, List<WComment>>{};
                    final topLevel = <WComment>[];

                    for (final c in comments) {
                      if (c.parentId == null || c.parentId!.isEmpty) {
                        topLevel.add(c);
                      } else {
                        parentToChildrenMap
                            .putIfAbsent(c.parentId!, () => [])
                            .add(c);
                      }
                    }

                    topLevel.sort((a, b) => b.createdAt.compareTo(a.createdAt));
                    for (final key in parentToChildrenMap.keys) {
                      parentToChildrenMap[key]!
                          .sort((a, b) => a.createdAt.compareTo(b.createdAt));
                    }

                    final flatList = <_FlatCommentItem>[];

                    void addSubTree(
                        String parentId, int rootIndex, int currentDepth) {
                      final directReplies = parentToChildrenMap[parentId] ?? [];
                      for (final reply in directReplies) {
                        flatList.add(_FlatCommentItem(
                          comment: reply,
                          isReply: true,
                          rootIndex: rootIndex,
                          indentationLevel: currentDepth,
                        ));
                        addSubTree(reply.id, rootIndex, currentDepth + 1);
                      }
                    }

                    for (int i = 0; i < topLevel.length; i++) {
                      final topComment = topLevel[i];
                      flatList.add(_FlatCommentItem(
                          comment: topComment, isReply: false, rootIndex: i));
                      addSubTree(topComment.id, i, 1);
                    }

                    if (flatList.isEmpty) {
                      return const SliverToBoxAdapter(
                          child: _EmptyCommentsPlaceholder());
                    }

                    return SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (ctx, index) {
                          final item = flatList[index];
                          final isLiked =
                              _likedComments.contains(item.comment.id);
                          final displayCount =
                              _likeCountOverrides[item.comment.id] ??
                                  item.comment.likeCount;
                          return _RenderedCommentNode(
                            item: item,
                            isLiked: isLiked,
                            displayLikeCount: displayCount,
                            onReply: (id, p) => _setReply(id, p),
                            onLike: () => _toggleLike(item.comment),
                          );
                        },
                        childCount: flatList.length,
                      ),
                    );
                  },
                ),
              ],
            ),
          ),

          // Comment input bar
          Container(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
            decoration: BoxDecoration(
              color: NewPalette.background,
              border: Border(top: BorderSide(color: NewPalette.border)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_replyingToPseudonym != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      children: [
                        Icon(Icons.reply_rounded,
                            size: 14, color: NewPalette.white),
                        const SizedBox(width: 4),
                        Text('Replying to $_replyingToPseudonym',
                            style: TextStyle(
                                fontFamily: 'Nunito',
                                fontSize: 12,
                                color: NewPalette.white,
                                fontWeight: FontWeight.w700)),
                        const Spacer(),
                        GestureDetector(
                          onTap: _clearReply,
                          child: Icon(Icons.close_rounded,
                              size: 14, color: NewPalette.surfaceMuted),
                        ),
                      ],
                    ),
                  ),
                if (_commentGifUrl != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Stack(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: WGifImage(
                            imageUrl: _commentGifUrl!,
                            height: 100,
                            width: double.infinity,
                            fit: BoxFit.cover,
                            placeholderColor: NewPalette.primarySoft,
                          ),
                        ),
                        Positioned(
                          top: 4,
                          right: 4,
                          child: GestureDetector(
                            onTap: () => setState(() => _commentGifUrl = null),
                            child: Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Colors.black.withOpacity(0.65)),
                              child: const Icon(Icons.close_rounded,
                                  size: 14, color: Colors.white),
                            ),
                          ),
                        ),
                        Positioned(
                          bottom: 4,
                          left: 6,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.black.withOpacity(0.6),
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(color: Colors.white),
                            ),
                            child: const Text('GIF',
                                style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 9,
                                    fontWeight: FontWeight.w600,
                                    fontFamily: 'Nunito')),
                          ),
                        ),
                      ],
                    ),
                  ),
                Row(
                  children: [
                    GestureDetector(
                      onTap: _pickCommentGif,
                      child: Container(
                        width: 36,
                        height: 36,
                        margin: const EdgeInsets.only(right: 8),
                        decoration: BoxDecoration(
                          color: _commentGifUrl != null
                              ? NewPalette.primarySoft
                              : NewPalette.background,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                              color: _commentGifUrl != null
                                  ? NewPalette.primary
                                  : NewPalette.border),
                        ),
                        child: Center(
                          child: Text('GIF',
                              style: TextStyle(
                                  fontFamily: 'Nunito',
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: NewPalette.white)),
                        ),
                      ),
                    ),
                    Expanded(
                      child: TextField(
                        controller: _commentCtrl,
                        style: TextStyle(fontSize: 14, color: NewPalette.white),
                        decoration: InputDecoration(
                          hintText: _replyingToPseudonym != null
                              ? 'Reply to $_replyingToPseudonym…'
                              : 'Add a comment…',
                          hintStyle: TextStyle(
                              color: NewPalette.surfaceMuted, fontSize: 13),
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 10),
                          isDense: true,
                          filled: true,
                          fillColor: NewPalette.primarySoft,
                          enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                              borderSide: BorderSide(color: NewPalette.border)),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: BorderSide(
                                color: NewPalette.primary, width: 1.2),
                          ),
                        ),
                        maxLength: 300,
                        buildCounter: (_,
                                {required currentLength,
                                required isFocused,
                                maxLength}) =>
                            null,
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: _submitting ? null : _submitComment,
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: NewPalette.primary,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: _submitting
                            ? const Padding(
                                padding: EdgeInsets.all(10),
                                child: CircularProgressIndicator(
                                    strokeWidth: 2, color: Colors.white))
                            : const Icon(Icons.send_rounded,
                                color: Colors.white, size: 16),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PostDetailBody extends StatelessWidget {
  final WPost post;
  const _PostDetailBody({required this.post});

  @override
  Widget build(BuildContext context) {
    NewPalette.sync(context);
    final imageCacheWidth = min(
      1440,
      max(
        320,
        (MediaQuery.sizeOf(context).width *
                MediaQuery.devicePixelRatioOf(context))
            .round(),
      ),
    );
    final isGif = post.isGif || isAnimatedImageUrl(post.imageUrl);

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: NewPalette.background,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: NewPalette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              WAvatar(
                pseudonym: post.authorPseudonym,
                colorIndex: post.authorColorIndex,
                size: 34,
                isPremium: post.authorIsPremium,
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(post.authorPseudonym,
                          style: TextStyle(
                              fontFamily: 'Nunito',
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: NewPalette.white)),
                      if (post.authorIsPremium) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 5, vertical: 1),
                          decoration: BoxDecoration(
                              color: NewPalette.primarySoft,
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(color: NewPalette.border)),
                          child: Text('PRO',
                              style: TextStyle(
                                  fontSize: 8.5,
                                  color: NewPalette.white,
                                  fontWeight: FontWeight.w700)),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'c/${post.communityName.replaceAll(' ', '')} • ${timeago.format(post.createdAt)}',
                    style:
                        TextStyle(fontSize: 11, color: NewPalette.surfaceMuted),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(post.content,
              style: TextStyle(
                  fontSize: 14.5, color: NewPalette.white, height: 1.5)),
          if (post.hasVideo) ...[
            const SizedBox(height: 14),
            PostVideoPlayer(videoUrl: post.videoUrl!, height: 220),
          ],
          if (post.imageUrl != null) ...[
            const SizedBox(height: 14),
            Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: isGif
                      ? WGifImage(
                          imageUrl: post.imageUrl!,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          placeholderColor: NewPalette.primarySoft,
                        )
                      : CachedNetworkImage(
                          imageUrl: post.imageUrl!,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          memCacheWidth: imageCacheWidth,
                          placeholder: (_, __) => Container(
                              height: 200, color: NewPalette.primarySoft),
                          errorWidget: (_, __, ___) => Container(
                            height: 200,
                            color: NewPalette.primarySoft,
                            child: Icon(Icons.broken_image_outlined,
                                color: NewPalette.surfaceMuted),
                          ),
                        ),
                ),
                if (isGif)
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.65),
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: Colors.white),
                      ),
                      child: const Text('GIF',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                              fontFamily: 'Nunito')),
                    ),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 14),
          if (post.reactions.values.any((v) => v > 0)) ...[
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: AppConstants.reactions.entries.map((e) {
                final count = post.reactions[e.key] ?? 0;
                if (count == 0) return const SizedBox.shrink();
                return Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                      color: NewPalette.primarySoft,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: NewPalette.border)),
                  child: Text('${e.value} $count',
                      style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: NewPalette.white)),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
          ],
          Row(
            children: [
              Icon(Icons.chat_bubble_outline_rounded,
                  size: 14, color: NewPalette.surfaceMuted),
              const SizedBox(width: 4),
              Text('${post.commentCount} comments',
                  style: TextStyle(
                      fontFamily: 'Nunito',
                      fontSize: 12,
                      color: NewPalette.surfaceMuted,
                      fontWeight: FontWeight.w600)),
            ],
          ),
        ],
      ),
    );
  }
}

class _FlatCommentItem {
  final WComment comment;
  final bool isReply;
  final int rootIndex;
  final int indentationLevel;

  const _FlatCommentItem({
    required this.comment,
    required this.isReply,
    required this.rootIndex,
    this.indentationLevel = 0,
  });
}

class _RenderedCommentNode extends StatelessWidget {
  final _FlatCommentItem item;
  final void Function(String, String) onReply;
  final bool isLiked;
  final int displayLikeCount;
  final VoidCallback onLike;

  const _RenderedCommentNode({
    required this.item,
    required this.onReply,
    required this.isLiked,
    required this.displayLikeCount,
    required this.onLike,
  });

  @override
  Widget build(BuildContext context) {
    NewPalette.sync(context);
    final comment = item.comment;
    final bool isNestedReply = item.indentationLevel > 0;
    final double leftPaddingOffset = isNestedReply
        ? (20.0 + (item.indentationLevel - 1) * 14.0).clamp(0.0, 56.0)
        : 0.0;
    final double avatarSize = isNestedReply ? 24.0 : 30.0;

    return Padding(
      padding: EdgeInsets.only(
          left: 16.0 + leftPaddingOffset, right: 16.0, top: 8.0, bottom: 6.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              WAvatar(
                pseudonym: comment.authorPseudonym,
                colorIndex: comment.authorColorIndex,
                size: avatarSize,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Text(
                          comment.authorPseudonym,
                          style: TextStyle(
                            fontFamily: 'Nunito',
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: NewPalette.white,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          timeago.format(comment.createdAt, locale: 'en_short'),
                          style: TextStyle(
                            fontFamily: 'Nunito',
                            fontSize: 11,
                            color: NewPalette.surfaceMuted,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    if (comment.content.isNotEmpty)
                      Text(
                        comment.content,
                        style: TextStyle(
                          fontSize: 13,
                          color: NewPalette.white,
                          height: 1.4,
                        ),
                      ),
                    if (comment.gifUrl != null) ...[
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: WGifImage(
                          imageUrl: comment.gifUrl!,
                          width: isNestedReply ? 160 : 180,
                          height: isNestedReply ? 100 : 120,
                          fit: BoxFit.cover,
                          placeholderColor: NewPalette.primarySoft,
                        ),
                      ),
                    ],
                    const SizedBox(height: 6),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        GestureDetector(
                          onTap: () =>
                              onReply(comment.id, comment.authorPseudonym),
                          child: Text(
                            'Reply',
                            style: TextStyle(
                              fontFamily: 'Nunito',
                              fontSize: 11.0,
                              color: NewPalette.surfaceMuted,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        if (displayLikeCount > 0) ...[
                          const SizedBox(width: 14),
                          Text(
                            '$displayLikeCount ${displayLikeCount == 1 ? 'like' : 'likes'}',
                            style: TextStyle(
                              fontFamily: 'Nunito',
                              fontSize: 11.0,
                              color: NewPalette.surfaceMuted,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              GestureDetector(
                onTap: onLike,
                child: Padding(
                  padding: const EdgeInsets.only(left: 8.0, top: 2.0),
                  child: Icon(
                    isLiked
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    size: 15,
                    color: isLiked ? Colors.redAccent : NewPalette.surfaceMuted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          if (!isNestedReply)
            Padding(
              padding: const EdgeInsets.only(left: 40.0, top: 4.0),
              child: Container(height: 0.5, color: NewPalette.border),
            ),
        ],
      ),
    )
        .animate()
        .fadeIn(duration: 180.ms)
        .slideY(begin: 0.02, end: 0, curve: Curves.easeOut);
  }
}

class _EmptyCommentsPlaceholder extends StatelessWidget {
  const _EmptyCommentsPlaceholder();

  @override
  Widget build(BuildContext context) {
    NewPalette.sync(context);
    return Padding(
      padding: const EdgeInsets.all(40),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
                color: NewPalette.primarySoft,
                shape: BoxShape.circle,
                border: Border.all(color: NewPalette.border)),
            child: Icon(Icons.chat_bubble_outline_rounded,
                color: NewPalette.surfaceMuted, size: 24),
          ),
          const SizedBox(height: 14),
          Text('No comments yet',
              style: TextStyle(
                  fontFamily: 'Nunito',
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                  color: NewPalette.white)),
          const SizedBox(height: 4),
          Text('Be the first to reply!',
              style: TextStyle(fontSize: 12.5, color: NewPalette.surfaceMuted)),
        ],
      ),
    );
  }
}

final _postDetailProvider = FutureProvider.family<WPost?, String>((ref, id) {
  return ref.watch(postServiceProvider).fetchPost(id);
});

final _commentsProvider =
    StreamProvider.family<List<WComment>, String>((ref, id) {
  return ref.watch(postServiceProvider).commentsStream(id);
});
