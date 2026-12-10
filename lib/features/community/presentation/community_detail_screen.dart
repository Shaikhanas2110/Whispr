import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../post/data/post_service.dart';
import '../../post/domain/post_model.dart';
import '../../post/presentation/post_card.dart';
import '../data/community_service.dart';
import '../../../app/constants.dart';

class NewPalette {
  static bool isDark = true;
  static void sync(BuildContext context) {
    isDark = Theme.of(context).brightness == Brightness.dark;
  }

  static Color get primary => const Color(0xFF1C1C1F);
  static Color get background => const Color(0xFFFFFFFF);
  static Color get white => const Color(0xFF1C1C1F);
  static Color get surfaceMuted => const Color(0xFF6B7280);

  static Color get cardBg => const Color(0xFFFFFFFF);
  static Color get border => const Color(0xFFE5E7EB);
  static Color get primarySoft => const Color(0xFFF3F4F6);
  static Color get textMuted => const Color(0xFF9CA3AF);
}

class CommunityDetailScreen extends ConsumerWidget {
  final String communityId;
  const CommunityDetailScreen({super.key, required this.communityId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    NewPalette.sync(context);
    final postsAsync = ref.watch(communityPostsStreamProvider(communityId));
    final joinedAsync = ref.watch(joinedCommunitiesProvider);
    final communitiesAsync = ref.watch(communitiesStreamProvider);

    final normalizedTargetId = communityId.trim().toLowerCase();
    final isJoined = joinedAsync.valueOrNull?.any(
          (id) => id.trim().toLowerCase() == normalizedTargetId,
        ) ??
        false;

    final Map<String, dynamic> meta = communitiesAsync.maybeWhen(
      data: (list) => list.firstWhere(
        (c) => (c['id'] as String).trim().toLowerCase() == normalizedTargetId,
        orElse: () => {'name': communityId, 'icon': '🫧', 'color': 0xFF1C1C1F},
      ),
      orElse: () => AppConstants.defaultCommunities.firstWhere(
        (c) => (c['id'] as String).trim().toLowerCase() == normalizedTargetId,
        orElse: () => {'name': communityId, 'icon': '🫧', 'color': 0xFF1C1C1F},
      ),
    );

    return Scaffold(
      backgroundColor: NewPalette.background,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics()),
        slivers: [
          SliverAppBar(
            pinned: true,
            backgroundColor: NewPalette.background,
            elevation: 0,
            iconTheme: IconThemeData(color: NewPalette.white),
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(1),
              child: Container(height: 1, color: NewPalette.border),
            ),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 16, top: 12, bottom: 12),
                child: GestureDetector(
                  onTap: () async {
                    final service = ref.read(communityServiceProvider);
                    if (isJoined) {
                      await service.leaveCommunity(communityId);
                    } else {
                      await service.joinCommunity(communityId);
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: isJoined
                          ? NewPalette.primarySoft
                          : NewPalette.primary,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color:
                            isJoined ? NewPalette.border : Colors.transparent,
                        width: 1,
                      ),
                    ),
                    child: Text(
                      isJoined ? 'Joined' : 'Join',
                      style: TextStyle(
                        fontFamily: 'Nunito',
                        color: isJoined ? NewPalette.white : Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
              ),
            ],
            title: Text(
              meta['name'] as String? ?? communityId,
              style: TextStyle(
                fontFamily: 'Nunito',
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: NewPalette.white,
              ),
            ),
          ),

          // Community Info Banner Box
          SliverToBoxAdapter(
            child: Container(
              margin: const EdgeInsets.fromLTRB(16, 14, 16, 8),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: NewPalette.background,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: NewPalette.border),
              ),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: NewPalette.primarySoft,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: NewPalette.border),
                    ),
                    child: Center(
                      child: Text(
                        meta['icon'] as String? ?? '🫧',
                        style: const TextStyle(fontSize: 24),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          meta['name'] as String? ?? communityId,
                          style: TextStyle(
                            fontFamily: 'Nunito',
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: NewPalette.white,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'c/${communityId.toLowerCase().replaceAll(' ', '')}',
                          style: TextStyle(
                            fontFamily: 'Nunito',
                            fontSize: 12,
                            color: NewPalette.surfaceMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          postsAsync.when(
            loading: () => SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: NewPalette.primary,
                ),
              ),
            ),
            error: (err, _) => SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: Text(
                  'Error: $err',
                  style: const TextStyle(
                      color: Colors.redAccent, fontFamily: 'Nunito'),
                ),
              ),
            ),
            data: (posts) => posts.isEmpty
                ? SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text('🫧', style: TextStyle(fontSize: 36)),
                          const SizedBox(height: 12),
                          Text(
                            'Be the first to share here!',
                            style: TextStyle(
                              fontFamily: 'Nunito',
                              color: NewPalette.surfaceMuted,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : SliverPadding(
                    padding: const EdgeInsets.only(top: 4, bottom: 100),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (ctx, i) => PostCard(post: posts[i], index: i),
                        childCount: posts.length,
                      ),
                    ),
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/create?communityId=$communityId'),
        backgroundColor: NewPalette.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        icon: const Icon(Icons.edit_rounded, color: Colors.white, size: 18),
        label: const Text('Post here',
            style: TextStyle(
              fontFamily: 'Nunito',
              fontWeight: FontWeight.w600,
            )),
      ),
    );
  }
}

final communityPostsStreamProvider =
    StreamProvider.family<List<WPost>, String>((ref, id) {
  return Stream.periodic(const Duration(seconds: 4))
      .asyncMap((_) => ref.read(postServiceProvider).fetchCommunityPosts(id));
});
