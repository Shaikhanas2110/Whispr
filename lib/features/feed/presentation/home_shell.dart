import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../notifications/data/notification_service.dart';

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

class HomeShell extends ConsumerWidget {
  final Widget child;
  const HomeShell({super.key, required this.child});

  int _locationIndex(String location) {
    if (location.startsWith('/communities')) return 1;
    if (location.startsWith('/reels')) return 2;
    if (location.startsWith('/notifications')) return 3;
    if (location.startsWith('/profile')) return 4;
    return 0;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    NewPalette.sync(context);
    final location = GoRouterState.of(context).uri.toString();
    final idx = _locationIndex(location);
    final unread = ref.watch(unreadCountProvider);

    return Scaffold(
      backgroundColor: NewPalette.background,
      body: child,
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: _BottomBar(currentIndex: idx, unreadCount: unread),
    );
  }
}

class _BottomBar extends StatelessWidget {
  final int currentIndex;
  final int unreadCount;
  const _BottomBar({required this.currentIndex, required this.unreadCount});

  @override
  Widget build(BuildContext context) {
    NewPalette.sync(context);
    return Container(
      decoration: BoxDecoration(
        color: NewPalette.background,
        border: Border(top: BorderSide(color: NewPalette.border, width: 1)),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              _NavItem(
                icon: Icons.home_rounded,
                inactiveIcon: Icons.home_outlined,
                label: 'Home',
                index: 0,
                current: currentIndex,
                onTap: () => context.go('/feed'),
              ),
              _NavItem(
                icon: Icons.auto_awesome_mosaic_rounded,
                inactiveIcon: Icons.auto_awesome_mosaic_outlined,
                label: 'Community',
                index: 1,
                current: currentIndex,
                onTap: () => context.go('/communities'),
              ),
              Semantics(
                label: "SparksTab",
                child: _NavItem(
                  icon: Icons.play_circle_fill_rounded,
                  inactiveIcon: Icons.play_circle_outline_rounded,
                  label: 'Sparks',
                  index: 2,
                  current: currentIndex,
                  onTap: () => context.push('/reels'),
                ),
              ),
              _NavItem(
                icon: Icons.notifications_rounded,
                inactiveIcon: Icons.notifications_outlined,
                label: 'Alerts',
                index: 3,
                current: currentIndex,
                onTap: () => context.go('/notifications'),
                badge: unreadCount,
              ),
              _NavItem(
                icon: Icons.person_rounded,
                inactiveIcon: Icons.person_outlined,
                label: 'Profile',
                index: 4,
                current: currentIndex,
                onTap: () => context.go('/profile'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final IconData inactiveIcon;
  final String label;
  final int index;
  final int current;
  final VoidCallback onTap;
  final int badge;

  const _NavItem({
    required this.icon,
    required this.inactiveIcon,
    required this.label,
    required this.index,
    required this.current,
    required this.onTap,
    this.badge = 0,
  });

  bool get isActive => index == current;

  @override
  Widget build(BuildContext context) {
    NewPalette.sync(context);
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                Icon(
                  isActive ? icon : inactiveIcon,
                  size: 20,
                  color: isActive ? NewPalette.primary : NewPalette.textMuted,
                ),
                if (badge > 0)
                  Positioned(
                    top: -3,
                    right: -6,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 4, vertical: 1),
                      decoration: BoxDecoration(
                        color: NewPalette.primary,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      constraints:
                          const BoxConstraints(minWidth: 14, minHeight: 14),
                      child: Text(
                        badge > 9 ? '9+' : '$badge',
                        style: const TextStyle(
                          fontSize: 8.5,
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontFamily: 'Nunito',
                fontSize: 11,
                fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                color: isActive ? NewPalette.primary : NewPalette.textMuted,
              ),
            ),
            const SizedBox(height: 3),
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              height: 2,
              width: isActive ? 16 : 0,
              decoration: BoxDecoration(
                color: isActive ? NewPalette.primary : Colors.transparent,
                borderRadius: BorderRadius.circular(1),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
