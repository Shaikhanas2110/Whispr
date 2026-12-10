import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:go_router/go_router.dart';
import '../../post/data/post_service.dart';
import '../../post/domain/post_model.dart';
import 'sparks_card.dart';
import '../data/sparks_video_cache.dart';

class ReelsPalette {
  static bool isDark = true;
  static void sync(BuildContext context) {
    isDark = Theme.of(context).brightness == Brightness.dark;
  }

  static Color get primary => const Color(0xFF1C1C1F);
  static Color get background => const Color(0xFF000000);
  static Color get white => const Color(0xFFFFFFFF);
  static Color get surfaceMuted => const Color(0xFF6B7280);
  static Color get border => const Color(0xFF27272A);
  static Color get primarySoft => const Color(0xFF18181B);
  static Color get textMuted => const Color(0xFFA1A1AA);
}

class ReelsState {
  final List<WPost> posts;
  final bool isLoading;
  final bool isLoadingMore;
  final bool hasMore;
  final DocumentSnapshot? lastDoc;
  final String? error;

  const ReelsState({
    this.posts = const [],
    this.isLoading = true,
    this.isLoadingMore = false,
    this.hasMore = true,
    this.lastDoc,
    this.error,
  });

  ReelsState copyWith({
    List<WPost>? posts,
    bool? isLoading,
    bool? isLoadingMore,
    bool? hasMore,
    DocumentSnapshot? lastDoc,
    String? error,
    bool clearError = false,
  }) =>
      ReelsState(
        posts: posts ?? this.posts,
        isLoading: isLoading ?? this.isLoading,
        isLoadingMore: isLoadingMore ?? this.isLoadingMore,
        hasMore: hasMore ?? this.hasMore,
        lastDoc: lastDoc ?? this.lastDoc,
        error: clearError ? null : (error ?? this.error),
      );
}

class ReelsNotifier extends StateNotifier<ReelsState> {
  final PostService _service;
  StreamSubscription<List<WPost>>? _sub;

  List<WPost> _extraPosts = [];

  ReelsNotifier(this._service) : super(const ReelsState()) {
    _subscribe();
  }

  void _subscribe() {
    state = state.copyWith(isLoading: true, clearError: true);
    _sub?.cancel();
    _sub = _service.streamVideoPosts().listen(
      (livePosts) {
        final posts = [...livePosts, ..._extraPosts];
        state = state.copyWith(
          posts: posts,
          isLoading: false,
          hasMore: true,
          clearError: true,
        );
      },
      onError: (e, st) {
        debugPrint('REELS LOAD ERROR: $e');
        if (st is StackTrace) debugPrintStack(stackTrace: st);
        state = state.copyWith(
          isLoading: false,
          hasMore: false,
          error: e.toString(),
        );
      },
    );
  }

  Future<void> loadMore() async {
    if (state.isLoadingMore || !state.hasMore || state.posts.isEmpty) return;
    state = state.copyWith(isLoadingMore: true);
    try {
      final page = await _service.fetchVideoPosts(lastDoc: state.lastDoc);
      final more = page.posts.where((p) => p.hasVideo).toList();
      _extraPosts = [..._extraPosts, ...more];
      state = state.copyWith(
        posts: [...state.posts, ...more],
        isLoadingMore: false,
        hasMore: page.posts.isNotEmpty,
        lastDoc: page.lastDoc ?? state.lastDoc,
      );
    } catch (e) {
      debugPrint('REELS LOAD MORE ERROR: $e');
      state = state.copyWith(isLoadingMore: false);
    }
  }

  Future<void> refresh() async {
    _extraPosts = [];
    state = const ReelsState();
    _subscribe();
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}

final reelsProvider =
    StateNotifierProvider.autoDispose<ReelsNotifier, ReelsState>((ref) {
  return ReelsNotifier(ref.read(postServiceProvider));
});

class ReelsScreen extends ConsumerStatefulWidget {
  const ReelsScreen({super.key});

  @override
  ConsumerState<ReelsScreen> createState() => _ReelsScreenState();
}

class _ReelsScreenState extends ConsumerState<ReelsScreen> {
  final _pageCtrl = PageController();
  int _currentPage = 0;

  final ReelVideoCache _videoCache = ReelVideoCache();

  static const int _preloadAhead = 2;
  static const int _keepBehind = 1;

  String? _lastPreloadedPostsSignature;

  @override
  void dispose() {
    _pageCtrl.dispose();
    _videoCache.disposeAll();
    super.dispose();
  }

  void _onPageChanged(int index, List<WPost> posts) {
    setState(() => _currentPage = index);
    if (index >= posts.length - 2) {
      ref.read(reelsProvider.notifier).loadMore();
    }
    _updatePreloadWindow(index, posts);
  }

  void _updatePreloadWindow(int index, List<WPost> posts) {
    if (posts.isEmpty) return;

    final keepIds = <String>{};
    for (var i = index - _keepBehind; i <= index + _preloadAhead; i++) {
      if (i < 0 || i >= posts.length) continue;
      keepIds.add(posts[i].id);
      if (i >= index) {
        _videoCache.preload(posts[i]);
      }
    }
    _videoCache.disposeExcept(keepIds);
  }

  @override
  Widget build(BuildContext context) {
    ReelsPalette.sync(context);
    final state = ref.watch(reelsProvider);

    final signature = state.posts.map((p) => p.id).join(',');
    if (signature != _lastPreloadedPostsSignature) {
      _lastPreloadedPostsSignature = signature;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _updatePreloadWindow(_currentPage, state.posts);
      });
    }

    return Semantics(
      label: "SparksScreen",
      child: Scaffold(
        backgroundColor: ReelsPalette.background,
        body: Stack(
          children: [
            if (state.isLoading)
              const Center(
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            else if (state.error != null)
              _ReelsErrorState(
                message: state.error!,
                onRetry: () => ref.read(reelsProvider.notifier).refresh(),
              )
            else if (state.posts.isEmpty)
              const _EmptyReels()
            else
              RefreshIndicator(
                color: Colors.white,
                backgroundColor: ReelsPalette.primarySoft,
                onRefresh: () => ref.read(reelsProvider.notifier).refresh(),
                child: PageView.builder(
                  controller: _pageCtrl,
                  scrollDirection: Axis.vertical,
                  itemCount: state.posts.length,
                  onPageChanged: (i) => _onPageChanged(i, state.posts),
                  itemBuilder: (ctx, i) {
                    final post = state.posts[i];
                    return ReelCard(
                      key: ValueKey(post.id),
                      post: post,
                      isActive: i == _currentPage,
                      cache: _videoCache,
                    );
                  },
                ),
              ),

            // Top Bar
            SafeArea(
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(
                  children: [
                    Semantics(
                      label: "BackButton",
                      child: GestureDetector(
                        onTap: () => context.pop(),
                        child: Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.55),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                                color: Colors.white.withOpacity(0.18)),
                          ),
                          child: const Icon(Icons.arrow_back_rounded,
                              color: Colors.white, size: 18),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Text(
                      'Sparks',
                      style: TextStyle(
                        fontFamily: 'Nunito',
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReelsErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ReelsErrorState({required this.message, required this.onRetry});

  bool get _looksLikeMissingIndex =>
      message.toLowerCase().contains('failed-precondition') ||
      message.toLowerCase().contains('requires an index');

  @override
  Widget build(BuildContext context) {
    ReelsPalette.sync(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Semantics(
          label: "SparksErrorState",
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: Colors.redAccent.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.redAccent.withOpacity(0.3)),
                ),
                child: const Icon(Icons.error_outline_rounded,
                    color: Colors.redAccent, size: 28),
              ),
              const SizedBox(height: 16),
              Text(
                _looksLikeMissingIndex
                    ? 'Firestore needs an index for this query'
                    : 'Could not load reels',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'Nunito',
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _looksLikeMissingIndex
                    ? 'Open the debug console — Firestore prints a direct link to auto-create the missing index (status + hasVideo + createdAt).'
                    : message,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12.5, color: ReelsPalette.textMuted),
              ),
              const SizedBox(height: 20),
              Semantics(
                label: "RetryButton",
                child: GestureDetector(
                  onTap: onRetry,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 18, vertical: 10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      'Retry',
                      style: TextStyle(
                        fontFamily: 'Nunito',
                        fontWeight: FontWeight.w700,
                        color: Colors.black,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyReels extends StatelessWidget {
  const _EmptyReels();

  @override
  Widget build(BuildContext context) {
    ReelsPalette.sync(context);
    return Center(
      child: Semantics(
        label: "EmptySparksState",
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: ReelsPalette.primarySoft,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: ReelsPalette.border),
              ),
              child: const Icon(Icons.videocam_off_outlined,
                  size: 28, color: Colors.white70),
            ),
            const SizedBox(height: 16),
            const Text(
              'No sparks yet',
              style: TextStyle(
                fontFamily: 'Nunito',
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Post a video to start the feed!',
              style: TextStyle(fontSize: 12.5, color: ReelsPalette.textMuted),
            ),
          ],
        ),
      ),
    );
  }
}
