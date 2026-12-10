import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../post/data/post_service.dart';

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

class ReportSheet extends ConsumerStatefulWidget {
  final String postId;
  const ReportSheet({super.key, required this.postId});

  @override
  ConsumerState<ReportSheet> createState() => _ReportSheetState();
}

class _ReportSheetState extends ConsumerState<ReportSheet> {
  String? _selected;
  bool _submitting = false;

  static const _reasons = [
    ('Hate speech or harassment', Icons.warning_amber_rounded),
    ('Spam or misleading content', Icons.report_gmailerrorred_rounded),
    ('Illegal or dangerous content', Icons.gavel_rounded),
    ('Doxxing or privacy violation', Icons.person_off_rounded),
    ('Self-harm or violence', Icons.health_and_safety_rounded),
    ('Other', Icons.more_horiz_rounded),
  ];

  Future<void> _submit() async {
    if (_selected == null) return;
    setState(() => _submitting = true);
    try {
      await ref.read(postServiceProvider).reportPost(widget.postId, _selected!);
      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text(
              'Report submitted. Thank you.',
              style: TextStyle(
                fontFamily: 'Nunito',
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
            backgroundColor: NewPalette.primary,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        );
      }
    } catch (e) {
      setState(() => _submitting = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    NewPalette.sync(context);
    return Container(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 14,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      decoration: BoxDecoration(
        color: NewPalette.background,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
        border: Border(top: BorderSide(color: NewPalette.border, width: 1)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Drag handle
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: NewPalette.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: NewPalette.primarySoft,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: NewPalette.border),
                ),
                child: Icon(Icons.flag_outlined,
                    color: NewPalette.white, size: 18),
              ),
              const SizedBox(width: 12),
              Text(
                'Report Post',
                style: TextStyle(
                  fontFamily: 'Nunito',
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: NewPalette.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Why are you reporting this? We review all reports within 24 hours.',
            style: TextStyle(
              fontFamily: 'Nunito',
              fontSize: 13,
              color: NewPalette.surfaceMuted,
            ),
          ),
          const SizedBox(height: 18),
          ..._reasons.map((r) {
            final isSelected = _selected == r.$1;
            return GestureDetector(
              onTap: () => setState(() => _selected = r.$1),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                margin: const EdgeInsets.only(bottom: 8),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: isSelected
                      ? NewPalette.primarySoft
                      : NewPalette.background,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: isSelected ? NewPalette.primary : NewPalette.border,
                    width: isSelected ? 1.4 : 1.0,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      r.$2,
                      size: 18,
                      color: isSelected
                          ? NewPalette.primary
                          : NewPalette.surfaceMuted,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        r.$1,
                        style: TextStyle(
                          fontFamily: 'Nunito',
                          fontSize: 13,
                          color: isSelected
                              ? NewPalette.white
                              : NewPalette.surfaceMuted,
                          fontWeight:
                              isSelected ? FontWeight.w700 : FontWeight.w500,
                        ),
                      ),
                    ),
                    if (isSelected)
                      Icon(
                        Icons.check_circle_rounded,
                        size: 16,
                        color: NewPalette.primary,
                      ),
                  ],
                ),
              ),
            );
          }),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 44,
            child: ElevatedButton(
              onPressed: _selected == null || _submitting ? null : _submit,
              style: ElevatedButton.styleFrom(
                elevation: 0,
                backgroundColor: NewPalette.primary,
                disabledBackgroundColor: NewPalette.border,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: _submitting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text(
                      'Submit Report',
                      style: TextStyle(
                        fontFamily: 'Nunito',
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

void showReportSheet(BuildContext context, String postId) {
  showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (_) => ReportSheet(postId: postId),
  );
}
