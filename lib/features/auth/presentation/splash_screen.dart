import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:rive/rive.dart' as rive;
import '../data/auth_service.dart';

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

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  late final rive.FileLoader _riveLoader = rive.FileLoader.fromAsset(
    'assets/images/welcome2.riv',
    riveFactory: rive.Factory.rive,
  );

  @override
  void dispose() {
    _riveLoader.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    await Future.delayed(const Duration(milliseconds: 2200));
    if (!mounted) return;

    final authService = ref.read(authServiceProvider);
    if (authService.isSignedIn) {
      context.go('/feed');
    } else {
      context.go('/onboarding');
    }
  }

  @override
  Widget build(BuildContext context) {
    NewPalette.sync(context);
    return Scaffold(
      backgroundColor: NewPalette.background,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                color: NewPalette.primarySoft,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: NewPalette.border, width: 1),
              ),
              child: ClipRRect(
                borderRadius: const BorderRadius.all(Radius.circular(11)),
                child: rive.RiveWidgetBuilder(
                  fileLoader: _riveLoader,
                  builder: (context, state) => switch (state) {
                    rive.RiveLoaded() => rive.RiveWidget(
                        controller: state.controller,
                        fit: rive.Fit.cover,
                      ),
                    _ => const Center(
                        child: Text('🫧', style: TextStyle(fontSize: 40)),
                      ),
                  },
                ),
              ),
            ).animate().scale(duration: 500.ms, curve: Curves.easeOutCubic),
            const SizedBox(height: 28),
            RichText(
              text: TextSpan(
                text: 'U',
                style: TextStyle(
                  fontFamily: 'Nunito',
                  color: NewPalette.primary,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.6,
                  fontSize: 34,
                ),
                children: [
                  TextSpan(
                    text: 'ndertone',
                    style: TextStyle(
                      color: NewPalette.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            )
                .animate(delay: 100.ms)
                .fadeIn(duration: 350.ms)
                .slideY(begin: 0.1, end: 0),
            const SizedBox(height: 6),
            Text(
              'A N O N Y M O U S',
              style: TextStyle(
                fontFamily: 'Nunito',
                fontSize: 9,
                fontWeight: FontWeight.w700,
                color: NewPalette.surfaceMuted,
                letterSpacing: 2.0,
              ),
            ).animate(delay: 200.ms).fadeIn(duration: 350.ms),
            const SizedBox(height: 54),
            SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: NewPalette.primary,
              ),
            ).animate(delay: 350.ms).fadeIn(duration: 250.ms),
          ],
        ),
      ),
    );
  }
}
