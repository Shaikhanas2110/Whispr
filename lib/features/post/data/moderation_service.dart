import 'dart:convert';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

final moderationServiceProvider =
    Provider<ModerationService>((ref) => ModerationService());

class ModerationResult {
  final bool allowed;

  final int? score;

  final String? status;

  final bool serviceUnavailable;

  const ModerationResult({
    required this.allowed,
    this.score,
    this.status,
    this.serviceUnavailable = false,
  });
}

class ModerationService {
  static const int blockBelowScore = 40;

  /// What to do when the moderation server is down or unreachable.
  ///   true  -> let the post through (users are never blocked by an outage)
  ///   false -> block the post until the server is back
  static const bool failOpen = true;

  /// Set this to your PC's LAN IP (e.g. 'http://192.168.1.5:8000') when testing
  /// on a real phone, or to your deployed https URL in production.
  /// Leave empty to use the emulator/web defaults below.
  static const String _overrideUrl = '';

  static const Duration _timeout = Duration(seconds: 10);

  static String get baseUrl {
    if (_overrideUrl.isNotEmpty) return _overrideUrl;
    return 'https://undertone-server.vercel.app';
  }

  Future<ModerationResult> check(String text) async {
    final trimmed = text.trim();

    // Nothing to moderate (e.g. an image-only post).
    if (trimmed.isEmpty) {
      return const ModerationResult(allowed: true, score: 100);
    }

    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/moderate'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'text': trimmed}),
          )
          .timeout(_timeout);

      if (response.statusCode != 200) {
        throw Exception('Moderation API returned ${response.statusCode}');
      }

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final score = (data['clean_score'] as num).toInt();

      return ModerationResult(
        allowed: score >= blockBelowScore,
        score: score,
        status: data['status'] as String?,
      );
    } catch (e) {
      debugPrint('MODERATION ERROR: $e');
      return const ModerationResult(
        allowed: failOpen,
        serviceUnavailable: true,
      );
    }
  }
}
