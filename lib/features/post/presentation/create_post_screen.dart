import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:giphy_get/giphy_get.dart';
import 'package:video_player/video_player.dart';
import 'package:whispr/features/community/data/community_service.dart';
import '../../post/data/post_service.dart';
import '../../post/data/moderation_service.dart';
import '../../auth/data/auth_service.dart';
import '../../../shared/widgets/w_avatar.dart';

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

class CreatePostScreen extends ConsumerStatefulWidget {
  final String? initialCommunityId;

  const CreatePostScreen({super.key, this.initialCommunityId});

  @override
  ConsumerState<CreatePostScreen> createState() => _CreatePostScreenState();
}

class _CreatePostScreenState extends ConsumerState<CreatePostScreen> {
  final _ctrl = TextEditingController();

  File? _image;
  Uint8List? _webImage;
  String? _gifUrl;
  File? _video;
  Uint8List? _webVideo;
  VideoPlayerController? _videoPreviewCtrl;

  late String _communityId;
  late String _communityName;
  bool _posting = false;
  double? _videoProgress;

  @override
  void initState() {
    super.initState();
    _communityId = widget.initialCommunityId ?? 'confessions';
    _communityName = 'Confessions';
  }

  int get _maxLen => 500;
  int get _remaining =>
      (_maxLen - utf8.encode(_ctrl.text).length).clamp(0, _maxLen);

  Color get _counterColor {
    if (_remaining <= 0) return Colors.redAccent;
    if (_remaining < 50) return Colors.amber;
    return NewPalette.textMuted;
  }

  bool get _hasMedia =>
      _image != null ||
      _webImage != null ||
      _gifUrl != null ||
      _video != null ||
      _webVideo != null;

  Future<void> _pickImage() async {
    try {
      final picker = ImagePicker();
      final xFile =
          await picker.pickImage(source: ImageSource.gallery, imageQuality: 80);
      if (xFile != null) {
        await _disposeVideoPreview();
        if (kIsWeb) {
          final bytes = await xFile.readAsBytes();
          setState(() {
            _webImage = bytes;
            _gifUrl = null;
            _video = null;
            _webVideo = null;
          });
        } else {
          setState(() {
            _image = File(xFile.path);
            _gifUrl = null;
            _video = null;
            _webVideo = null;
          });
        }
      }
    } catch (e) {
      debugPrint("IMAGE PICK ERROR: $e");
    }
  }

  Future<void> _disposeVideoPreview() async {
    final old = _videoPreviewCtrl;
    _videoPreviewCtrl = null;
    await old?.dispose();
  }

  Future<void> _pickVideo() async {
    try {
      final picker = ImagePicker();
      final xFile = await picker.pickVideo(
        source: ImageSource.gallery,
        maxDuration: const Duration(seconds: 60),
      );
      if (xFile == null) return;

      await _disposeVideoPreview();

      if (kIsWeb) {
        final bytes = await xFile.readAsBytes();
        final ctrl = VideoPlayerController.networkUrl(Uri.parse(xFile.path));
        await ctrl.initialize();
        ctrl.setLooping(true);
        ctrl.play();
        setState(() {
          _webVideo = bytes;
          _video = null;
          _image = null;
          _webImage = null;
          _gifUrl = null;
          _videoPreviewCtrl = ctrl;
        });
      } else {
        final file = File(xFile.path);
        final ctrl = VideoPlayerController.file(file);
        await ctrl.initialize();
        ctrl.setLooping(true);
        ctrl.play();
        setState(() {
          _video = file;
          _webVideo = null;
          _image = null;
          _webImage = null;
          _gifUrl = null;
          _videoPreviewCtrl = ctrl;
        });
      }
    } catch (e) {
      debugPrint("VIDEO PICK ERROR: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text('Could not load video: $e'),
            backgroundColor: Colors.redAccent),
      );
    }
  }

  Future<void> _pickGif() async {
    final gif = await GiphyGet.getGif(
      context: context,
      apiKey: 'xgoOqu43FnGUA7Rn9PMZOFZTjLU3XUPS',
      lang: GiphyLanguage.english,
      tabColor: NewPalette.primary,
    );
    if (gif != null && gif.images?.original?.webp != null) {
      await _disposeVideoPreview();
      setState(() {
        _gifUrl = gif.images!.original!.webp!;
        _image = null;
        _webImage = null;
        _video = null;
        _webVideo = null;
      });
    }
  }

  void _clearMedia() {
    _disposeVideoPreview();
    setState(() {
      _image = null;
      _webImage = null;
      _gifUrl = null;
      _video = null;
      _webVideo = null;
    });
  }

  void _showBlockedDialog(ModerationResult result) {
    final unavailable = result.serviceUnavailable;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: NewPalette.background,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(color: NewPalette.border),
        ),
        title: Text(
          unavailable ? 'Couldn\'t check your post' : 'Post not allowed',
          style: TextStyle(
              fontFamily: 'Nunito',
              fontWeight: FontWeight.w700,
              color: NewPalette.white),
        ),
        content: Text(
          unavailable
              ? 'We couldn\'t verify your post right now. Please try again in a moment.'
              : 'Your post looks harmful or hurtful to others, so it can\'t be shared. Try rewording it and post again.',
          style: TextStyle(
              fontFamily: 'Nunito',
              color: NewPalette.surfaceMuted,
              height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text('Edit post',
                style: TextStyle(
                    fontFamily: 'Nunito',
                    fontWeight: FontWeight.w700,
                    color: NewPalette.primary)),
          ),
        ],
      ),
    );
  }

  Future<void> _post() async {
    final text = _ctrl.text.trim();
    setState(() {
      _posting = true;
      _videoProgress = (_video != null || _webVideo != null) ? 0.0 : null;
    });
    try {
      final moderation = await ref.read(moderationServiceProvider).check(text);
      if (!moderation.allowed) {
        if (mounted) {
          setState(() {
            _posting = false;
            _videoProgress = null;
          });
          _showBlockedDialog(moderation);
        }
        return;
      }

      final user = await ref.read(authServiceProvider).signInAnonymously();
      await ref.read(postServiceProvider).createPost(
            author: user,
            content: text,
            communityId: _communityId,
            communityName: _communityName,
            imageFile: _image,
            webImage: _webImage,
            gifUrl: _gifUrl,
            videoFile: _video,
            webVideo: _webVideo,
            onVideoProgress: (p) {
              if (mounted) setState(() => _videoProgress = p);
            },
          );
      if (mounted) {
        context.pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Your post is live!',
                style: TextStyle(
                    fontFamily: 'Nunito',
                    fontWeight: FontWeight.w600,
                    color: Colors.white)),
            backgroundColor: NewPalette.primary,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        );
      }
    } catch (e) {
      setState(() {
        _posting = false;
        _videoProgress = null;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Error: $e'), backgroundColor: Colors.redAccent),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    NewPalette.sync(context);
    final userAsync = ref.watch(currentUserProvider);
    final canPost = !_posting && (_ctrl.text.trim().isNotEmpty || _hasMedia);

    return Scaffold(
      backgroundColor: NewPalette.background,
      appBar: AppBar(
        backgroundColor: NewPalette.background,
        elevation: 0,
        leadingWidth: 54,
        leading: Center(
          child: GestureDetector(
            onTap: () => context.pop(),
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: NewPalette.background,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: NewPalette.border),
              ),
              child:
                  Icon(Icons.close_rounded, color: NewPalette.white, size: 18),
            ),
          ),
        ),
        titleSpacing: 0,
        title: Text(
          'New Post',
          style: TextStyle(
            fontFamily: 'Nunito',
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: NewPalette.white,
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: NewPalette.border),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16, top: 12, bottom: 12),
            child: GestureDetector(
              onTap: canPost ? _post : null,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: canPost ? NewPalette.primary : NewPalette.primarySoft,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: canPost ? Colors.transparent : NewPalette.border,
                    width: 1,
                  ),
                ),
                child: _posting
                    ? (_videoProgress != null
                        ? Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  value: _videoProgress! > 0
                                      ? _videoProgress
                                      : null,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                _videoProgress! < 1.0
                                    ? '${(_videoProgress! * 100).clamp(0, 99).toStringAsFixed(0)}%'
                                    : 'Posting',
                                style: const TextStyle(
                                  fontFamily: 'Nunito',
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          )
                        : const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          ))
                    : Text(
                        'Post',
                        style: TextStyle(
                          fontFamily: 'Nunito',
                          color: canPost ? Colors.white : NewPalette.textMuted,
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    userAsync.when(
                      loading: () => const SizedBox.shrink(),
                      error: (_, __) => const SizedBox.shrink(),
                      data: (user) {
                        if (user == null) return const SizedBox.shrink();
                        return Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: NewPalette.background,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: NewPalette.border),
                          ),
                          child: Row(
                            children: [
                              WAvatar(
                                pseudonym: user.pseudonym,
                                colorIndex: user.avatarColorIndex,
                                size: 36,
                                showRing: false,
                              ),
                              const SizedBox(width: 12),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    user.pseudonym,
                                    style: TextStyle(
                                      fontFamily: 'Nunito',
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: NewPalette.white,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Posting anonymously',
                                    style: TextStyle(
                                        fontSize: 11,
                                        color: NewPalette.surfaceMuted),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: _ctrl,
                      maxLines: null,
                      minLines: 6,
                      inputFormatters: [ByteLengthLimitingFormatter(_maxLen)],
                      buildCounter: (_,
                              {required currentLength,
                              required isFocused,
                              maxLength}) =>
                          null,
                      onChanged: (_) => setState(() {}),
                      style: TextStyle(
                          fontSize: 14, color: NewPalette.white, height: 1.5),
                      decoration: InputDecoration(
                        hintText:
                            "What's on your mind? Be honest. Be free. Be anonymous.",
                        hintStyle: TextStyle(
                            color: NewPalette.surfaceMuted,
                            height: 1.5,
                            fontSize: 14),
                        filled: true,
                        fillColor: NewPalette.background,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide(color: NewPalette.border),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide(color: NewPalette.border),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide:
                              BorderSide(color: NewPalette.primary, width: 1.2),
                        ),
                        contentPadding: const EdgeInsets.all(14),
                      ),
                    ),
                    if (_hasMedia) ...[
                      const SizedBox(height: 12),
                      Stack(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: (_video != null || _webVideo != null)
                                ? SizedBox(
                                    width: double.infinity,
                                    height: 200,
                                    child: (_videoPreviewCtrl != null &&
                                            _videoPreviewCtrl!
                                                .value.isInitialized)
                                        ? FittedBox(
                                            fit: BoxFit.cover,
                                            child: SizedBox(
                                              width: _videoPreviewCtrl!
                                                  .value.size.width,
                                              height: _videoPreviewCtrl!
                                                  .value.size.height,
                                              child: VideoPlayer(
                                                  _videoPreviewCtrl!),
                                            ),
                                          )
                                        : Container(
                                            color: NewPalette.primarySoft,
                                            child: Center(
                                                child:
                                                    CircularProgressIndicator(
                                                        color: NewPalette
                                                            .primary)),
                                          ),
                                  )
                                : _gifUrl != null
                                    ? CachedNetworkImage(
                                        imageUrl: _gifUrl!,
                                        width: double.infinity,
                                        height: 200,
                                        fit: BoxFit.cover,
                                        placeholder: (_, __) => Container(
                                            height: 200,
                                            color: NewPalette.primarySoft,
                                            child: Center(
                                                child:
                                                    CircularProgressIndicator(
                                                        color: NewPalette
                                                            .primary))),
                                        errorWidget: (_, __, ___) => Container(
                                            height: 200,
                                            color: NewPalette.primarySoft),
                                      )
                                    : kIsWeb
                                        ? Image.memory(_webImage!,
                                            width: double.infinity,
                                            height: 200,
                                            fit: BoxFit.cover)
                                        : Image.file(_image!,
                                            width: double.infinity,
                                            height: 200,
                                            fit: BoxFit.cover),
                          ),
                          if (_gifUrl != null)
                            Positioned(
                              bottom: 8,
                              left: 8,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: Colors.black.withOpacity(0.65),
                                  borderRadius: BorderRadius.circular(4),
                                  border: Border.all(color: Colors.white),
                                ),
                                child: const Text('GIF',
                                    style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 9,
                                        fontWeight: FontWeight.w700,
                                        fontFamily: 'Nunito')),
                              ),
                            ),
                          if (_video != null || _webVideo != null)
                            Positioned(
                              bottom: 8,
                              left: 8,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: Colors.black.withOpacity(0.65),
                                  borderRadius: BorderRadius.circular(4),
                                  border: Border.all(color: Colors.white),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.play_arrow_rounded,
                                        size: 12, color: Colors.white),
                                    Text('VIDEO',
                                        style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 9,
                                            fontWeight: FontWeight.w700,
                                            fontFamily: 'Nunito')),
                                  ],
                                ),
                              ),
                            ),
                          Positioned(
                            top: 8,
                            right: 8,
                            child: GestureDetector(
                              onTap: _clearMedia,
                              child: Container(
                                padding: const EdgeInsets.all(5),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Colors.black.withOpacity(0.65),
                                ),
                                child: const Icon(Icons.close_rounded,
                                    size: 16, color: Colors.white),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 20),
                    Text(
                      'Choose Community',
                      style: TextStyle(
                          fontFamily: 'Nunito',
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: NewPalette.surfaceMuted),
                    ),
                    const SizedBox(height: 10),
                    ref.watch(communitiesStreamProvider).when(
                          loading: () => SizedBox(
                            height: 38,
                            child: Center(
                                child: CircularProgressIndicator(
                                    strokeWidth: 2, color: NewPalette.primary)),
                          ),
                          error: (err, _) => Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Text('Failed to load communities: $err',
                                style: const TextStyle(
                                    color: Colors.redAccent, fontSize: 12)),
                          ),
                          data: (liveCommunities) {
                            final selectedCommunity = liveCommunities.where(
                              (c) => c['id'] == _communityId,
                            );

                            if (selectedCommunity.isNotEmpty &&
                                _communityName !=
                                    selectedCommunity.first['name']) {
                              WidgetsBinding.instance.addPostFrameCallback((_) {
                                if (mounted) {
                                  setState(() {
                                    _communityName = selectedCommunity
                                        .first['name'] as String;
                                  });
                                }
                              });
                            }
                            return SizedBox(
                              height: 38,
                              child: ListView.builder(
                                scrollDirection: Axis.horizontal,
                                itemCount: liveCommunities.length,
                                itemBuilder: (ctx, i) {
                                  final c = liveCommunities[i];
                                  final isSelected = _communityId == c['id'];

                                  return GestureDetector(
                                    onTap: () => setState(() {
                                      _communityId = c['id'] as String;
                                      _communityName = c['name'] as String;
                                    }),
                                    child: Container(
                                      margin: const EdgeInsets.only(right: 8),
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 12, vertical: 6),
                                      decoration: BoxDecoration(
                                        color: isSelected
                                            ? NewPalette.primarySoft
                                            : NewPalette.background,
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(
                                          color: isSelected
                                              ? NewPalette.primary
                                              : NewPalette.border,
                                          width: isSelected ? 1.4 : 1,
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          Text(c['icon'] as String,
                                              style: const TextStyle(
                                                  fontSize: 13)),
                                          const SizedBox(width: 6),
                                          Text(
                                            c['name'] as String,
                                            style: TextStyle(
                                              fontFamily: 'Nunito',
                                              fontSize: 12,
                                              color: isSelected
                                                  ? NewPalette.white
                                                  : NewPalette.surfaceMuted,
                                              fontWeight: isSelected
                                                  ? FontWeight.w700
                                                  : FontWeight.w500,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
                            );
                          },
                        ),
                  ],
                ),
              ),
            ),

            // Bottom toolbar
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: NewPalette.background,
                border: Border(top: BorderSide(color: NewPalette.border)),
              ),
              child: Row(
                children: [
                  _ToolBtn(
                      icon: Icons.image_outlined,
                      label: 'Image',
                      onTap: _pickImage),
                  const SizedBox(width: 8),
                  _ToolBtn(
                      icon: Icons.videocam_outlined,
                      label: 'Video',
                      onTap: _pickVideo),
                  const SizedBox(width: 8),
                  _ToolBtn(
                      icon: Icons.gif_box_outlined,
                      label: 'GIF',
                      onTap: _pickGif),
                  const Spacer(),
                  SizedBox(
                    width: 32,
                    height: 32,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        CircularProgressIndicator(
                          value: (utf8.encode(_ctrl.text).length / _maxLen)
                              .clamp(0.0, 1.0),
                          strokeWidth: 2.5,
                          backgroundColor: NewPalette.border,
                          color: _remaining < 50
                              ? _counterColor
                              : NewPalette.primary,
                        ),
                        if (_remaining < 50)
                          Text(
                            '$_remaining',
                            style: TextStyle(
                                fontSize: 9,
                                color: _counterColor,
                                fontWeight: FontWeight.w700),
                          ),
                      ],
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

  @override
  void dispose() {
    _ctrl.dispose();
    _videoPreviewCtrl?.dispose();
    super.dispose();
  }
}

class _ToolBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _ToolBtn(
      {required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    NewPalette.sync(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: NewPalette.background,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: NewPalette.border),
        ),
        child: Row(
          children: [
            Icon(icon, size: 16, color: NewPalette.white),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                  fontFamily: 'Nunito',
                  fontSize: 12,
                  color: NewPalette.white,
                  fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}

class ByteLengthLimitingFormatter extends TextInputFormatter {
  final int maxBytes;
  ByteLengthLimitingFormatter(this.maxBytes);

  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    if (utf8.encode(newValue.text).length <= maxBytes) {
      return newValue;
    }
    return oldValue;
  }
}
