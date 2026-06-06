import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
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
  final _imagePicker = ImagePicker();
  final List<_MediaCollection> _collections = [];
  AssetPathEntity? _album;
  final List<AssetEntity> _assets = [];
  CreatorMedia? _highlightedMedia;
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
      _highlightedMedia = null;
      _album = null;
      _collections.clear();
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

      final collections = await _loadMediaCollections().timeout(
        _galleryLoadTimeout,
      );
      if (!mounted) return;
      if (collections.isEmpty) {
        setState(() {
          _isLoading = false;
          _error = 'No photos or videos found.';
          _errorActionLabel = 'Refresh';
        });
        return;
      }

      _collections.addAll(collections);
      _album = collections.first.album;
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
        if (_highlightedMedia == null && items.isNotEmpty) {
          final first = CreatorMedia.asset(items.first);
          _highlightedMedia = first;
        }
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

  Future<void> _selectCollection(_MediaCollection collection) async {
    if (collection.album == _album) return;
    setState(() {
      _album = collection.album;
      _assets.clear();
      _page = 0;
      _hasMore = true;
      _error = null;
      _errorActionLabel = 'Try again';
    });
    await _loadMore();
  }

  void _toggleAsset(AssetEntity asset) {
    setState(() {
      _highlightedMedia = CreatorMedia.asset(asset);
    });
  }

  Future<void> _openCamera() async {
    var mode = await _chooseCaptureMode();
    while (mode != null && mounted) {
      final captured = await _captureMedia(mode);
      if (!mounted || captured == null) return;

      final decision = await Navigator.of(context).push<_CaptureDecision>(
        MaterialPageRoute<_CaptureDecision>(
          builder: (_) => _CaptureConfirmationScreen(media: captured),
        ),
      );
      if (!mounted || decision == null) return;
      if (decision == _CaptureDecision.retake) continue;

      setState(() {
        _highlightedMedia = captured;
      });
      return;
    }
  }

  Future<_CaptureMode?> _chooseCaptureMode() {
    return showModalBottomSheet<_CaptureMode>(
      context: context,
      backgroundColor: const Color(0xFF11151D),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                const SizedBox(height: 18),
                _CaptureModeTile(
                  icon: Icons.photo_camera_rounded,
                  title: 'Take photo',
                  onTap: () => Navigator.of(context).pop(_CaptureMode.photo),
                ),
                _CaptureModeTile(
                  icon: Icons.videocam_rounded,
                  title: 'Record video',
                  onTap: () => Navigator.of(context).pop(_CaptureMode.video),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<CreatorMedia?> _captureMedia(_CaptureMode mode) async {
    try {
      final file = mode == _CaptureMode.video
          ? await _imagePicker.pickVideo(source: ImageSource.camera)
          : await _imagePicker.pickImage(source: ImageSource.camera);
      if (file == null) return null;
      return CreatorMedia.capture(
        file,
        type: mode == _CaptureMode.video ? AssetType.video : AssetType.image,
      );
    } catch (_) {
      if (!mounted) return null;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Camera could not be opened.')),
      );
      return null;
    }
  }

  void _openDetails() {
    final selected = _highlightedMedia;
    if (selected == null) return;
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => CreatePostDetailsScreen(
          media: selected,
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
              onTrailing: _highlightedMedia == null ? null : _openDetails,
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
                          child: _MediaPreview(media: _highlightedMedia),
                        ),
                        _CollectionStrip(
                          collections: _collections,
                          activeAlbum: _album,
                          onSelected: _selectCollection,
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
                                1 + _assets.length + (_isLoadingMore ? 3 : 0),
                            itemBuilder: (context, index) {
                              if (index == 0) {
                                return _CameraTile(onTap: _openCamera);
                              }
                              final assetIndex = index - 1;
                              if (assetIndex >= _assets.length) {
                                return const DecoratedBox(
                                  decoration: BoxDecoration(
                                    color: Color(0xFF141820),
                                  ),
                                );
                              }
                              final asset = _assets[assetIndex];
                              return _GalleryTile(
                                asset: asset,
                                selected:
                                    asset.id == _highlightedMedia?.asset?.id,
                                onTap: () => _toggleAsset(asset),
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
    required this.media,
    required this.repository,
    required this.onPublished,
  });

  final CreatorMedia media;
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

    final file = await widget.media.file();
    if (file == null) {
      setState(() => _error = 'The selected media could not be read.');
      return;
    }

    final fileName = await widget.media.fileName();
    final contentType = await widget.media.contentType(fileName);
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
          ? (widget.media.isVideo ? 'New video post' : 'New photo post')
          : _titleFromCaption(caption);
      final draft = DiscoverCreatePostDraft(
        title: title,
        body: caption,
        bodyJson: _bodyJsonFromText(caption),
        format: widget.media.isVideo ? 'VIDEO' : 'IMAGE',
        formatLabel: widget.media.isVideo ? 'Video Post' : 'Photo Post',
        tone: 'CYAN',
        mediaKind: widget.media.isVideo ? 'VIDEO' : 'IMAGE',
        mediaTitle: title,
        mediaMeta: fileName,
        mediaAspectRatio: widget.media.aspectRatioLabel,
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
                    child: _DetailsPreview(media: widget.media),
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
                    value: widget.media.isVideo ? 'Video Post' : 'Photo Post',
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

class _MediaPreview extends StatefulWidget {
  const _MediaPreview({required this.media});

  final CreatorMedia? media;

  @override
  State<_MediaPreview> createState() => _MediaPreviewState();
}

class _MediaPreviewState extends State<_MediaPreview> {
  VideoPlayerController? _controller;
  Future<void>? _future;

  @override
  void initState() {
    super.initState();
    _setupVideo();
  }

  @override
  void didUpdateWidget(covariant _MediaPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.media?.id == widget.media?.id) return;
    _controller?.dispose();
    _controller = null;
    _future = null;
    _setupVideo();
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _setupVideo() async {
    final media = widget.media;
    if (media == null || !media.isVideo) return;
    final file = await media.file();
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
    final media = widget.media;
    if (media == null) {
      return const DecoratedBox(
        decoration: BoxDecoration(color: Colors.black),
        child: Center(child: Icon(Icons.image_outlined, color: Colors.white54)),
      );
    }

    if (!media.isVideo) {
      return ColoredBox(
        color: Colors.black,
        child: Center(
          child: _MediaImage(media: media, fit: BoxFit.contain),
        ),
      );
    }

    final controller = _controller;
    if (controller == null) {
      return ColoredBox(
        color: Colors.black,
        child: Center(
          child: _MediaImage(media: media, fit: BoxFit.contain),
        ),
      );
    }

    return FutureBuilder<void>(
      future: _future,
      builder: (context, _) {
        if (!controller.value.isInitialized) {
          return ColoredBox(
            color: Colors.black,
            child: Center(
              child: _MediaImage(media: media, fit: BoxFit.contain),
            ),
          );
        }
        return ColoredBox(
          color: Colors.black,
          child: Center(
            child: AspectRatio(
              aspectRatio: controller.value.aspectRatio,
              child: VideoPlayer(controller),
            ),
          ),
        );
      },
    );
  }
}

class _MediaImage extends StatelessWidget {
  const _MediaImage({required this.media, required this.fit});

  final CreatorMedia media;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final asset = media.asset;
    if (asset != null) {
      return _AssetThumbnail(asset: asset, size: 900, fit: fit);
    }
    final file = media.capturedFile;
    if (file == null) return const SizedBox.shrink();
    return Image.file(File(file.path), fit: fit);
  }
}

class _CollectionStrip extends StatelessWidget {
  const _CollectionStrip({
    required this.collections,
    required this.activeAlbum,
    required this.onSelected,
  });

  final List<_MediaCollection> collections;
  final AssetPathEntity? activeAlbum;
  final ValueChanged<_MediaCollection> onSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 58,
      color: const Color(0xFF080B10),
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        scrollDirection: Axis.horizontal,
        itemBuilder: (context, index) {
          final collection = collections[index];
          final active = collection.album == activeAlbum;
          return ChoiceChip(
            selected: active,
            onSelected: (_) => onSelected(collection),
            avatar: Icon(
              collection.icon,
              size: 18,
              color: active ? Colors.black : Colors.white70,
            ),
            label: Text(collection.label),
            labelStyle: AppTextStyles.labelLarge.copyWith(
              color: active ? Colors.black : Colors.white,
              fontWeight: FontWeight.w800,
              letterSpacing: 0,
            ),
            backgroundColor: Colors.white.withValues(alpha: 0.10),
            selectedColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(999),
              side: BorderSide(color: active ? Colors.white : Colors.white24),
            ),
          );
        },
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemCount: collections.length,
      ),
    );
  }
}

class _CameraTile extends StatelessWidget {
  const _CameraTile({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: DecoratedBox(
        decoration: const BoxDecoration(color: Color(0xFF141820)),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: const BoxDecoration(
                color: Color(0xFF7C8CFF),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.photo_camera_rounded,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Camera',
              style: AppTextStyles.labelMedium.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                letterSpacing: 0,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CaptureModeTile extends StatelessWidget {
  const _CaptureModeTile({
    required this.icon,
    required this.title,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      leading: Icon(icon, color: Colors.white),
      title: Text(
        title,
        style: AppTextStyles.titleMedium.copyWith(
          color: Colors.white,
          fontWeight: FontWeight.w800,
          letterSpacing: 0,
        ),
      ),
    );
  }
}

class _CaptureConfirmationScreen extends StatelessWidget {
  const _CaptureConfirmationScreen({required this.media});

  final CreatorMedia media;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          children: [
            SizedBox(
              height: 58,
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const Icon(
                      Icons.arrow_back_rounded,
                      color: Colors.white,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      'Preview',
                      style: AppTextStyles.titleLarge.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(child: _MediaPreview(media: media)),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 22),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () =>
                          Navigator.of(context).pop(_CaptureDecision.retake),
                      icon: const Icon(Icons.close_rounded),
                      label: const Text('Retake'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Colors.white54),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () =>
                          Navigator.of(context).pop(_CaptureDecision.use),
                      icon: const Icon(Icons.check_rounded),
                      label: const Text('Use Media'),
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF7C8CFF),
                        foregroundColor: Colors.white,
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
          if (selected) ...[
            DecoratedBox(
              decoration: BoxDecoration(
                border: Border.all(color: const Color(0xFF7C8CFF), width: 3),
              ),
            ),
            Positioned(
              top: 6,
              right: 6,
              child: Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  color: const Color(0xFF7C8CFF),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 1.6),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.36),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.check_rounded,
                  color: Colors.white,
                  size: 18,
                  weight: 900,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _AssetThumbnail extends StatefulWidget {
  const _AssetThumbnail({
    required this.asset,
    required this.size,
    required this.fit,
  });

  final AssetEntity asset;
  final int size;
  final BoxFit fit;

  @override
  State<_AssetThumbnail> createState() => _AssetThumbnailState();
}

class _AssetThumbnailState extends State<_AssetThumbnail> {
  late Future<Uint8List?> _thumbnailFuture;

  @override
  void initState() {
    super.initState();
    _thumbnailFuture = _loadThumbnail();
  }

  @override
  void didUpdateWidget(covariant _AssetThumbnail oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.asset.id == widget.asset.id &&
        oldWidget.size == widget.size) {
      return;
    }
    _thumbnailFuture = _loadThumbnail();
  }

  Future<Uint8List?> _loadThumbnail() {
    return widget.asset.thumbnailDataWithSize(
      ThumbnailSize.square(widget.size),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Uint8List?>(
      future: _thumbnailFuture,
      builder: (context, snapshot) {
        final data = snapshot.data;
        if (data == null) {
          return const DecoratedBox(
            decoration: BoxDecoration(color: Color(0xFF20242C)),
          );
        }
        return Image.memory(data, fit: widget.fit);
      },
    );
  }
}

class _DetailsPreview extends StatefulWidget {
  const _DetailsPreview({required this.media});

  final CreatorMedia media;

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
    if (!widget.media.isVideo) return;
    final file = await widget.media.file();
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
    if (!widget.media.isVideo) {
      return AspectRatio(
        aspectRatio: widget.media.aspectRatio,
        child: _MediaImage(media: widget.media, fit: BoxFit.cover),
      );
    }

    final controller = _controller;
    if (controller == null) {
      return AspectRatio(
        aspectRatio: widget.media.aspectRatio,
        child: _MediaImage(media: widget.media, fit: BoxFit.cover),
      );
    }

    return FutureBuilder<void>(
      future: _future,
      builder: (context, _) {
        if (!controller.value.isInitialized) {
          return AspectRatio(
            aspectRatio: widget.media.aspectRatio,
            child: _MediaImage(media: widget.media, fit: BoxFit.cover),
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

enum _CaptureMode { photo, video }

enum _CaptureDecision { use, retake }

class CreatorMedia {
  CreatorMedia.asset(AssetEntity value)
    : asset = value,
      capturedFile = null,
      type = value.type,
      id = 'asset:${value.id}';

  CreatorMedia.capture(XFile value, {required this.type})
    : asset = null,
      capturedFile = value,
      id = 'capture:${value.path}:${DateTime.now().microsecondsSinceEpoch}';

  final AssetEntity? asset;
  final XFile? capturedFile;
  final AssetType type;
  final String id;

  bool get isVideo => type == AssetType.video;

  double get aspectRatio {
    final value = asset;
    if (value == null || value.width <= 0 || value.height <= 0) {
      return isVideo ? 9 / 16 : 1;
    }
    return value.width / value.height;
  }

  String get aspectRatioLabel {
    final value = asset;
    if (value == null || value.width <= 0 || value.height <= 0) {
      return isVideo ? '9/16' : '1/1';
    }
    return value.width >= value.height ? '1/1' : '9/16';
  }

  Future<File?> file() async {
    final value = asset;
    if (value != null) return await value.originFile ?? await value.file;
    final captured = capturedFile;
    if (captured == null) return null;
    return File(captured.path);
  }

  Future<String> fileName() async {
    final value = asset;
    if (value != null) {
      final title = value.title?.trim().isNotEmpty == true
          ? value.title!.trim()
          : await value.titleAsync;
      if (title.trim().isNotEmpty) return title.trim();
    }

    final captured = capturedFile;
    if (captured != null) {
      final name = captured.name.trim();
      if (name.isNotEmpty) return name;
    }

    return isVideo ? 'tierloom-video.mp4' : 'tierloom-photo.jpg';
  }

  Future<String?> contentType(String fileName) async {
    final value = asset;
    final assetMime = value == null
        ? null
        : value.mimeType ?? await value.mimeTypeAsync;
    final capturedMime = capturedFile?.mimeType;
    final mime = assetMime ?? capturedMime;
    if (_isSupportedMime(mime)) return mime;
    final lower = fileName.toLowerCase();
    if (lower.endsWith('.jpg') || lower.endsWith('.jpeg')) return 'image/jpeg';
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.heic')) return 'image/heic';
    if (lower.endsWith('.mp4')) return 'video/mp4';
    if (lower.endsWith('.mov')) return 'video/quicktime';
    return isVideo ? 'video/mp4' : 'image/jpeg';
  }
}

class _MediaCollection {
  const _MediaCollection({
    required this.label,
    required this.album,
    required this.icon,
  });

  final String label;
  final AssetPathEntity album;
  final IconData icon;
}

Future<List<_MediaCollection>> _loadMediaCollections() async {
  final common = await PhotoManager.getAssetPathList(
    hasAll: true,
    onlyAll: false,
    type: RequestType.common,
  );
  final videos = await PhotoManager.getAssetPathList(
    onlyAll: true,
    type: RequestType.video,
  );
  final photos = await PhotoManager.getAssetPathList(
    onlyAll: true,
    type: RequestType.image,
  );

  final collections = <_MediaCollection>[];
  final seen = <String>{};

  void add(String label, AssetPathEntity? album, IconData icon) {
    if (album == null || !seen.add('${album.id}:${album.type}')) return;
    collections.add(_MediaCollection(label: label, album: album, icon: icon));
  }

  add(
    'Recent',
    _firstAlbumOrNull(common.where((album) => album.isAll)),
    Icons.history,
  );
  add(
    'Videos',
    _firstAlbumOrNull(videos.where((album) => album.isAll)),
    Icons.play_circle_outline_rounded,
  );
  add(
    'Photos',
    _firstAlbumOrNull(photos.where((album) => album.isAll)),
    Icons.image_outlined,
  );

  final nativeAlbums = common.where((album) => !album.isAll).toList()
    ..sort(_compareNativeAlbums);
  for (final album in nativeAlbums) {
    add(_friendlyAlbumName(album.name), album, _albumIcon(album.name));
  }

  return collections;
}

AssetPathEntity? _firstAlbumOrNull(Iterable<AssetPathEntity> albums) {
  final iterator = albums.iterator;
  return iterator.moveNext() ? iterator.current : null;
}

int _compareNativeAlbums(AssetPathEntity a, AssetPathEntity b) {
  final priority = <String>[
    'favorites',
    'camera',
    'reels',
    'videos',
    'screenshots',
    'downloads',
  ];
  int score(AssetPathEntity album) {
    final normalized = album.name.toLowerCase();
    final index = priority.indexWhere(normalized.contains);
    return index < 0 ? priority.length : index;
  }

  final scoreA = score(a);
  final scoreB = score(b);
  if (scoreA != scoreB) return scoreA.compareTo(scoreB);
  return a.name.toLowerCase().compareTo(b.name.toLowerCase());
}

String _friendlyAlbumName(String name) {
  final trimmed = name.trim();
  if (trimmed.isEmpty) return 'Album';
  final lower = trimmed.toLowerCase();
  if (lower == 'recent' || lower == 'recents') return 'Recent';
  if (lower.contains('screenshot')) return 'Screenshots';
  if (lower.contains('download')) return 'Downloads';
  if (lower.contains('camera')) return 'Camera';
  if (lower.contains('favorite')) return 'Favorites';
  if (lower.contains('video')) return 'Videos';
  if (lower.contains('reel')) return 'Reels';
  return trimmed;
}

IconData _albumIcon(String name) {
  final lower = name.toLowerCase();
  if (lower.contains('favorite')) return Icons.favorite_border_rounded;
  if (lower.contains('camera')) return Icons.photo_camera_outlined;
  if (lower.contains('download')) return Icons.download_rounded;
  if (lower.contains('screenshot')) return Icons.screenshot_rounded;
  if (lower.contains('video') || lower.contains('reel')) {
    return Icons.movie_creation_outlined;
  }
  return Icons.photo_library_outlined;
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

String _durationLabel(int seconds) {
  final minutes = seconds ~/ 60;
  final secs = seconds % 60;
  return '$minutes:${secs.toString().padLeft(2, '0')}';
}
