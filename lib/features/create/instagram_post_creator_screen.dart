import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:video_player/video_player.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_text_styles.dart';
import '../auth/data/auth_session_store.dart';
import '../discover/data/discover_api_service.dart';
import '../discover/data/discover_models.dart';
import '../discover/utils/discover_colors.dart';
import '../discover/widgets/discover_avatar.dart';

class InstagramPostCreatorScreen extends StatefulWidget {
  const InstagramPostCreatorScreen({super.key, required this.repository});

  final DiscoverFeedRepository repository;

  @override
  State<InstagramPostCreatorScreen> createState() =>
      _InstagramPostCreatorScreenState();
}

class _InstagramPostCreatorScreenState
    extends State<InstagramPostCreatorScreen> {
  static const _pageSize = 60;
  static const _galleryLoadTimeout = Duration(seconds: 10);

  final _scrollController = ScrollController();
  AssetPathEntity? _album;
  final List<AssetEntity> _assets = [];
  AssetEntity? _selected;
  int _page = 0;
  bool _isLoading = true;
  bool _isLoadingMore = false;
  bool _hasMore = true;
  String? _error;
  String _errorActionLabel = 'Try again';

  @override
  void initState() {
    super.initState();
    _loadGallery();
    _scrollController.addListener(_maybeLoadMore);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_maybeLoadMore);
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadGallery() async {
    setState(() {
      _isLoading = true;
      _error = null;
      _errorActionLabel = 'Try again';
      _page = 0;
      _hasMore = true;
      _assets.clear();
      _selected = null;
      _album = null;
    });

    try {
      final permission = await PhotoManager.requestPermissionExtend().timeout(
        _galleryLoadTimeout,
      );
      if (!mounted) return;
      if (!permission.hasAccess) {
        setState(() {
          _isLoading = false;
          _error = 'Allow gallery access to select photos and videos.';
          _errorActionLabel = 'Allow gallery access';
        });
        return;
      }

      final albums = await PhotoManager.getAssetPathList(
        onlyAll: true,
        type: RequestType.common,
      ).timeout(_galleryLoadTimeout);
      if (!mounted) return;
      if (albums.isEmpty) {
        setState(() {
          _isLoading = false;
          _error = 'No photos or videos found.';
          _errorActionLabel = 'Refresh';
        });
        return;
      }

      _album = albums.first;
      await _loadMore();
      if (mounted) setState(() => _isLoading = false);
    } on TimeoutException {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _error =
            'Gallery access is taking too long. Please check photo permissions and try again.';
        _errorActionLabel = 'Try again';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _error = 'Could not load your gallery. Please try again.';
        _errorActionLabel = 'Try again';
      });
    }
  }

  Future<void> _loadMore() async {
    final album = _album;
    if (album == null || _isLoadingMore || !_hasMore) return;

    setState(() => _isLoadingMore = true);
    try {
      final items = await album
          .getAssetListPaged(page: _page, size: _pageSize)
          .timeout(_galleryLoadTimeout);
      if (!mounted) return;
      setState(() {
        _assets.addAll(items);
        _selected ??= items.isEmpty ? null : items.first;
        _page += 1;
        _hasMore = items.length == _pageSize;
      });
    } on TimeoutException {
      if (!mounted) return;
      setState(() {
        _error = 'Gallery items are taking too long to load. Please try again.';
        _errorActionLabel = 'Try again';
        _hasMore = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not load gallery items. Please try again.';
        _errorActionLabel = 'Try again';
        _hasMore = false;
      });
    } finally {
      if (mounted) setState(() => _isLoadingMore = false);
    }
  }

  void _maybeLoadMore() {
    if (!_scrollController.hasClients || _isLoadingMore || !_hasMore) return;
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 500) {
      _loadMore();
    }
  }

  void _openDetails() {
    final selected = _selected;
    if (selected == null) return;
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => CreatePostDetailsScreen(
          asset: selected,
          repository: widget.repository,
          onPublished: (post) {
            Navigator.of(context).pop();
            Navigator.of(context).pop(post);
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF080B10),
      body: SafeArea(
        child: Column(
          children: [
            _CreatorTopBar(
              title: 'New post',
              trailingLabel: 'Next',
              dark: true,
              onClose: () => Navigator.of(context).maybePop(),
              onTrailing: _selected == null ? null : _openDetails,
            ),
            Expanded(
              child: _isLoading
                  ? const Center(
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : _error != null
                  ? _PermissionState(
                      message: _error!,
                      actionLabel: _errorActionLabel,
                      onRetry: _loadGallery,
                    )
                  : Column(
                      children: [
                        AspectRatio(
                          aspectRatio: 1,
                          child: _AssetPreview(asset: _selected),
                        ),
                        _GalleryHeader(
                          title: _album?.name.isNotEmpty == true
                              ? _album!.name
                              : 'Recents',
                        ),
                        Expanded(
                          child: GridView.builder(
                            controller: _scrollController,
                            padding: EdgeInsets.zero,
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 3,
                                  mainAxisSpacing: 1,
                                  crossAxisSpacing: 1,
                                ),
                            itemCount:
                                _assets.length + (_isLoadingMore ? 3 : 0),
                            itemBuilder: (context, index) {
                              if (index >= _assets.length) {
                                return const DecoratedBox(
                                  decoration: BoxDecoration(
                                    color: Color(0xFF141820),
                                  ),
                                );
                              }
                              final asset = _assets[index];
                              return _GalleryTile(
                                asset: asset,
                                selected: asset.id == _selected?.id,
                                onTap: () => setState(() => _selected = asset),
                              );
                            },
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

class CreatePostDetailsScreen extends StatefulWidget {
  const CreatePostDetailsScreen({
    super.key,
    required this.asset,
    required this.repository,
    required this.onPublished,
  });

  final AssetEntity asset;
  final DiscoverFeedRepository repository;
  final ValueChanged<DiscoverPost> onPublished;

  @override
  State<CreatePostDetailsScreen> createState() =>
      _CreatePostDetailsScreenState();
}

class _CreatePostDetailsScreenState extends State<CreatePostDetailsScreen> {
  static const _captionLimit = 2200;

  final _captionController = TextEditingController();
  bool _allowComments = true;
  _PostVisibility _visibility = _PostVisibility.public;
  bool _isPublishing = false;
  double? _progress;
  String _progressLabel = '';
  String? _error;

  @override
  void dispose() {
    _captionController.dispose();
    super.dispose();
  }

  Future<void> _share() async {
    if (_isPublishing) return;

    final file = await widget.asset.originFile ?? await widget.asset.file;
    if (file == null) {
      setState(() => _error = 'The selected media could not be read.');
      return;
    }

    final fileName = await _assetFileName(widget.asset);
    final contentType = await _contentTypeForAsset(widget.asset, fileName);
    if (contentType == null) {
      setState(() => _error = 'This file type is not supported.');
      return;
    }

    setState(() {
      _isPublishing = true;
      _error = null;
      _progress = 0.12;
      _progressLabel = 'Preparing media...';
    });

    try {
      final caption = _captionController.text.trim();
      setState(() {
        _progress = 0.35;
        _progressLabel = 'Uploading media...';
      });
      final length = await file.length();
      final title = caption.isEmpty
          ? (widget.asset.type == AssetType.video
                ? 'New video post'
                : 'New photo post')
          : _titleFromCaption(caption);
      final draft = DiscoverCreatePostDraft(
        title: title,
        body: caption,
        bodyJson: _bodyJsonFromText(caption),
        format: widget.asset.type == AssetType.video ? 'VIDEO' : 'IMAGE',
        formatLabel: widget.asset.type == AssetType.video
            ? 'Video Post'
            : 'Photo Post',
        tone: 'CYAN',
        mediaKind: widget.asset.type == AssetType.video ? 'VIDEO' : 'IMAGE',
        mediaTitle: title,
        mediaMeta: fileName,
        mediaAspectRatio: _aspectRatioLabel(widget.asset),
        tags: _extractTags(caption),
        modes: const ['MOMENTUM'],
        attachment: DiscoverPostAttachment(
          path: file.path,
          fileName: fileName,
          contentType: contentType,
          contentLength: length,
        ),
      );

      setState(() {
        _progress = 0.82;
        _progressLabel = 'Publishing post...';
      });
      final post = await widget.repository.createPost(draft);
      if (!mounted) return;
      setState(() {
        _progress = 1;
        _progressLabel = 'Post published successfully.';
      });
      widget.onPublished(post);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _error = error.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'Post failed. Please try again later.');
    } finally {
      if (mounted) setState(() => _isPublishing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = DiscoverColors.of(context);
    final user = authSessionStore.user;

    return Scaffold(
      backgroundColor: colors.background,
      body: SafeArea(
        child: Column(
          children: [
            _CreatorTopBar(
              title: 'New post',
              trailingLabel: 'Share',
              dark: false,
              onClose: () => Navigator.of(context).maybePop(),
              onTrailing: _isPublishing ? null : _share,
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                children: [
                  if (user != null)
                    Row(
                      children: [
                        DiscoverAvatar(
                          name: user.displayName.isEmpty
                              ? user.username
                              : user.displayName,
                          imageUrl: user.avatarUrl,
                          size: 42,
                          colors: colors,
                          tone: DiscoverTone.cyan,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            user.displayName.isEmpty
                                ? '@${user.username}'
                                : user.displayName,
                            style: AppTextStyles.titleSmall.copyWith(
                              color: colors.textPrimary,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0,
                            ),
                          ),
                        ),
                      ],
                    ),
                  const SizedBox(height: 14),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: _DetailsPreview(asset: widget.asset),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _captionController,
                    maxLength: _captionLimit,
                    minLines: 3,
                    maxLines: 8,
                    decoration: InputDecoration(
                      hintText: 'Write a caption...',
                      filled: true,
                      fillColor: colors.searchFill,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(color: colors.border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(color: colors.border),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  _SettingsRow(
                    title: 'Post type',
                    value: widget.asset.type == AssetType.video
                        ? 'Video Post'
                        : 'Photo Post',
                  ),
                  const SizedBox(height: 8),
                  _VisibilityPicker(
                    value: _visibility,
                    onChanged: (value) {
                      if (value == null) return;
                      setState(() => _visibility = value);
                    },
                  ),
                  const SizedBox(height: 8),
                  SwitchListTile.adaptive(
                    value: _allowComments,
                    onChanged: (value) =>
                        setState(() => _allowComments = value),
                    title: const Text('Allow Comments'),
                    contentPadding: EdgeInsets.zero,
                  ),
                  if (_progress != null) ...[
                    const SizedBox(height: 12),
                    Text(_progressLabel),
                    const SizedBox(height: 8),
                    LinearProgressIndicator(value: _progress),
                  ],
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    _ErrorPanel(message: _error!),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CreatorTopBar extends StatelessWidget {
  const _CreatorTopBar({
    required this.title,
    required this.trailingLabel,
    required this.dark,
    required this.onClose,
    required this.onTrailing,
  });

  final String title;
  final String trailingLabel;
  final bool dark;
  final VoidCallback onClose;
  final VoidCallback? onTrailing;

  @override
  Widget build(BuildContext context) {
    final foreground = dark ? Colors.white : null;
    return SizedBox(
      height: 64,
      child: Row(
        children: [
          IconButton(
            onPressed: onClose,
            icon: Icon(Icons.close_rounded, color: foreground, size: 34),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              title,
              style: AppTextStyles.headlineSmall.copyWith(
                color: foreground,
                fontWeight: FontWeight.w900,
                letterSpacing: 0,
              ),
            ),
          ),
          TextButton(
            onPressed: onTrailing,
            child: Text(
              trailingLabel,
              style: AppTextStyles.titleMedium.copyWith(
                color: const Color(0xFF7C8CFF),
                fontWeight: FontWeight.w900,
                letterSpacing: 0,
              ),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
    );
  }
}

class _AssetPreview extends StatelessWidget {
  const _AssetPreview({required this.asset});

  final AssetEntity? asset;

  @override
  Widget build(BuildContext context) {
    final value = asset;
    if (value == null) {
      return const DecoratedBox(
        decoration: BoxDecoration(color: Colors.black),
        child: Center(child: Icon(Icons.image_outlined, color: Colors.white54)),
      );
    }
    return Stack(
      fit: StackFit.expand,
      children: [
        _AssetThumbnail(asset: value, size: 900, fit: BoxFit.cover),
        const _RuleOfThirdsOverlay(),
        if (value.type == AssetType.video)
          const Center(
            child: Icon(
              Icons.play_circle_outline_rounded,
              color: Colors.white,
              size: 68,
            ),
          ),
      ],
    );
  }
}

class _GalleryHeader extends StatelessWidget {
  const _GalleryHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 66,
      color: const Color(0xFF080B10),
      padding: const EdgeInsets.symmetric(horizontal: 18),
      child: Row(
        children: [
          Text(
            title,
            style: AppTextStyles.titleLarge.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              letterSpacing: 0,
            ),
          ),
          const SizedBox(width: 4),
          const Icon(Icons.keyboard_arrow_down_rounded, color: Colors.white),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              children: [
                const Icon(Icons.crop_square_rounded, color: Colors.white),
                const SizedBox(width: 6),
                Text(
                  'Select',
                  style: AppTextStyles.labelLarge.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GalleryTile extends StatelessWidget {
  const _GalleryTile({
    required this.asset,
    required this.selected,
    required this.onTap,
  });

  final AssetEntity asset;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Stack(
        fit: StackFit.expand,
        children: [
          _AssetThumbnail(asset: asset, size: 240, fit: BoxFit.cover),
          if (asset.type == AssetType.video)
            Positioned(
              right: 6,
              bottom: 5,
              child: Text(
                _durationLabel(asset.duration),
                style: AppTextStyles.labelMedium.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  shadows: const [Shadow(color: Colors.black, blurRadius: 6)],
                ),
              ),
            ),
          Positioned(
            top: 6,
            right: 6,
            child: Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: selected
                    ? const Color(0xFF7C8CFF)
                    : Colors.black.withValues(alpha: 0.36),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 1.4),
              ),
              child: selected
                  ? const Icon(
                      Icons.check_rounded,
                      color: Colors.white,
                      size: 16,
                    )
                  : null,
            ),
          ),
          if (selected)
            DecoratedBox(
              decoration: BoxDecoration(
                border: Border.all(color: const Color(0xFF7C8CFF), width: 3),
              ),
            ),
        ],
      ),
    );
  }
}

class _AssetThumbnail extends StatelessWidget {
  const _AssetThumbnail({
    required this.asset,
    required this.size,
    required this.fit,
  });

  final AssetEntity asset;
  final int size;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Uint8List?>(
      future: asset.thumbnailDataWithSize(ThumbnailSize.square(size)),
      builder: (context, snapshot) {
        final data = snapshot.data;
        if (data == null) {
          return const DecoratedBox(
            decoration: BoxDecoration(color: Color(0xFF20242C)),
          );
        }
        return Image.memory(data, fit: fit);
      },
    );
  }
}

class _DetailsPreview extends StatefulWidget {
  const _DetailsPreview({required this.asset});

  final AssetEntity asset;

  @override
  State<_DetailsPreview> createState() => _DetailsPreviewState();
}

class _DetailsPreviewState extends State<_DetailsPreview> {
  VideoPlayerController? _controller;
  Future<void>? _future;

  @override
  void initState() {
    super.initState();
    _setupVideo();
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _setupVideo() async {
    if (widget.asset.type != AssetType.video) return;
    final file = await widget.asset.file;
    if (!mounted || file == null) return;
    final controller = VideoPlayerController.file(file);
    _controller = controller;
    _future = controller.initialize().then((_) async {
      await controller.setLooping(true);
      await controller.setVolume(0);
      await controller.play();
      if (mounted) setState(() {});
    });
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    if (widget.asset.type != AssetType.video) {
      return AspectRatio(
        aspectRatio: _assetAspectRatio(widget.asset),
        child: _AssetThumbnail(
          asset: widget.asset,
          size: 900,
          fit: BoxFit.cover,
        ),
      );
    }

    final controller = _controller;
    if (controller == null) {
      return AspectRatio(
        aspectRatio: _assetAspectRatio(widget.asset),
        child: _AssetThumbnail(
          asset: widget.asset,
          size: 900,
          fit: BoxFit.cover,
        ),
      );
    }

    return FutureBuilder<void>(
      future: _future,
      builder: (context, _) {
        if (!controller.value.isInitialized) {
          return AspectRatio(
            aspectRatio: _assetAspectRatio(widget.asset),
            child: _AssetThumbnail(
              asset: widget.asset,
              size: 900,
              fit: BoxFit.cover,
            ),
          );
        }
        return AspectRatio(
          aspectRatio: controller.value.aspectRatio,
          child: VideoPlayer(controller),
        );
      },
    );
  }
}

class _RuleOfThirdsOverlay extends StatelessWidget {
  const _RuleOfThirdsOverlay();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(painter: _RuleOfThirdsPainter());
  }
}

class _RuleOfThirdsPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.black.withValues(alpha: 0.55)
      ..strokeWidth = 1;
    canvas.drawLine(
      Offset(size.width / 3, 0),
      Offset(size.width / 3, size.height),
      paint,
    );
    canvas.drawLine(
      Offset(size.width * 2 / 3, 0),
      Offset(size.width * 2 / 3, size.height),
      paint,
    );
    canvas.drawLine(
      Offset(0, size.height / 3),
      Offset(size.width, size.height / 3),
      paint,
    );
    canvas.drawLine(
      Offset(0, size.height * 2 / 3),
      Offset(size.width, size.height * 2 / 3),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _PermissionState extends StatelessWidget {
  const _PermissionState({
    required this.message,
    required this.actionLabel,
    required this.onRetry,
  });

  final String message;
  final String actionLabel;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.photo_library_outlined,
              color: Colors.white,
              size: 54,
            ),
            const SizedBox(height: 14),
            Text(
              message,
              textAlign: TextAlign.center,
              style: AppTextStyles.titleMedium.copyWith(
                color: Colors.white,
                letterSpacing: 0,
              ),
            ),
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: onRetry,
              style: OutlinedButton.styleFrom(foregroundColor: Colors.white),
              child: Text(actionLabel),
            ),
            TextButton(
              onPressed: () => unawaited(PhotoManager.openSetting()),
              child: const Text('Open settings'),
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingsRow extends StatelessWidget {
  const _SettingsRow({required this.title, required this.value});

  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(title),
      trailing: Text(value),
    );
  }
}

class _VisibilityPicker extends StatelessWidget {
  const _VisibilityPicker({required this.value, required this.onChanged});

  final _PostVisibility value;
  final ValueChanged<_PostVisibility?> onChanged;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<_PostVisibility>(
      initialValue: value,
      onChanged: onChanged,
      decoration: const InputDecoration(labelText: 'Visibility'),
      items: const [
        DropdownMenuItem(value: _PostVisibility.public, child: Text('Public')),
        DropdownMenuItem(
          value: _PostVisibility.followers,
          child: Text('Followers Only'),
        ),
      ],
    );
  }
}

class _ErrorPanel extends StatelessWidget {
  const _ErrorPanel({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF1F2),
        border: Border.all(color: const Color(0xFFFDA4AF)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        message,
        style: AppTextStyles.bodySmall.copyWith(
          color: const Color(0xFFBE123C),
          letterSpacing: 0,
        ),
      ),
    );
  }
}

enum _PostVisibility { public, followers }

Future<String> _assetFileName(AssetEntity asset) async {
  final title = asset.title?.trim().isNotEmpty == true
      ? asset.title!.trim()
      : await asset.titleAsync;
  if (title.trim().isNotEmpty) return title.trim();
  return asset.type == AssetType.video
      ? 'tierloom-video.mp4'
      : 'tierloom-photo.jpg';
}

Future<String?> _contentTypeForAsset(AssetEntity asset, String fileName) async {
  final mime = asset.mimeType ?? await asset.mimeTypeAsync;
  if (_isSupportedMime(mime)) return mime;
  final lower = fileName.toLowerCase();
  if (lower.endsWith('.jpg') || lower.endsWith('.jpeg')) return 'image/jpeg';
  if (lower.endsWith('.png')) return 'image/png';
  if (lower.endsWith('.heic')) return 'image/heic';
  if (lower.endsWith('.mp4')) return 'video/mp4';
  if (lower.endsWith('.mov')) return 'video/quicktime';
  return asset.type == AssetType.video ? 'video/mp4' : 'image/jpeg';
}

bool _isSupportedMime(String? value) {
  return const {
    'image/jpeg',
    'image/png',
    'image/heic',
    'video/mp4',
    'video/quicktime',
  }.contains(value);
}

String _titleFromCaption(String caption) {
  final collapsed = caption.replaceAll(RegExp(r'\s+'), ' ');
  return collapsed.length > 80 ? '${collapsed.substring(0, 80)}...' : collapsed;
}

Map<String, Object?> _bodyJsonFromText(String text) {
  if (text.trim().isEmpty) {
    return {'type': 'doc', 'content': <Object?>[]};
  }
  return {
    'type': 'doc',
    'content': [
      {
        'type': 'paragraph',
        'content': [
          {'type': 'text', 'text': text},
        ],
      },
    ],
  };
}

List<String> _extractTags(String text) {
  return RegExp(r'#([A-Za-z0-9_]+)')
      .allMatches(text)
      .map((match) => match.group(1)?.toLowerCase())
      .whereType<String>()
      .toSet()
      .toList();
}

String _aspectRatioLabel(AssetEntity asset) {
  final width = asset.width;
  final height = asset.height;
  if (width <= 0 || height <= 0) return '';
  return width >= height ? '1/1' : '9/16';
}

double _assetAspectRatio(AssetEntity asset) {
  if (asset.width <= 0 || asset.height <= 0) return 1;
  return asset.width / asset.height;
}

String _durationLabel(int seconds) {
  final minutes = seconds ~/ 60;
  final secs = seconds % 60;
  return '$minutes:${secs.toString().padLeft(2, '0')}';
}
