import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';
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

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _pageCtrl = PageController();
  int _page = 0;
  bool _loading = false;

  late final rive.FileLoader _riveLoader = rive.FileLoader.fromAsset(
    'assets/images/welcome3.riv',
    riveFactory: rive.Factory.rive,
  );

  static const _pages = [
    _PageData(
      category: 'Identity',
      stateMachineIndex: 0,
      title: 'Be Truly Yourself',
      subtitle:
          'No name, no face, no judgment.\nShare what you really think instantly.',
    ),
    _PageData(
      category: 'Discovery',
      stateMachineIndex: 1,
      title: 'Find Your Tribe',
      subtitle:
          'Join anonymous communities built specifically around topics you care about.',
    ),
    _PageData(
      category: 'Security',
      stateMachineIndex: 2,
      title: 'Safe & Moderated',
      subtitle:
          'Moderation systems keep Undertone a safe, healthy space for all.',
    ),
  ];

  Future<void> _getStarted() async {
    setState(() => _loading = true);
    try {
      await ref.read(authServiceProvider).signInAnonymously();
      if (mounted) context.go('/feed');
    } catch (e) {
      setState(() => _loading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Something went wrong: $e',
                style: const TextStyle(
                    fontFamily: 'Nunito', fontWeight: FontWeight.w600)),
            backgroundColor: Colors.redAccent,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    _riveLoader.dispose();
    _pageCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    NewPalette.sync(context);
    return Scaffold(
      backgroundColor: NewPalette.background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 24, bottom: 8),
              child: AnimatedSwitcher(
                duration: 300.ms,
                child: Text(
                  _pages[_page].category.toUpperCase(),
                  key: ValueKey(_pages[_page].category),
                  style: TextStyle(
                    fontFamily: 'Nunito',
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: NewPalette.surfaceMuted,
                    letterSpacing: 1.5,
                  ),
                ),
              ),
            ),
            Expanded(
              flex: 5,
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: NewPalette.primarySoft,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: NewPalette.border, width: 1),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(11),
                    child: rive.RiveWidgetBuilder(
                      fileLoader: _riveLoader,
                      builder: (context, state) => switch (state) {
                        rive.RiveLoading() => Center(
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: NewPalette.primary),
                          ),
                        rive.RiveFailed() => const Center(
                            child: Text('🫧', style: TextStyle(fontSize: 48)),
                          ),
                        rive.RiveLoaded() => rive.RiveWidget(
                            controller: state.controller,
                            fit: rive.Fit.contain,
                          ),
                      },
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              flex: 3,
              child: PageView.builder(
                controller: _pageCtrl,
                onPageChanged: (i) {
                  setState(() => _page = i);
                },
                itemCount: _pages.length,
                physics: const BouncingScrollPhysics(),
                itemBuilder: (ctx, i) => _TextContentBlock(data: _pages[i]),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
              child: Column(
                children: [
                  SmoothPageIndicator(
                    controller: _pageCtrl,
                    count: _pages.length,
                    effect: ExpandingDotsEffect(
                      activeDotColor: NewPalette.primary,
                      dotColor: NewPalette.border,
                      dotHeight: 5,
                      dotWidth: 6,
                      expansionFactor: 3,
                      spacing: 6,
                    ),
                  ),
                  const SizedBox(height: 28),
                  AnimatedSwitcher(
                    duration: 200.ms,
                    child: _page < _pages.length - 1
                        ? Row(
                            key: const ValueKey('navigation_action_nodes'),
                            children: [
                              TextButton(
                                onPressed: () => _pageCtrl.animateToPage(
                                  _pages.length - 1,
                                  duration: 500.ms,
                                  curve: Curves.easeOutCubic,
                                ),
                                child: Text(
                                  'Skip',
                                  style: TextStyle(
                                    fontFamily: 'Nunito',
                                    color: NewPalette.surfaceMuted,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                              const Spacer(),
                              GestureDetector(
                                onTap: () => _pageCtrl.nextPage(
                                  duration: 400.ms,
                                  curve: Curves.easeInOutCubic,
                                ),
                                child: Container(
                                  height: 42,
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 18),
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: NewPalette.background,
                                    borderRadius: BorderRadius.circular(8),
                                    border:
                                        Border.all(color: NewPalette.border),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        'Next',
                                        style: TextStyle(
                                          fontFamily: 'Nunito',
                                          fontWeight: FontWeight.w700,
                                          fontSize: 14,
                                          color: NewPalette.white,
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Icon(Icons.arrow_forward_rounded,
                                          size: 15, color: NewPalette.white),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          )
                        : SizedBox(
                            key: const ValueKey('submission_action_node'),
                            width: double.infinity,
                            height: 44,
                            child: ElevatedButton(
                              onPressed: _loading ? null : _getStarted,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: NewPalette.primary,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                              child: _loading
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Text(
                                      'Start Whispering →',
                                      style: TextStyle(
                                        fontFamily: 'Nunito',
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.white,
                                      ),
                                    ),
                            ),
                          ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PageData {
  final String category;
  final int stateMachineIndex;
  final String title;
  final String subtitle;
  const _PageData({
    required this.category,
    required this.stateMachineIndex,
    required this.title,
    required this.subtitle,
  });
}

class _TextContentBlock extends StatelessWidget {
  final _PageData data;
  const _TextContentBlock({required this.data});

  @override
  Widget build(BuildContext context) {
    NewPalette.sync(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(height: 12),
          Text(
            data.title,
            style: TextStyle(
              fontFamily: 'Nunito',
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: NewPalette.white,
              letterSpacing: -0.4,
            ),
            textAlign: TextAlign.center,
          )
              .animate(key: ValueKey('title_${data.title}'))
              .fadeIn(duration: 300.ms)
              .slideY(begin: 0.1, end: 0),
          const SizedBox(height: 10),
          Text(
            data.subtitle,
            style: TextStyle(
              fontFamily: 'Nunito',
              fontSize: 13.5,
              color: NewPalette.surfaceMuted,
              fontWeight: FontWeight.w500,
              height: 1.5,
            ),
            textAlign: TextAlign.center,
          )
              .animate(key: ValueKey('subtitle_${data.title}'))
              .fadeIn(duration: 400.ms, delay: 100.ms),
        ],
      ),
    );
  }
}
