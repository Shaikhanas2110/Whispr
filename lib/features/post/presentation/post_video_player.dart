import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:visibility_detector/visibility_detector.dart';

class PostVideoPlayer extends StatefulWidget {
  final String videoUrl;
  final double height;
  final BorderRadius borderRadius;

  const PostVideoPlayer({
    super.key,
    required this.videoUrl,
    this.height = 220,
    this.borderRadius = const BorderRadius.all(Radius.circular(8)),
  });

  @override
  State<PostVideoPlayer> createState() => _PostVideoPlayerState();
}

class _PostVideoPlayerState extends State<PostVideoPlayer>
    with AutomaticKeepAliveClientMixin {
  VideoPlayerController? _controller;
  bool _initializing = false;
  bool _initialized = false;
  bool _isMuted = true;
  bool _isPlaying = false;
  bool _failed = false;
  bool _everVisible = false;

  @override
  bool get wantKeepAlive => true;

  Future<void> _ensureInitialized() async {
    if (_initialized || _initializing || _failed) return;
    _initializing = true;
    try {
      final controller =
          VideoPlayerController.networkUrl(Uri.parse(widget.videoUrl));
      await controller.initialize();
      controller.setLooping(true);
      controller.setVolume(0);
      if (!mounted) {
        controller.dispose();
        return;
      }
      setState(() {
        _controller = controller;
        _initialized = true;
        _initializing = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _failed = true;
          _initializing = false;
        });
      }
    }
  }

  void _onVisibilityChanged(VisibilityInfo info) {
    final visibleFraction = info.visibleFraction;
    if (visibleFraction > 0.4) {
      _everVisible = true;
      _ensureInitialized();
    } else {
      final c = _controller;
      if (c != null && c.value.isPlaying) {
        c.pause();
        if (mounted) setState(() => _isPlaying = false);
      }
    }
  }

  void _togglePlay() {
    final c = _controller;
    if (c == null) return;
    setState(() {
      if (_isPlaying) {
        c.pause();
        _isPlaying = false;
      } else {
        c.play();
        _isPlaying = true;
      }
    });
  }

  void _toggleMute() {
    final c = _controller;
    if (c == null) return;
    setState(() {
      _isMuted = !_isMuted;
      c.setVolume(_isMuted ? 0 : 1);
    });
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    return VisibilityDetector(
      key: ValueKey('post-video-${widget.videoUrl}'),
      onVisibilityChanged: _onVisibilityChanged,
      child: _buildContent(),
    );
  }

  Widget _buildContent() {
    if (_failed) {
      return Container(
        height: widget.height,
        decoration: BoxDecoration(
          color: const Color(0xFFF3F4F6),
          borderRadius: widget.borderRadius,
          border: Border.all(color: const Color(0xFFE5E7EB)),
        ),
        child: const Center(
          child: Icon(Icons.error_outline_rounded, color: Color(0xFF9CA3AF)),
        ),
      );
    }

    if (!_initialized || _controller == null) {
      return Container(
        height: widget.height,
        decoration: BoxDecoration(
          color: const Color(0xFFF3F4F6),
          borderRadius: widget.borderRadius,
          border: Border.all(color: const Color(0xFFE5E7EB)),
        ),
        child: Center(
          child: _everVisible
              ? const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Color(0xFF1C1C1F),
                  ),
                )
              : const Icon(Icons.play_arrow_rounded,
                  color: Color(0xFF6B7280), size: 32),
        ),
      );
    }

    final controller = _controller!;
    return ClipRRect(
      borderRadius: widget.borderRadius,
      child: GestureDetector(
        onTap: _togglePlay,
        child: Container(
          height: widget.height,
          width: double.infinity,
          decoration: BoxDecoration(
            color: Colors.black,
            border: Border.all(color: const Color(0xFFE5E7EB)),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              FittedBox(
                fit: BoxFit.cover,
                child: SizedBox(
                  width: controller.value.size.width,
                  height: controller.value.size.height,
                  child: VideoPlayer(controller),
                ),
              ),
              if (!_isPlaying)
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    color: Colors.black.withOpacity(0.6),
                  ),
                  child: const Icon(Icons.play_arrow_rounded,
                      color: Colors.white, size: 28),
                ),
              Positioned(
                bottom: 8,
                right: 8,
                child: GestureDetector(
                  onTap: _toggleMute,
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(6),
                      color: Colors.black.withOpacity(0.6),
                    ),
                    child: Icon(
                      _isMuted
                          ? Icons.volume_off_rounded
                          : Icons.volume_up_rounded,
                      color: Colors.white,
                      size: 15,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
