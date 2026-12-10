import 'package:flutter/material.dart';

/// Whether [url] points to a format that can contain multiple frames.
///
/// `.webp` is only treated as animated on providers known to serve animated
/// WebP, since Cloudinary and other hosts can also serve static WebP files.
bool isAnimatedImageUrl(String? url) {
  if (url == null) return false;
  final uri = Uri.tryParse(url);
  final path = (uri?.path ?? url).toLowerCase();
  if (path.endsWith('.gif') || path.endsWith('.apng')) return true;
  if (!path.endsWith('.webp')) return false;
  final host = uri?.host.toLowerCase() ?? '';
  return host.contains('giphy.com') || host.contains('tenor.com');
}

/// Renders an animated GIF/WebP from a URL.
///
/// [CachedNetworkImage] renders through `OctoImage`, which does not preserve
/// animation on every platform, and on web its default loader goes through an
/// HTML `<img>` element that only exposes the first frame. A plain
/// [Image.network] uses the engine's multi-frame decoder on every platform,
/// which is what makes the animation actually play.
class WGifImage extends StatelessWidget {
  final String imageUrl;
  final double? width;
  final double? height;
  final BoxFit fit;
  final Color? placeholderColor;

  const WGifImage({
    super.key,
    required this.imageUrl,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.placeholderColor,
  });

  @override
  Widget build(BuildContext context) {
    final placeholder = placeholderColor ??
        (Theme.of(context).brightness == Brightness.dark
            ? const Color(0xFF1C1C2A)
            : const Color(0xFFF3F4F6));

    return Image.network(
      imageUrl,
      width: width,
      height: height,
      fit: fit,
      gaplessPlayback: true,
      filterQuality: FilterQuality.low,
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        return _Fallback(
          width: width,
          height: height,
          color: placeholder,
          child: const SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        );
      },
      errorBuilder: (_, __, ___) => _Fallback(
        width: width,
        height: height,
        color: placeholder,
        child: Icon(
          Icons.broken_image_outlined,
          color: Theme.of(context).colorScheme.onSurface,
        ),
      ),
    );
  }
}

class _Fallback extends StatelessWidget {
  final double? width;
  final double? height;
  final Color color;
  final Widget child;

  const _Fallback({
    required this.width,
    required this.height,
    required this.color,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final content = ColoredBox(
      color: color,
      child: Center(child: child),
    );

    if (height != null) {
      return SizedBox(width: width, height: height, child: content);
    }

    // Keep a stable 16:9 box while the first frame decodes instead of
    // collapsing to zero height and shifting the surrounding layout.
    return AspectRatio(
      aspectRatio: 16 / 9,
      child: width == null ? content : SizedBox(width: width, child: content),
    );
  }
}
