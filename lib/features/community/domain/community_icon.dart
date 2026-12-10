/// Emoji used when a community has no custom icon.
///
/// Deliberately a long-supported emoji: the bubble emoji (U+1FAE7) is missing
/// from the emoji font shipped with Android 11 and older, where it renders as a
/// missing-glyph box.
const String defaultCommunityIcon = '💬';

/// Default icon stored by older app versions.
const String _legacyBubbleIcon = '🫧';

/// Returns an icon that renders on every supported platform.
String normalizeCommunityIcon(String? icon) {
  if (icon == null || icon.trim().isEmpty || icon == _legacyBubbleIcon) {
    return defaultCommunityIcon;
  }
  return icon;
}
