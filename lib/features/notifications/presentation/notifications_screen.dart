import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:timeago/timeago.dart' as timeago;
import 'package:flutter_animate/flutter_animate.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../data/notification_service.dart';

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
  static Color get danger => const Color(0xFFDC2626);
}

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    NewPalette.sync(context);
    final notifsAsync = ref.watch(notificationsProvider);
    final uid = FirebaseAuth.instance.currentUser?.uid;

    return Scaffold(
      backgroundColor: NewPalette.background,
      appBar: AppBar(
        backgroundColor: NewPalette.background,
        elevation: 0,
        titleSpacing: 16,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            RichText(
              text: TextSpan(
                text: 'N',
                style: TextStyle(
                  fontFamily: 'Nunito',
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: NewPalette.primary,
                  letterSpacing: -0.5,
                ),
                children: [
                  TextSpan(
                    text: 'otifications',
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
                'A C T I V I T Y  H U B',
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
          Padding(
            padding: const EdgeInsets.only(right: 16, top: 12, bottom: 12),
            child: Row(
              children: [
                GestureDetector(
                  onTap: uid == null
                      ? null
                      : () => ref
                          .read(notificationServiceProvider)
                          .markAllRead(uid),
                  child: Container(
                    height: 32,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: NewPalette.background,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: NewPalette.border),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.done_all_rounded,
                            size: 14, color: NewPalette.white),
                        const SizedBox(width: 4),
                        Text(
                          'Read all',
                          style: TextStyle(
                            fontFamily: 'Nunito',
                            color: NewPalette.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: uid == null
                      ? null
                      : () => _confirmClearAll(context, ref, uid),
                  child: Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: NewPalette.background,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: NewPalette.border),
                    ),
                    child: Icon(Icons.delete_sweep_outlined,
                        size: 16, color: NewPalette.surfaceMuted),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      body: notifsAsync.when(
        loading: () => Center(
            child: CircularProgressIndicator(
                strokeWidth: 2, color: NewPalette.primary)),
        error: (e, _) => Center(
            child: Text('Error: $e',
                style: const TextStyle(color: Colors.redAccent))),
        data: (notifs) {
          if (notifs.isEmpty) return const _EmptyState();

          final now = DateTime.now();
          final today = notifs
              .where((n) => now.difference(n.createdAt).inHours < 24)
              .toList();
          final earlier = notifs
              .where((n) => now.difference(n.createdAt).inHours >= 24)
              .toList();

          return ListView(
            padding: const EdgeInsets.only(top: 10, bottom: 40),
            children: [
              if (today.isNotEmpty) ...[
                const _SectionLabel(label: 'Today'),
                ...today
                    .asMap()
                    .entries
                    .map((e) => _NotifTile(notif: e.value, index: e.key)),
              ],
              if (earlier.isNotEmpty) ...[
                const _SectionLabel(label: 'Earlier'),
                ...earlier.asMap().entries.map((e) =>
                    _NotifTile(notif: e.value, index: today.length + e.key)),
              ],
            ],
          );
        },
      ),
    );
  }

  Future<void> _confirmClearAll(
      BuildContext context, WidgetRef ref, String uid) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: NewPalette.background,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
            side: BorderSide(color: NewPalette.border)),
        title: Text('Clear all notifications?',
            style: TextStyle(
                fontFamily: 'Nunito',
                fontWeight: FontWeight.w700,
                color: NewPalette.white)),
        content: Text(
          'This removes your entire notification history. This can\'t be undone.',
          style: TextStyle(
              fontFamily: 'Nunito',
              fontSize: 13,
              color: NewPalette.surfaceMuted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Cancel',
                style: TextStyle(
                    fontFamily: 'Nunito',
                    fontWeight: FontWeight.w600,
                    color: NewPalette.surfaceMuted)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: NewPalette.danger,
              elevation: 0,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text('Clear all',
                style: TextStyle(
                    fontFamily: 'Nunito',
                    fontWeight: FontWeight.w600,
                    color: Colors.white)),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(notificationServiceProvider).deleteAll(uid);
    }
  }
}

class _SectionLabel extends StatelessWidget {
  final String label;
  const _SectionLabel({required this.label});

  @override
  Widget build(BuildContext context) {
    NewPalette.sync(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
      child: Text(
        label.toUpperCase(),
        style: TextStyle(
          fontFamily: 'Nunito',
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: NewPalette.surfaceMuted,
          letterSpacing: 1,
        ),
      ),
    );
  }
}

class _NotifTile extends ConsumerWidget {
  final WNotification notif;
  final int index;
  const _NotifTile({required this.notif, required this.index});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    NewPalette.sync(context);

    return Dismissible(
      key: ValueKey(notif.id),
      direction: DismissDirection.endToStart,
      background: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        padding: const EdgeInsets.only(right: 20),
        alignment: Alignment.centerRight,
        decoration: BoxDecoration(
          color: NewPalette.danger.withOpacity(0.12),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(Icons.delete_outline_rounded,
            color: NewPalette.danger, size: 20),
      ),
      onDismissed: (_) {
        ref.read(notificationServiceProvider).deleteNotification(notif.id);
      },
      child: GestureDetector(
        onTap: () {
          if (!notif.isRead) {
            ref.read(notificationServiceProvider).markRead(notif.id);
          }
          if (notif.postId != null) {
            context.push('/post/${notif.postId}');
          }
        },
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color:
                notif.isRead ? NewPalette.background : NewPalette.primarySoft,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: notif.isRead ? NewPalette.border : NewPalette.primary,
              width: notif.isRead ? 1 : 1.2,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: notif.isRead
                      ? NewPalette.primarySoft
                      : NewPalette.background,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: NewPalette.border),
                ),
                child: Center(
                  child:
                      Text(notif.emoji, style: const TextStyle(fontSize: 18)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      notif.title,
                      style: TextStyle(
                        fontFamily: 'Nunito',
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: NewPalette.white,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      notif.body,
                      style: TextStyle(
                          fontFamily: 'Nunito',
                          fontSize: 12,
                          color: NewPalette.surfaceMuted),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      timeago.format(notif.createdAt),
                      style: TextStyle(
                          fontSize: 10.5, color: NewPalette.surfaceMuted),
                    ),
                  ],
                ),
              ),
              if (!notif.isRead)
                Container(
                  width: 6,
                  height: 6,
                  margin: const EdgeInsets.only(top: 4, left: 6),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: NewPalette.primary,
                  ),
                ),
            ],
          ),
        )
            .animate(delay: Duration(milliseconds: index * 30))
            .fadeIn(duration: 220.ms),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    NewPalette.sync(context);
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
            child: Icon(Icons.notifications_none_rounded,
                size: 28, color: NewPalette.surfaceMuted),
          ),
          const SizedBox(height: 16),
          Text(
            'All caught up!',
            style: TextStyle(
              fontFamily: 'Nunito',
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: NewPalette.white,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'We\'ll let you know when something happens',
            style: TextStyle(fontSize: 12.5, color: NewPalette.surfaceMuted),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
