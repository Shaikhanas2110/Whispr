import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../post/domain/post_model.dart';
import '../../post/presentation/post_card.dart';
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

// ── Search Service ────────────────────────────────────────────
class SearchService {
  final _db = FirebaseFirestore.instance;

  Future<List<WPost>> searchPosts(String query) async {
    if (query.trim().isEmpty) return [];
    final q = query.trim().toLowerCase();
    final snap = await _db
        .collection(AppConstants.postsCollection)
        .where('status', isEqualTo: 'active')
        .orderBy('createdAt', descending: true)
        .limit(100)
        .get();
    return snap.docs
        .map((d) => WPost.fromFirestore(d))
        .where((p) =>
            p.content.toLowerCase().contains(q) ||
            p.communityName.toLowerCase().contains(q) ||
            p.authorPseudonym.toLowerCase().contains(q))
        .take(30)
        .toList();
  }

  Future<List<WPost>> searchByHashtag(String tag) async {
    final snap = await _db
        .collection(AppConstants.postsCollection)
        .where('status', isEqualTo: 'active')
        .where('hashtags', arrayContains: tag.toLowerCase())
        .orderBy('createdAt', descending: true)
        .limit(30)
        .get();
    return snap.docs.map((d) => WPost.fromFirestore(d)).toList();
  }
}

final searchServiceProvider = Provider<SearchService>((ref) => SearchService());

final searchResultsProvider =
    FutureProvider.family<List<WPost>, String>((ref, query) {
  if (query.trim().isEmpty) return Future.value([]);
  return ref.read(searchServiceProvider).searchPosts(query);
});

// ── Search Screen ─────────────────────────────────────────────
class SearchScreen extends ConsumerStatefulWidget {
  final String? initialHashtag;
  const SearchScreen({super.key, this.initialHashtag});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  late final TextEditingController _ctrl;
  String _query = '';

  @override
  void initState() {
    super.initState();
    final init = widget.initialHashtag ?? '';
    _ctrl = TextEditingController(text: init);
    _query = init;
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    NewPalette.sync(context);
    return Scaffold(
      backgroundColor: NewPalette.background,
      appBar: AppBar(
        backgroundColor: NewPalette.background,
        elevation: 0,
        titleSpacing: 0,
        leading: IconButton(
          icon:
              Icon(Icons.arrow_back_rounded, color: NewPalette.white, size: 20),
          onPressed: () => Navigator.maybePop(context),
        ),
        title: Container(
          margin: const EdgeInsets.only(right: 16),
          height: 40,
          decoration: BoxDecoration(
            color: NewPalette.primarySoft,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: NewPalette.border),
          ),
          child: TextField(
            controller: _ctrl,
            autofocus: true,
            style: TextStyle(fontSize: 14, color: NewPalette.white),
            cursorColor: NewPalette.primary,
            decoration: InputDecoration(
              hintText: 'Search posts, hashtags, people…',
              hintStyle:
                  TextStyle(color: NewPalette.surfaceMuted, fontSize: 13),
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              prefixIcon: Icon(Icons.search_rounded,
                  color: NewPalette.surfaceMuted, size: 18),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
              suffixIcon: _query.isNotEmpty
                  ? GestureDetector(
                      onTap: () {
                        _ctrl.clear();
                        setState(() => _query = '');
                      },
                      child: Icon(Icons.clear_rounded,
                          size: 16, color: NewPalette.surfaceMuted),
                    )
                  : null,
            ),
            onChanged: (v) => setState(() => _query = v),
            onSubmitted: (v) => setState(() => _query = v),
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: NewPalette.border),
        ),
      ),
      body: _query.trim().isEmpty
          ? _SuggestionsPanel(
              onTap: (s) {
                final clean =
                    s.replaceAll(RegExp(r'^[^\w]+'), '').split(' ').last;
                _ctrl.text = clean;
                setState(() => _query = clean);
              },
            )
          : _ResultsPanel(query: _query.trim()),
    );
  }
}

// ── Suggestions ───────────────────────────────────────────────
// ── Suggestions ───────────────────────────────────────────────
class _SuggestionsPanel extends StatelessWidget {
  final void Function(String) onTap;
  const _SuggestionsPanel({required this.onTap});

  static const List<(String, String)> _suggestions = [
    ('🔥', 'Trending topics'),
    ('💔', 'Relationships'),
    ('🧠', 'Mental Health'),
    ('💼', 'Career vents'),
    ('😂', 'Dark Humor'),
    ('🙈', 'Confessions'),
  ];

  @override
  Widget build(BuildContext context) {
    NewPalette.sync(context);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'BROWSE COMMUNITIES',
          style: TextStyle(
            fontFamily: 'Nunito',
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: NewPalette.surfaceMuted,
            letterSpacing: 1,
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 38,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: AppConstants.defaultCommunities.length,
            itemBuilder: (ctx, i) {
              final c = AppConstants.defaultCommunities[i];
              return GestureDetector(
                onTap: () => onTap(c['name'] as String),
                child: Container(
                  margin: const EdgeInsets.only(right: 8),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: NewPalette.background,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: NewPalette.border),
                  ),
                  child: Row(
                    children: [
                      Text(c['icon'] as String,
                          style: const TextStyle(fontSize: 13)),
                      const SizedBox(width: 6),
                      Text(
                        c['name'] as String,
                        style: TextStyle(
                          fontFamily: 'Nunito',
                          fontSize: 12,
                          color: NewPalette.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 24),
        Text(
          'POPULAR SEARCHES',
          style: TextStyle(
            fontFamily: 'Nunito',
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: NewPalette.surfaceMuted,
            letterSpacing: 1,
          ),
        ),
        const SizedBox(height: 10),
        ..._suggestions.asMap().entries.map((e) {
          final (emoji, label) = e.value;
          return GestureDetector(
            onTap: () => onTap('$emoji $label'),
            child: Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: NewPalette.background,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: NewPalette.border),
              ),
              child: Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: NewPalette.primarySoft,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: NewPalette.border),
                    ),
                    child: Center(
                      child: Text(emoji, style: const TextStyle(fontSize: 16)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    label,
                    style: TextStyle(
                      fontFamily: 'Nunito',
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: NewPalette.white,
                    ),
                  ),
                  const Spacer(),
                  Icon(Icons.arrow_outward_rounded,
                      size: 15, color: NewPalette.surfaceMuted),
                ],
              ),
            )
                .animate(delay: Duration(milliseconds: e.key * 40))
                .fadeIn(duration: 240.ms),
          );
        }),
      ],
    );
  }
}

// ── Results panel ─────────────────────────────────────────────
class _ResultsPanel extends ConsumerWidget {
  final String query;
  const _ResultsPanel({required this.query});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    NewPalette.sync(context);
    final resultsAsync = ref.watch(searchResultsProvider(query));
    return resultsAsync.when(
      loading: () => Center(
          child: CircularProgressIndicator(
              strokeWidth: 2, color: NewPalette.primary)),
      error: (e, _) => Center(
          child: Text('Error: $e',
              style: const TextStyle(color: Colors.redAccent))),
      data: (posts) {
        if (posts.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: NewPalette.primarySoft,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: NewPalette.border),
                  ),
                  child: Icon(Icons.search_off_rounded,
                      size: 28, color: NewPalette.surfaceMuted),
                ),
                const SizedBox(height: 16),
                Text(
                  'No results for "$query"',
                  style: TextStyle(
                    fontFamily: 'Nunito',
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: NewPalette.white,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Try searching for something else',
                  style:
                      TextStyle(fontSize: 12.5, color: NewPalette.surfaceMuted),
                ),
              ],
            ),
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
              color: NewPalette.background,
              child: Row(
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: NewPalette.primarySoft,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: NewPalette.border),
                    ),
                    child: Text(
                      '${posts.length} results',
                      style: TextStyle(
                        fontFamily: 'Nunito',
                        fontSize: 11,
                        color: NewPalette.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text('for "$query"',
                      style: TextStyle(
                          fontSize: 12, color: NewPalette.surfaceMuted)),
                ],
              ),
            ),
            Container(height: 1, color: NewPalette.border),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.only(top: 8, bottom: 40),
                itemCount: posts.length,
                itemBuilder: (ctx, i) => PostCard(post: posts[i], index: i),
              ),
            ),
          ],
        );
      },
    );
  }
}
