import 'package:flutter_test/flutter_test.dart';
import 'package:whispr/features/community/domain/community_icon.dart';

void main() {
  group('normalizeCommunityIcon', () {
    test('keeps supported custom icons', () {
      expect(normalizeCommunityIcon('🔥'), '🔥');
      expect(normalizeCommunityIcon('🦊'), '🦊');
    });

    test('maps the legacy bubble icon to a supported default', () {
      expect(normalizeCommunityIcon('🫧'), defaultCommunityIcon);
    });

    test('falls back for missing icons', () {
      expect(normalizeCommunityIcon(null), defaultCommunityIcon);
      expect(normalizeCommunityIcon(''), defaultCommunityIcon);
      expect(normalizeCommunityIcon('   '), defaultCommunityIcon);
    });
  });
}
