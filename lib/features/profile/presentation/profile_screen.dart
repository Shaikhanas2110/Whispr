import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:math';
import '../../auth/data/auth_service.dart';
import '../../auth/domain/user_model.dart';
import '../../../shared/widgets/w_avatar.dart';
import '../../../app/constants.dart';
import '../../community/data/community_service.dart';
import '../../../app/theme.dart';
import 'package:whispr/app/palette.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    NewPalette.sync(context);
    final userAsync = ref.watch(currentUserProvider);

    return Scaffold(
      backgroundColor: NewPalette.background,
      appBar: AppBar(
        backgroundColor: NewPalette.background,
        elevation: 0,
        centerTitle: false,
        titleSpacing: 16,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            RichText(
              text: TextSpan(
                text: 'P',
                style: TextStyle(
                  fontFamily: 'Nunito',
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: NewPalette.primary,
                  letterSpacing: -0.5,
                ),
                children: [
                  TextSpan(
                    text: 'rofile',
                    style: TextStyle(
                      color: NewPalette.white,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.2,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(left: 1),
              child: Text(
                'U S E R  S E T T I N G S',
                style: TextStyle(
                  fontFamily: 'Nunito',
                  fontSize: 8,
                  fontWeight: FontWeight.w600,
                  color: NewPalette.surfaceMuted,
                  letterSpacing: 1.5,
                  height: 0.9,
                ),
              ),
            ),
          ],
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: NewPalette.border),
        ),
        actions: [
          GestureDetector(
            onTap: () => _showSettings(context, ref),
            child: Container(
              margin: const EdgeInsets.only(right: 16, top: 12, bottom: 12),
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: NewPalette.background,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: NewPalette.border),
              ),
              child: Icon(
                Icons.settings_outlined,
                color: NewPalette.white,
                size: 18,
              ),
            ),
          ),
        ],
      ),
      body: userAsync.when(
        loading: () =>
            Center(child: CircularProgressIndicator(color: NewPalette.primary)),
        error: (e, _) => Center(
            child: Text('Error: $e',
                style: const TextStyle(color: Colors.redAccent))),
        data: (user) => user == null
            ? Center(
                child: Text('Not signed in',
                    style: TextStyle(
                        fontFamily: 'Nunito', color: NewPalette.white)))
            : _ProfileBody(user: user),
      ),
    );
  }

  void _showSettings(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      // The sheet paints its own background so it can follow the theme while
      // it is open (the route captures the theme at push time otherwise).
      backgroundColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => const _SettingsSheet(),
    );
  }
}

class _ProfileBody extends ConsumerWidget {
  final WUser user;
  const _ProfileBody({required this.user});

  void _confirmRegeneratePseudonym(BuildContext context, WUser user) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: NewPalette.background,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
            side: BorderSide(color: NewPalette.border)),
        title: Text('New pseudonym?',
            style: TextStyle(
                fontFamily: 'Nunito',
                color: NewPalette.white,
                fontWeight: FontWeight.w700)),
        content: TextStyle(
                color: NewPalette.surfaceMuted,
                fontSize: 13,
                fontFamily: 'Nunito')
            .tText(
                'Your current pseudonym will be replaced with a new random one. This cannot be undone.'),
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
              final rng = Random();
              final adj = AppConstants
                  .adjectives[rng.nextInt(AppConstants.adjectives.length)];
              final noun =
                  AppConstants.nouns[rng.nextInt(AppConstants.nouns.length)];
              final num = rng.nextInt(99) + 1;
              final newPseudo = '$adj$noun$num';
              await FirebaseFirestore.instance
                  .collection(AppConstants.usersCollection)
                  .doc(user.uid)
                  .update({'pseudonym': newPseudo});
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: Text('You are now $newPseudo',
                      style: const TextStyle(
                          fontFamily: 'Nunito',
                          fontWeight: FontWeight.w600,
                          color: Colors.white)),
                  backgroundColor: NewPalette.primary,
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8)),
                ));
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: NewPalette.primary,
              elevation: 0,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text('Regenerate',
                style: TextStyle(
                    fontFamily: 'Nunito',
                    fontWeight: FontWeight.w600,
                    color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _confirmDeleteData(BuildContext context, WidgetRef ref, WUser user) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: NewPalette.background,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
            side: const BorderSide(color: Colors.redAccent)),
        title: const Text('Delete all data?',
            style: TextStyle(
                fontFamily: 'Nunito',
                color: Colors.redAccent,
                fontWeight: FontWeight.w700)),
        content: TextStyle(
                color: NewPalette.surfaceMuted,
                fontSize: 13,
                fontFamily: 'Nunito')
            .tText(
                'All your posts, comments, and account data will be permanently deleted. This action cannot be undone. A fresh anonymous identity will be created automatically.'),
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
              // Capture these before signing out: the profile body is rebuilt
              // (and this context unmounted) as soon as auth state becomes
              // null, which used to cancel the navigation to onboarding.
              final router = GoRouter.of(context);
              final messenger = ScaffoldMessenger.of(context);
              final auth = ref.read(authServiceProvider);
              final db = FirebaseFirestore.instance;
              final uid = user.uid;

              try {
                await db
                    .collection(AppConstants.usersCollection)
                    .doc(uid)
                    .update({
                  'deleted': true,
                  'deletedAt': FieldValue.serverTimestamp(),
                });
              } catch (e) {
                messenger.showSnackBar(SnackBar(
                  content: Text('Failed to delete data: $e',
                      style: const TextStyle(fontFamily: 'Nunito')),
                  backgroundColor: Colors.redAccent,
                ));
                return;
              }

              try {
                // The old account (including its auth user) is removed by the
                // GDPR Cloud Function. Give the user a brand-new anonymous
                // identity right away instead of leaving the app signed out.
                await auth.signOut();
                await auth.signInAnonymously();
                router.go('/feed');
                messenger.showSnackBar(SnackBar(
                  content: const Text(
                      'All data deleted. A new anonymous identity was created.',
                      style: TextStyle(
                          fontFamily: 'Nunito',
                          fontWeight: FontWeight.w600,
                          color: Colors.white)),
                  backgroundColor: NewPalette.primary,
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8)),
                ));
              } catch (e) {
                router.go('/onboarding');
                messenger.showSnackBar(SnackBar(
                  content: Text(
                      'Data deleted, but a new identity could not be created: $e',
                      style: const TextStyle(fontFamily: 'Nunito')),
                  backgroundColor: Colors.redAccent,
                ));
              }
            },
            style: ElevatedButton.styleFrom(
                backgroundColor: Colors.redAccent,
                elevation: 0,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8))),
            child: const Text('Delete Everything',
                style: TextStyle(
                    fontFamily: 'Nunito',
                    fontWeight: FontWeight.w600,
                    color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _confirmSignOut(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: NewPalette.background,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
            side: BorderSide(color: NewPalette.border)),
        title: Text('Sign out?',
            style: TextStyle(
                fontFamily: 'Nunito',
                color: NewPalette.white,
                fontWeight: FontWeight.w700)),
        content: TextStyle(
                color: NewPalette.surfaceMuted,
                fontSize: 13,
                fontFamily: 'Nunito')
            .tText(
                'You\'ll lose access to your anonymous identity unless you\'ve linked an email.'),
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
              // Navigate through the app-level router after sign-out: this
              // widget is unmounted when auth state becomes null.
              final router = GoRouter.of(context);
              await ref.read(authServiceProvider).signOut();
              router.go('/onboarding');
            },
            style: ElevatedButton.styleFrom(
                backgroundColor: NewPalette.primarySoft,
                elevation: 0,
                side: BorderSide(color: NewPalette.border),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8))),
            child: Text('Sign Out',
                style: TextStyle(
                    fontFamily: 'Nunito',
                    color: NewPalette.white,
                    fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }

  void _showPremiumSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => const _PremiumSheet(),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    NewPalette.sync(context);
    final communitiesAsync = ref.watch(communitiesStreamProvider);

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: NewPalette.background,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: NewPalette.border),
            ),
            child: Column(
              children: [
                WAvatar(
                  pseudonym: user.pseudonym,
                  colorIndex: user.avatarColorIndex,
                  size: 72,
                  isPremium: user.isPremium,
                  showRing: true,
                ),
                const SizedBox(height: 12),
                Text(
                  user.pseudonym,
                  style: TextStyle(
                      fontFamily: 'Nunito',
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: NewPalette.white,
                      letterSpacing: -0.3),
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                          shape: BoxShape.circle, color: NewPalette.primary),
                    ),
                    const SizedBox(width: 6),
                    Text('Anonymous Identity',
                        style: TextStyle(
                            fontFamily: 'Nunito',
                            fontSize: 12,
                            color: NewPalette.surfaceMuted,
                            fontWeight: FontWeight.w600)),
                    if (user.isPremium) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: NewPalette.primarySoft,
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(color: NewPalette.border),
                        ),
                        child: Text('PRO',
                            style: TextStyle(
                                fontFamily: 'Nunito',
                                fontSize: 9,
                                color: NewPalette.white,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.5)),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    _StatPill(label: 'Total Posts', value: '${user.postCount}'),
                    const SizedBox(width: 12),
                    _StatPill(
                      label: 'Member Since',
                      value: '${user.joinedAt.month}/${user.joinedAt.year}',
                    ),
                  ],
                ),
              ],
            ),
          ).animate().fadeIn(duration: 300.ms),
          const SizedBox(height: 14),
          if (!user.isPremium)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: NewPalette.background,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: NewPalette.border),
              ),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: NewPalette.primarySoft,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: NewPalette.border),
                    ),
                    child: Center(
                      child: Text('✨', style: const TextStyle(fontSize: 16)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Undertone Premium',
                            style: TextStyle(
                                fontFamily: 'Nunito',
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: NewPalette.white)),
                        const SizedBox(height: 2),
                        Text('No ads · 1k character limits · Badges',
                            style: TextStyle(
                                fontFamily: 'Nunito',
                                fontSize: 11.5,
                                color: NewPalette.surfaceMuted)),
                      ],
                    ),
                  ),
                  ElevatedButton(
                    onPressed: () => _showPremiumSheet(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: NewPalette.primary,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8)),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 8),
                    ),
                    child: const Text('\$3.99/mo',
                        style: TextStyle(
                            fontFamily: 'Nunito',
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Colors.white)),
                  ),
                ],
              ),
            ).animate(delay: 100.ms).fadeIn(duration: 300.ms),
          const SizedBox(height: 20),
          Text('Your Communities',
              style: TextStyle(
                  fontFamily: 'Nunito',
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: NewPalette.white)),
          const SizedBox(height: 10),
          communitiesAsync.when(
            loading: () => Center(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: NewPalette.primary),
              ),
            ),
            error: (err, _) =>
                const _EmptySection(label: 'Failed to synchronize communities'),
            data: (allCommunitiesList) {
              final userJoinedIds = user.joinedCommunities
                  .map((id) => id.trim().toLowerCase())
                  .toSet();

              final joinedCommunitiesList = allCommunitiesList.where((c) {
                final String communityId =
                    (c['id'] as String? ?? '').trim().toLowerCase();
                return userJoinedIds.contains(communityId);
              }).toList();

              if (joinedCommunitiesList.isEmpty) {
                return const _EmptySection(
                    label: "You haven't joined any communities yet");
              }

              return Column(
                children: joinedCommunitiesList
                    .map((c) => _CommunityRow(data: c))
                    .toList(),
              );
            },
          ),
          const SizedBox(height: 20),
          Text('Account',
              style: TextStyle(
                  fontFamily: 'Nunito',
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: NewPalette.white)),
          const SizedBox(height: 10),
          _ActionTile(
            icon: Icons.refresh_rounded,
            label: 'Regenerate pseudonym',
            color: NewPalette.white,
            onTap: () => _confirmRegeneratePseudonym(context, user),
          ),
          _ActionTile(
            icon: Icons.delete_outline_rounded,
            label: 'Delete all my data',
            color: Colors.redAccent,
            onTap: () => _confirmDeleteData(context, ref, user),
          ),
          _ActionTile(
            icon: Icons.logout_rounded,
            label: 'Sign out of profile',
            color: NewPalette.surfaceMuted,
            onTap: () => _confirmSignOut(context, ref),
          ),
          const SizedBox(height: 40),
        ],
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  final String label;
  final String value;
  const _StatPill({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    NewPalette.sync(context);
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: NewPalette.background,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: NewPalette.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(value,
                style: TextStyle(
                    fontFamily: 'Nunito',
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: NewPalette.white)),
            const SizedBox(height: 2),
            Text(label,
                style: TextStyle(
                    fontFamily: 'Nunito',
                    fontSize: 11,
                    color: NewPalette.surfaceMuted,
                    fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}

class _EmptySection extends StatelessWidget {
  final String label;
  const _EmptySection({required this.label});

  @override
  Widget build(BuildContext context) {
    NewPalette.sync(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: NewPalette.background,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: NewPalette.border),
      ),
      child: Text(label,
          style: TextStyle(
              fontFamily: 'Nunito',
              color: NewPalette.surfaceMuted,
              fontSize: 13),
          textAlign: TextAlign.center),
    );
  }
}

class _CommunityRow extends StatelessWidget {
  final Map<String, dynamic> data;
  const _CommunityRow({required this.data});

  @override
  Widget build(BuildContext context) {
    NewPalette.sync(context);
    return Container(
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
              child: Text(data['icon'] as String? ?? '💬',
                  style: const TextStyle(fontSize: 14)),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
              child: Text(data['name'] as String? ?? '',
                  style: TextStyle(
                      fontFamily: 'Nunito',
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: NewPalette.white))),
          Icon(Icons.arrow_outward_rounded,
              size: 16, color: NewPalette.surfaceMuted),
        ],
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _ActionTile(
      {required this.icon,
      required this.label,
      required this.color,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    NewPalette.sync(context);
    return GestureDetector(
      onTap: onTap,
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
            Icon(icon, size: 18, color: color),
            const SizedBox(width: 12),
            Expanded(
                child: Text(label,
                    style: TextStyle(
                        fontFamily: 'Nunito',
                        fontSize: 13,
                        color: color == NewPalette.surfaceMuted
                            ? NewPalette.white
                            : color,
                        fontWeight: FontWeight.w600))),
            Icon(Icons.chevron_right_rounded,
                size: 16, color: NewPalette.surfaceMuted),
          ],
        ),
      ),
    );
  }
}

class _SettingsSheet extends ConsumerWidget {
  const _SettingsSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // A modal bottom sheet captures the ambient theme when it is pushed, so
    // Theme.of(context) inside it stays on the old brightness. Watch the
    // provider instead and provide a fresh Theme to the whole sheet so all
    // children (and NewPalette.sync) pick up the new colours immediately.
    final isDark = ref.watch(themeModeProvider) == ThemeMode.dark;
    NewPalette.setDark(isDark);

    return Theme(
      data: isDark ? WTheme.dark : WTheme.light,
      child: Container(
        decoration: BoxDecoration(
          color: NewPalette.background,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 36),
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
                        borderRadius: BorderRadius.circular(2)),
                  ),
                ),
                const SizedBox(height: 18),
                Text('Settings',
                    style: TextStyle(
                        fontFamily: 'Nunito',
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: NewPalette.white)),
                const SizedBox(height: 16),
                _SettingsRow(
                  icon: isDark
                      ? Icons.dark_mode_outlined
                      : Icons.light_mode_outlined,
                  label: 'Dark Mode',
                  trailing: Switch(
                      value: isDark,
                      onChanged: (_) =>
                          ref.read(themeModeProvider.notifier).toggle(),
                      activeThumbColor: NewPalette.primary),
                ),
                _SettingsRow(
                  icon: Icons.notifications_outlined,
                  label: 'Push Notifications',
                  trailing: Switch(
                      value: true,
                      onChanged: (_) {},
                      activeThumbColor: NewPalette.primary),
                ),
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: _SettingsRow(
                    icon: Icons.privacy_tip_outlined,
                    label: 'Privacy Policy',
                    trailing: Icon(Icons.open_in_new,
                        size: 16, color: NewPalette.surfaceMuted),
                  ),
                ),
                _SettingsRow(
                  icon: Icons.info_outline_rounded,
                  label: 'App Version',
                  trailing: Text('1.0.0',
                      style: TextStyle(
                          fontFamily: 'Nunito',
                          color: NewPalette.surfaceMuted,
                          fontSize: 12,
                          fontWeight: FontWeight.w600)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SettingsRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final Widget trailing;
  const _SettingsRow(
      {required this.icon, required this.label, required this.trailing});

  @override
  Widget build(BuildContext context) {
    NewPalette.sync(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 18, color: NewPalette.surfaceMuted),
          const SizedBox(width: 12),
          Expanded(
              child: Text(label,
                  style: TextStyle(
                      fontFamily: 'Nunito',
                      fontSize: 13,
                      color: NewPalette.white,
                      fontWeight: FontWeight.w600))),
          trailing,
        ],
      ),
    );
  }
}

class _PremiumSheet extends StatelessWidget {
  const _PremiumSheet();

  static const _perks = [
    (Icons.block_rounded, 'No advertisements completely'),
    (Icons.edit_note_rounded, '1,000 character whispers (vs 500)'),
    (Icons.rocket_launch_rounded, 'Boost 3 hot topics per month'),
    (Icons.palette_rounded, 'Custom avatar sets & identity themes'),
    (Icons.verified_rounded, 'Exclusive Premium ✦ badge'),
  ];

  @override
  Widget build(BuildContext context) {
    NewPalette.sync(context);
    return Container(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 14,
        bottom: MediaQuery.of(context).viewInsets.bottom + 36,
      ),
      decoration: BoxDecoration(
        color: NewPalette.background,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
        border: Border(top: BorderSide(color: NewPalette.border, width: 1)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                  color: NewPalette.border,
                  borderRadius: BorderRadius.circular(2)),
            ),
          ),
          const SizedBox(height: 18),
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: NewPalette.primarySoft,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: NewPalette.border),
            ),
            child: Center(
              child: Text('✦',
                  style: TextStyle(fontSize: 20, color: NewPalette.primary)),
            ),
          ),
          const SizedBox(height: 12),
          Text('Undertone Premium',
              style: TextStyle(
                  fontFamily: 'Nunito',
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: NewPalette.white)),
          const SizedBox(height: 4),
          TextStyle(
                  fontFamily: 'Nunito',
                  fontSize: 13,
                  color: NewPalette.surfaceMuted)
              .tText('Support the community and unlock perks'),
          const SizedBox(height: 18),
          ..._perks.map((p) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  children: [
                    Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: NewPalette.primarySoft,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: NewPalette.border),
                      ),
                      child: Icon(p.$1, size: 15, color: NewPalette.primary),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(p.$2,
                          style: TextStyle(
                              fontFamily: 'Nunito',
                              fontSize: 13,
                              color: NewPalette.white,
                              fontWeight: FontWeight.w600)),
                    ),
                    Icon(Icons.check_rounded,
                        size: 16, color: NewPalette.primary),
                  ],
                ),
              )),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: _PriceButton(
                  label: 'Monthly Tier',
                  price: '\$3.99',
                  sub: 'per month',
                  isBest: false,
                  onTap: () => Navigator.pop(context),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _PriceButton(
                  label: 'Annual Plan',
                  price: '\$29.99',
                  sub: 'save 37%',
                  isBest: true,
                  onTap: () => Navigator.pop(context),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            'Subscriptions auto-renew via system app store.\nCancel anytime in subscription settings.',
            style: TextStyle(
                fontFamily: 'Nunito',
                fontSize: 11,
                color: NewPalette.surfaceMuted,
                height: 1.4),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _PriceButton extends StatelessWidget {
  final String label;
  final String price;
  final String sub;
  final bool isBest;
  final VoidCallback onTap;

  const _PriceButton({
    required this.label,
    required this.price,
    required this.sub,
    required this.isBest,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    NewPalette.sync(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: isBest ? NewPalette.primary : NewPalette.background,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
              color: isBest ? Colors.transparent : NewPalette.border),
        ),
        child: Column(
          children: [
            Text(
              label,
              style: TextStyle(
                  fontFamily: 'Nunito',
                  fontSize: 11,
                  color: isBest ? Colors.white70 : NewPalette.surfaceMuted,
                  fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 2),
            Text(
              price,
              style: TextStyle(
                  fontFamily: 'Nunito',
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: isBest ? Colors.white : NewPalette.white),
            ),
            Text(
              sub,
              style: TextStyle(
                  fontFamily: 'Nunito',
                  fontSize: 11,
                  color: isBest ? Colors.white70 : NewPalette.surfaceMuted,
                  fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}

extension TextWrapper on TextStyle {
  Widget tText(String data) => Text(data, style: this);
}
