import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/community_service.dart';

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

class CommunityScreen extends ConsumerStatefulWidget {
  const CommunityScreen({super.key});

  @override
  ConsumerState<CommunityScreen> createState() => _CommunityScreenState();
}

class _CommunityScreenState extends ConsumerState<CommunityScreen> {
  String _query = '';

  void _showCreateCommunitySheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: NewPalette.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => const _CreateCommunityModal(),
    );
  }

  @override
  Widget build(BuildContext context) {
    NewPalette.sync(context);
    final communitiesAsync = ref.watch(communitiesStreamProvider);

    return Scaffold(
      backgroundColor: NewPalette.background,
      body: communitiesAsync.when(
        loading: () => Center(
          child: CircularProgressIndicator(
              color: NewPalette.primary, strokeWidth: 2),
        ),
        error: (err, _) => Center(
          child: Text('Error loading tribes: $err',
              style: const TextStyle(
                  color: Colors.redAccent,
                  fontFamily: 'Nunito',
                  fontWeight: FontWeight.bold)),
        ),
        data: (communitiesList) {
          final filtered = communitiesList.where((c) {
            if (_query.trim().isEmpty) return true;
            return (c['name'] as String)
                .toLowerCase()
                .contains(_query.toLowerCase());
          }).toList();

          return CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              SliverAppBar(
                pinned: true,
                backgroundColor: NewPalette.background,
                elevation: 0,
                titleSpacing: 16,
                toolbarHeight: 64,
                title: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    RichText(
                      text: TextSpan(
                        text: 'C',
                        style: TextStyle(
                          fontFamily: 'Nunito',
                          fontSize: 22,
                          fontWeight: FontWeight.w600,
                          color: NewPalette.primary,
                          letterSpacing: -0.5,
                        ),
                        children: [
                          TextSpan(
                            text: 'ommunities',
                            style: TextStyle(
                              color: NewPalette.white,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.1,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'D I S C O V E R  T R I B E S',
                      style: TextStyle(
                        fontFamily: 'Nunito',
                        fontSize: 8,
                        fontWeight: FontWeight.w600,
                        color: NewPalette.surfaceMuted,
                        letterSpacing: 1.6,
                      ),
                    ),
                  ],
                ),
                actions: [
                  GestureDetector(
                    onTap: () => _showCreateCommunitySheet(context),
                    child: Container(
                      margin: const EdgeInsets.only(right: 16),
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: NewPalette.background,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: NewPalette.border),
                      ),
                      child: Icon(Icons.add, color: NewPalette.white, size: 18),
                    ),
                  ),
                ],
                bottom: PreferredSize(
                  preferredSize: const Size.fromHeight(60),
                  child: Container(
                    color: NewPalette.background,
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                    child: TextField(
                      onChanged: (v) => setState(() => _query = v),
                      style: TextStyle(
                          fontSize: 14,
                          color: NewPalette.white,
                          fontFamily: 'Nunito'),
                      cursorColor: NewPalette.primary,
                      decoration: InputDecoration(
                        hintText: 'Search communities...',
                        hintStyle: TextStyle(
                            color: NewPalette.surfaceMuted,
                            fontSize: 13,
                            fontFamily: 'Nunito'),
                        prefixIcon: Icon(Icons.search_rounded,
                            color: NewPalette.surfaceMuted, size: 18),
                        suffixIcon: _query.isNotEmpty
                            ? GestureDetector(
                                onTap: () => setState(() => _query = ''),
                                child: Icon(Icons.clear_rounded,
                                    size: 16, color: NewPalette.surfaceMuted),
                              )
                            : null,
                        contentPadding:
                            const EdgeInsets.symmetric(vertical: 10),
                        isDense: true,
                        filled: true,
                        fillColor: NewPalette.primarySoft,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide(color: NewPalette.border),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide(color: NewPalette.border),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide:
                              BorderSide(color: NewPalette.primary, width: 1.2),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              if (filtered.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text('🫧', style: TextStyle(fontSize: 40)),
                        const SizedBox(height: 12),
                        Text('No communities found',
                            style: TextStyle(
                              fontFamily: 'Nunito',
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: NewPalette.surfaceMuted,
                            )),
                      ],
                    ),
                  ),
                )
              else ...[
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                    child: Text(
                      'EXPLORE ALL',
                      style: TextStyle(
                        fontFamily: 'Nunito',
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: NewPalette.surfaceMuted,
                        letterSpacing: 1.0,
                      ),
                    ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 120),
                  sliver: SliverGrid(
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 1.15,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (context, index) =>
                          _CommunityCard(data: filtered[index], index: index),
                      childCount: filtered.length,
                    ),
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _CreateCommunityModal extends ConsumerStatefulWidget {
  const _CreateCommunityModal();

  @override
  ConsumerState<_CreateCommunityModal> createState() =>
      _CreateCommunityModalState();
}

class _CreateCommunityModalState extends ConsumerState<_CreateCommunityModal> {
  final _nameCtrl = TextEditingController();
  String _selectedIcon = '🫧';
  int _selectedColorValue = 0xFF1C1C1F;

  final List<String> _emojis = [
    '🫧',
    '⚽',
    '🔥',
    '🎮',
    '💡',
    '🎵',
    '🍿',
    '🦊',
    '🎨',
    '🚀',
    '💔',
    '🤫'
  ];
  final List<int> _colors = [
    0xFF1C1C1F,
    0xFF4B5563,
    0xFF6B7280,
    0xFF9CA3AF,
    0xFF2563EB,
    0xFF059669
  ];

  void _submit() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) return;

    final newCommunity = {
      'id': name.toLowerCase().replaceAll(' ', '_'),
      'name': name,
      'icon': _selectedIcon,
      'color': _selectedColorValue,
      'members': 1,
    };

    try {
      await ref
          .read(communityServiceProvider)
          .saveCustomCommunity(newCommunity);
      await ref
          .read(communityServiceProvider)
          .joinCommunity(newCommunity['id'] as String);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Failed to establish tribe: $e'),
              backgroundColor: Colors.redAccent),
        );
      }
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    NewPalette.sync(context);
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 14,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                  color: NewPalette.border,
                  borderRadius: BorderRadius.circular(10)),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'Create Community',
            style: TextStyle(
                fontFamily: 'Nunito',
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: NewPalette.white),
          ),
          const SizedBox(height: 16),
          Row(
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
                    child: Text(_selectedIcon,
                        style: const TextStyle(fontSize: 22))),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _nameCtrl,
                  style: TextStyle(
                      fontSize: 14,
                      color: NewPalette.white,
                      fontFamily: 'Nunito'),
                  autofocus: true,
                  maxLength: 24,
                  buildCounter: (_,
                          {required currentLength,
                          maxLength,
                          required isFocused}) =>
                      null,
                  cursorColor: NewPalette.primary,
                  decoration: InputDecoration(
                    hintText: 'Community name...',
                    hintStyle: TextStyle(
                        color: NewPalette.surfaceMuted,
                        fontSize: 14,
                        fontFamily: 'Nunito'),
                    filled: true,
                    fillColor: NewPalette.primarySoft,
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 12),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(color: NewPalette.border)),
                    enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(color: NewPalette.border)),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide:
                          BorderSide(color: NewPalette.primary, width: 1.2),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Text(
            'Choose Token Badge',
            style: TextStyle(
                fontFamily: 'Nunito',
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: NewPalette.surfaceMuted),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 40,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: _emojis.length,
              itemBuilder: (ctx, i) => GestureDetector(
                onTap: () => setState(() => _selectedIcon = _emojis[i]),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  margin: const EdgeInsets.only(right: 8),
                  width: 40,
                  decoration: BoxDecoration(
                    color: _selectedIcon == _emojis[i]
                        ? NewPalette.primarySoft
                        : NewPalette.background,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: _selectedIcon == _emojis[i]
                          ? NewPalette.primary
                          : NewPalette.border,
                      width: 1,
                    ),
                  ),
                  child: Center(
                      child: Text(_emojis[i],
                          style: const TextStyle(fontSize: 18))),
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Choose Identity Color',
            style: TextStyle(
                fontFamily: 'Nunito',
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: NewPalette.surfaceMuted),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 32,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: _colors.length,
              itemBuilder: (ctx, i) => GestureDetector(
                onTap: () => setState(() => _selectedColorValue = _colors[i]),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  margin: const EdgeInsets.only(right: 12),
                  width: 30,
                  decoration: BoxDecoration(
                    color: Color(_colors[i]),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: _selectedColorValue == _colors[i]
                          ? NewPalette.primary
                          : Colors.transparent,
                      width: 2.5,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 28),
          GestureDetector(
            onTap: _submit,
            child: Container(
              width: double.infinity,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: NewPalette.primary,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'Create Community',
                style: TextStyle(
                    fontFamily: 'Nunito',
                    color: NewPalette.background,
                    fontWeight: FontWeight.w600,
                    fontSize: 14),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CommunityCard extends ConsumerWidget {
  final Map<String, dynamic> data;
  final int index;
  const _CommunityCard({required this.data, required this.index});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    NewPalette.sync(context);
    final String communityId = data['id'] as String;

    final joinedAsync = ref.watch(joinedCommunitiesProvider);
    final isJoined = joinedAsync.valueOrNull?.contains(communityId) ?? false;

    final int baseMembers = data['members'] as int? ?? 0;
    final int realMembers = isJoined ? baseMembers + 1 : baseMembers;

    final membersStr = realMembers >= 1000
        ? '${(realMembers / 1000).toStringAsFixed(1)}k'
        : '$realMembers';

    final String badgeIcon =
        data['icon'] as String? ?? data['emoji'] as String? ?? '🫧';

    return GestureDetector(
      onTap: () => context.push('/community/$communityId'),
      child: Container(
        decoration: BoxDecoration(
          color: NewPalette.background,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isJoined ? NewPalette.primary : NewPalette.border,
            width: isJoined ? 1.4 : 1.0,
          ),
        ),
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: NewPalette.primarySoft,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: NewPalette.border),
                  ),
                  child: Center(
                    child: Text(
                      badgeIcon,
                      style: const TextStyle(fontSize: 18),
                    ),
                  ),
                ),
                Icon(
                  Icons.arrow_outward_rounded,
                  size: 16,
                  color: NewPalette.surfaceMuted,
                ),
              ],
            ),
            const Spacer(),
            Text(
              data['name'] as String? ?? '',
              style: TextStyle(
                fontFamily: 'Nunito',
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: NewPalette.white,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 3),
            Text(
              '$membersStr members',
              style: TextStyle(
                fontFamily: 'Nunito',
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: NewPalette.surfaceMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
