import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:video_player/video_player.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_text_styles.dart';
import '../discover/data/discover_api_service.dart';
import '../discover/data/discover_models.dart';
import '../spotlight/data/reel_api_service.dart';
import '../spotlight/data/reel_models.dart';

const _creatorBackground = Color(0xFF0B0F14);
const _creatorCard = Color(0xFF232730);
const _creatorBorder = Color(0x1FFFFFFF);
const _creatorPurple = Color(0xFF4F5BFF);
const _creatorViolet = Color(0xFF5B6CFF);
const _creatorText = Colors.white;
const _creatorMuted = Color(0xFFA4ABB7);

enum CreatorPublishTarget { discoverPost, spotlightReel }

class InstagramPostCreatorScreen extends StatefulWidget {
  const InstagramPostCreatorScreen({
    super.key,
    required this.repository,
    this.reelRepository,
    this.publishTarget = CreatorPublishTarget.discoverPost,
  });

  final DiscoverFeedRepository repository;
  final ReelFeedRepository? reelRepository;
  final CreatorPublishTarget publishTarget;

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

  bool get _isSpotlightReelTarget =>
      widget.publishTarget == CreatorPublishTarget.spotlightReel;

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
    var mode = _isSpotlightReelTarget
        ? _CaptureMode.video
        : await _chooseCaptureMode();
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
          reelRepository: widget.reelRepository,
          publishTarget: widget.publishTarget,
          onPublished: (result) {
            Navigator.of(context).pop();
            Navigator.of(context).pop(result);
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
              title: _isSpotlightReelTarget ? 'New reel' : 'New post',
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
    this.reelRepository,
    this.publishTarget = CreatorPublishTarget.discoverPost,
    required this.onPublished,
  });

  final CreatorMedia media;
  final DiscoverFeedRepository repository;
  final ReelFeedRepository? reelRepository;
  final CreatorPublishTarget publishTarget;
  final ValueChanged<Object> onPublished;

  @override
  State<CreatePostDetailsScreen> createState() =>
      _CreatePostDetailsScreenState();
}

class _CreatePostDetailsScreenState extends State<CreatePostDetailsScreen> {
  static const _captionLimit = 2200;

  final _captionController = TextEditingController();
  final _detailsScrollController = ScrollController();
  _PostVisibility _visibility = _PostVisibility.public;
  bool _allowLikes = true;
  bool _allowComments = true;
  bool _allowSharing = true;
  bool _isPublishing = false;
  double? _progress;
  String _progressLabel = '';
  String? _error;

  bool get _isSpotlightReelTarget =>
      widget.publishTarget == CreatorPublishTarget.spotlightReel;

  @override
  void initState() {
    super.initState();
    _captionController.addListener(_handleCaptionChanged);
  }

  @override
  void dispose() {
    _captionController.removeListener(_handleCaptionChanged);
    _captionController.dispose();
    _detailsScrollController.dispose();
    super.dispose();
  }

  void _handleCaptionChanged() => setState(() {});

  void _showPublishError(String message) {
    if (!mounted) return;
    setState(() {
      _error = message;
      _progress = null;
      _progressLabel = '';
    });
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(message)));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_detailsScrollController.hasClients) return;
      _detailsScrollController.animateTo(
        _detailsScrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOut,
      );
    });
  }

  void _insertCaptionToken(String token) {
    final value = _captionController.value;
    final needsSpace =
        value.text.isNotEmpty && !RegExp(r'\s$').hasMatch(value.text);
    final insertion = '${needsSpace ? ' ' : ''}$token ';
    final text = value.text.replaceRange(
      value.selection.start < 0 ? value.text.length : value.selection.start,
      value.selection.end < 0 ? value.text.length : value.selection.end,
      insertion,
    );
    final offset =
        (value.selection.start < 0
            ? value.text.length
            : value.selection.start) +
        insertion.length;
    _captionController.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: offset),
    );
  }

  Future<void> _openAudienceSelector() async {
    final selection = await Navigator.of(context).push<_PostVisibility>(
      MaterialPageRoute<_PostVisibility>(
        builder: (_) => _AudienceSelectionScreen(value: _visibility),
      ),
    );
    if (!mounted || selection == null) return;
    setState(() => _visibility = selection);
  }

  Future<void> _openMoreOptions() async {
    final result = await Navigator.of(context).push<_MoreOptionsResult>(
      MaterialPageRoute(
        builder: (_) => CreatePostMoreOptionsScreen(
          allowLikes: _allowLikes,
          allowComments: _allowComments,
          allowSharing: _allowSharing,
        ),
      ),
    );
    if (!mounted || result == null) return;
    setState(() {
      _allowLikes = result.allowLikes;
      _allowComments = result.allowComments;
      _allowSharing = result.allowSharing;
    });
  }

  Future<void> _share() async {
    if (_isPublishing) return;
    final isReel = widget.media.isVideo;
    final isSpotlightImage = _isSpotlightReelTarget && !isReel;

    setState(() {
      _isPublishing = true;
      _error = null;
      _progress = 0.06;
      _progressLabel = _isSpotlightReelTarget
          ? 'Preparing spotlight...'
          : 'Preparing post...';
    });

    try {
      final file = await widget.media.file();
      if (file == null) {
        _showPublishError('The selected media could not be read.');
        return;
      }

      final fileName = await widget.media.fileName();
      final contentType = await widget.media.contentType(fileName);
      if (contentType == null) {
        _showPublishError('This file type is not supported.');
        return;
      }

      final caption = _captionController.text.trim();
      setState(() {
        _progress = 0.12;
        _progressLabel = _isSpotlightReelTarget
            ? 'Preparing spotlight...'
            : 'Preparing post...';
      });
      final length = await file.length();
      if (length <= 0) {
        _showPublishError('The selected media file is empty.');
        return;
      }
      if (_isSpotlightReelTarget) {
        final attachment = await _spotlightAttachmentFor(
          file: file,
          fileName: fileName,
          contentType: contentType,
          contentLength: length,
        );
        if (attachment == null) {
          _showPublishError('The selected image could not be prepared.');
          return;
        }

        final repository = widget.reelRepository ?? ReelApiService();
        final ownsRepository = widget.reelRepository == null;
        try {
          final reel = await repository.createReel(
            ReelCreateDraft(
              caption: caption.isEmpty
                  ? (isSpotlightImage ? 'New spotlight image' : 'New reel')
                  : caption,
              attachment: attachment,
              reelType: isSpotlightImage ? 'IMAGE' : 'STANDARD',
              durationMs: widget.media.durationMs,
              width: widget.media.width,
              height: widget.media.height,
              visibility: _reelVisibility(_visibility),
              hashtags: _extractTags(caption),
              brandMentions: _extractMentions(caption),
              mentionedUsers: _extractMentions(caption),
              allowComments: _allowComments,
              allowLikes: _allowLikes,
              allowShares: _allowSharing,
            ),
            onProgress: _handleReelProgress,
          );
          if (!mounted) return;
          setState(() {
            _progress = 1;
            _progressLabel = 'Spotlight published successfully.';
          });
          widget.onPublished(reel);
          return;
        } finally {
          if (ownsRepository) repository.close();
        }
      }

      final title = caption.isEmpty
          ? 'New photo post'
          : _titleFromCaption(caption);
      final draft = DiscoverCreatePostDraft(
        title: title,
        body: caption,
        bodyJson: _bodyJsonFromText(caption),
        format: 'OTHER',
        formatLabel: 'Photo Post',
        tone: 'CYAN',
        mediaKind: 'PHOTO',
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
      _showPublishError(error.message);
    } catch (_) {
      if (!mounted) return;
      _showPublishError(
        _isSpotlightReelTarget
            ? 'Spotlight failed. Please try again later.'
            : 'Post failed. Please try again later.',
      );
    } finally {
      if (mounted) setState(() => _isPublishing = false);
    }
  }

  Future<ReelAttachment?> _spotlightAttachmentFor({
    required File file,
    required String fileName,
    required String contentType,
    required int contentLength,
  }) async {
    if (widget.media.isVideo) {
      return ReelAttachment(
        path: file.path,
        fileName: fileName,
        contentType: contentType,
        contentLength: contentLength,
      );
    }

    final asset = widget.media.asset;
    if (asset != null) {
      final width = (asset.width <= 0 ? 1600 : asset.width).clamp(1, 2048);
      final height = (asset.height <= 0 ? 1600 : asset.height).clamp(1, 2048);
      final bytes = await asset.thumbnailDataWithSize(
        ThumbnailSize(width, height),
        format: ThumbnailFormat.jpeg,
        quality: 94,
      );
      if (bytes == null || bytes.isEmpty) return null;
      return ReelAttachment(
        readStream: Stream<List<int>>.value(bytes),
        fileName: _jpegFileName(fileName),
        contentType: 'image/jpeg',
        contentLength: bytes.length,
      );
    }

    final normalizedContentType = contentType.toLowerCase();
    if (normalizedContentType == 'image/heic') return null;
    return ReelAttachment(
      path: file.path,
      fileName: fileName,
      contentType: contentType,
      contentLength: contentLength,
    );
  }

  void _handleReelProgress(ReelPublishStage stage, double? progress) {
    if (!mounted) return;
    setState(() {
      _progress =
          progress ??
          switch (stage) {
            ReelPublishStage.preparing => 0.12,
            ReelPublishStage.uploadingVideo => 0.35,
            ReelPublishStage.uploadingCover => 0.62,
            ReelPublishStage.publishing => 0.82,
            ReelPublishStage.success => 1,
          };
      _progressLabel = switch (stage) {
        ReelPublishStage.preparing => 'Preparing reel...',
        ReelPublishStage.uploadingVideo => 'Uploading video...',
        ReelPublishStage.uploadingCover => 'Uploading cover...',
        ReelPublishStage.publishing => 'Publishing reel...',
        ReelPublishStage.success => 'Reel published successfully.',
      };
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _creatorBackground,
      appBar: AppBar(
        backgroundColor: _creatorBackground,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_rounded,
            color: Colors.white,
            size: 28,
          ),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: Text(
          'New post',
          style: AppTextStyles.headlineSmall.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.w700,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                controller: _detailsScrollController,
                padding: const EdgeInsets.only(bottom: 16),
                children: [
                  _ComposeMediaPreview(media: widget.media),
                  const SizedBox(height: 12),
                  _CaptionComposerCard(
                    controller: _captionController,
                    limit: _captionLimit,
                    onInsertToken: _insertCaptionToken,
                  ),
                  const Divider(
                    color: _creatorBorder,
                    thickness: 1,
                    height: 24,
                  ),
                  _InstagramOptionRow(
                    icon: Icons.music_note_rounded,
                    label: 'Add audio',
                    onTap: null,
                    trailing: Text(
                      'Coming soon',
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: const Color(0xFF8E8E8E),
                        fontSize: 14,
                      ),
                    ),
                  ),
                  _InstagramOptionRow(
                    icon: Icons.person_outline_rounded,
                    label: 'Tag people',
                    onTap: null,
                    trailing: Text(
                      'Coming soon',
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: const Color(0xFF8E8E8E),
                        fontSize: 14,
                      ),
                    ),
                  ),
                  _InstagramOptionRow(
                    icon: Icons.location_on_outlined,
                    label: 'Add location',
                    onTap: null,
                    trailing: Text(
                      'Coming soon',
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: const Color(0xFF8E8E8E),
                        fontSize: 14,
                      ),
                    ),
                  ),
                  const Divider(
                    color: _creatorBorder,
                    thickness: 1,
                    height: 24,
                  ),
                  _AudienceSummaryCard(
                    value: _visibility,
                    onTap: _openAudienceSelector,
                  ),
                  _InstagramOptionRow(
                    icon: Icons.more_horiz_rounded,
                    label: 'More options',
                    onTap: _openMoreOptions,
                  ),
                  if (_progress != null) ...[
                    const SizedBox(height: 20),
                    _PublishingProgressCard(
                      label: _progressLabel,
                      progress: _progress,
                    ),
                  ],
                  if (_error != null) ...[
                    const SizedBox(height: 16),
                    _ErrorPanel(message: _error!),
                  ],
                  const SizedBox(height: 96),
                ],
              ),
            ),
            _StickyPublishFooter(
              isPublishing: _isPublishing,
              label: _isSpotlightReelTarget ? 'Share Spotlight' : 'Share Post',
              onShare: _isPublishing ? null : _share,
            ),
          ],
        ),
      ),
    );
  }
}

class _ComposeMediaPreview extends StatefulWidget {
  const _ComposeMediaPreview({required this.media});

  final CreatorMedia media;

  @override
  State<_ComposeMediaPreview> createState() => _ComposeMediaPreviewState();
}

class _ComposeMediaPreviewState extends State<_ComposeMediaPreview> {
  VideoPlayerController? _controller;
  Future<void>? _future;

  @override
  void initState() {
    super.initState();
    _setupVideo();
  }

  @override
  void didUpdateWidget(covariant _ComposeMediaPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.media.id == widget.media.id) return;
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
    return Container(
      width: double.infinity,
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.45,
      ),
      decoration: const BoxDecoration(color: Colors.black),
      clipBehavior: Clip.antiAlias,
      child: _mediaContent(),
    );
  }

  Widget _mediaContent() {
    if (!widget.media.isVideo) {
      return _MediaImage(media: widget.media, fit: BoxFit.cover);
    }

    final controller = _controller;
    if (controller == null) {
      return _MediaImage(media: widget.media, fit: BoxFit.cover);
    }

    return FutureBuilder<void>(
      future: _future,
      builder: (context, _) {
        if (!controller.value.isInitialized) {
          return _MediaImage(media: widget.media, fit: BoxFit.cover);
        }
        final size = controller.value.size;
        return FittedBox(
          fit: BoxFit.cover,
          child: SizedBox(
            width: size.width,
            height: size.height,
            child: VideoPlayer(controller),
          ),
        );
      },
    );
  }
}

class _CaptionComposerCard extends StatelessWidget {
  const _CaptionComposerCard({
    required this.controller,
    required this.limit,
    required this.onInsertToken,
  });

  final TextEditingController controller;
  final int limit;
  final ValueChanged<String> onInsertToken;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      maxLength: limit,
      minLines: 1,
      maxLines: 5,
      textInputAction: TextInputAction.newline,
      keyboardType: TextInputType.multiline,
      style: AppTextStyles.bodyLarge.copyWith(
        color: Colors.white,
        fontSize: 16,
        fontWeight: FontWeight.w400,
      ),
      cursorColor: Colors.blue,
      decoration: InputDecoration(
        hintText: 'Add a caption...',
        hintStyle: AppTextStyles.bodyLarge.copyWith(
          color: const Color(0xFF8E8E8E),
          fontSize: 16,
          fontWeight: FontWeight.w400,
        ),
        counterText: '',
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,
        filled: false,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      ),
    );
  }
}

class _AudienceSummaryCard extends StatelessWidget {
  const _AudienceSummaryCard({required this.value, required this.onTap});

  final _PostVisibility value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return _InstagramOptionRow(
      icon: Icons.public_rounded,
      label: 'Audience',
      value: value.title,
      onTap: onTap,
    );
  }
}

class _AudienceSelectionScreen extends StatelessWidget {
  const _AudienceSelectionScreen({required this.value});

  final _PostVisibility value;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _creatorBackground,
      body: SafeArea(
        child: Column(
          children: [
            SizedBox(
              height: 62,
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const Icon(
                      Icons.arrow_back_rounded,
                      color: _creatorText,
                      size: 30,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'Audience',
                    style: AppTextStyles.headlineSmall.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 8),
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    child: Text(
                      'Who can see your reel',
                      style: AppTextStyles.titleMedium.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                      ),
                    ),
                  ),
                  _AudienceSelectionRow(
                    option: _PostVisibility.public,
                    selected: value == _PostVisibility.public,
                  ),
                  _AudienceSelectionRow(
                    option: _PostVisibility.followers,
                    selected: value == _PostVisibility.followers,
                  ),
                  _AudienceSelectionRow(
                    option: _PostVisibility.connections,
                    selected: value == _PostVisibility.connections,
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                    child: Text(
                      'This does not affect your account privacy or change your default sharing preferences.',
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: const Color(0xFF8E8E8E),
                        fontSize: 13,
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

class _AudienceSelectionRow extends StatelessWidget {
  const _AudienceSelectionRow({required this.option, required this.selected});

  final _PostVisibility option;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => Navigator.of(context).pop(option),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: option.iconBackground,
                shape: BoxShape.circle,
              ),
              child: Icon(option.icon, color: Colors.white, size: 20),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    option.title,
                    style: AppTextStyles.titleMedium.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 16,
                    ),
                  ),
                  if (option.subtitle.isNotEmpty) ...[
                    const SizedBox(height: 1),
                    Text(
                      option.subtitle,
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: const Color(0xFF8E8E8E),
                        fontSize: 13,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 16),
            _LargeRadio(selected: selected),
          ],
        ),
      ),
    );
  }
}

class _LargeRadio extends StatelessWidget {
  const _LargeRadio({required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: selected ? Colors.white : const Color(0xFF8E8E8E),
          width: 2,
        ),
      ),
      child: selected
          ? Center(
              child: Container(
                width: 12,
                height: 12,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
              ),
            )
          : null,
    );
  }
}

class _AudioSection extends StatelessWidget {
  const _AudioSection();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _InstagramOptionRow(
            icon: Icons.music_note_rounded,
            label: 'Add audio',
            onTap: () {},
          ),
          SizedBox(
            height: 36,
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              scrollDirection: Axis.horizontal,
              children: const [
                _AudioSuggestionChip(
                  label: 'Vibes · Jaiye Sajana',
                  colors: [Color(0xFF243B55), Color(0xFF141E30)],
                ),
                SizedBox(width: 8),
                _AudioSuggestionChip(
                  label: 'Jeet Gaane · Remix',
                  colors: [Color(0xFFE96443), Color(0xFF904E95)],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AudioSuggestionChip extends StatelessWidget {
  const _AudioSuggestionChip({required this.label, required this.colors});

  final String label;
  final List<Color> colors;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 240),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1F26),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _creatorBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(gradient: LinearGradient(colors: colors)),
            child: const Icon(
              Icons.music_note_rounded,
              color: Colors.white,
              size: 18,
            ),
          ),
          Flexible(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.labelLarge.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InstagramOptionRow extends StatelessWidget {
  const _InstagramOptionRow({
    required this.icon,
    required this.label,
    this.value,
    this.subtitle,
    this.trailing,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final String? value;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final hasSubtitle = subtitle?.isNotEmpty == true;
    final row = Padding(
      padding: EdgeInsets.fromLTRB(16, 14, 16, hasSubtitle ? 4 : 14),
      child: Row(
        children: [
          Icon(icon, color: Colors.white, size: 24),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.titleMedium.copyWith(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w400,
              ),
            ),
          ),
          if (value != null) ...[
            const SizedBox(width: 8),
            Text(
              value!,
              style: AppTextStyles.titleMedium.copyWith(
                color: const Color(0xFF8E8E8E),
                fontSize: 16,
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
          const SizedBox(width: 12),
          trailing ??
              const Icon(
                Icons.chevron_right_rounded,
                color: Color(0xFF8E8E8E),
                size: 24,
              ),
        ],
      ),
    );

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            row,
            if (hasSubtitle)
              Padding(
                padding: const EdgeInsets.fromLTRB(56, 0, 16, 14),
                child: Text(
                  subtitle!,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: const Color(0xFF8E8E8E),
                    fontSize: 13,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _PublishingProgressCard extends StatelessWidget {
  const _PublishingProgressCard({required this.label, required this.progress});

  final String label;
  final double? progress;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: AppTextStyles.titleSmall.copyWith(
              color: _creatorText,
              fontWeight: FontWeight.w800,
              letterSpacing: 0,
            ),
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 7,
              backgroundColor: Colors.white.withValues(alpha: 0.08),
              color: _creatorViolet,
            ),
          ),
        ],
      ),
    );
  }
}

class _StickyPublishFooter extends StatelessWidget {
  const _StickyPublishFooter({
    required this.isPublishing,
    required this.label,
    required this.onShare,
  });

  final bool isPublishing;
  final String label;
  final VoidCallback? onShare;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(32, 12, 32, 16),
      decoration: BoxDecoration(
        color: _creatorBackground.withValues(alpha: 0.96),
        border: const Border(top: BorderSide(color: _creatorBorder)),
      ),
      child: _InstagramShareButton(
        isPublishing: isPublishing,
        label: label,
        onTap: onShare,
      ),
    );
  }
}

class _InstagramShareButton extends StatelessWidget {
  const _InstagramShareButton({
    required this.isPublishing,
    required this.label,
    required this.onTap,
  });

  final bool isPublishing;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: onTap == null ? 0.62 : 1,
      child: FilledButton(
        onPressed: onTap,
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(56),
          backgroundColor: _creatorPurple,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: isPublishing
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: Colors.white,
                ),
              )
            : Text(
                label,
                style: AppTextStyles.titleMedium.copyWith(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0,
                ),
              ),
      ),
    );
  }
}

class _TokenChip extends StatelessWidget {
  const _TokenChip({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.1),
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: Colors.white, size: 16),
              const SizedBox(width: 6),
              Text(
                label,
                style: AppTextStyles.labelLarge.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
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
    this.useBackIcon = false,
    this.showTrailing = true,
  });

  final String title;
  final String trailingLabel;
  final bool dark;
  final VoidCallback onClose;
  final VoidCallback? onTrailing;
  final bool useBackIcon;
  final bool showTrailing;

  @override
  Widget build(BuildContext context) {
    final foreground = dark ? Colors.white : null;
    return SizedBox(
      height: useBackIcon ? 76 : 66,
      child: Row(
        children: [
          IconButton(
            onPressed: onClose,
            padding: const EdgeInsets.only(left: 24, right: 12),
            constraints: const BoxConstraints(minWidth: 64, minHeight: 56),
            icon: Icon(
              useBackIcon ? Icons.arrow_back_rounded : Icons.close_rounded,
              color: foreground,
              size: useBackIcon ? 36 : 34,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              title,
              style: AppTextStyles.headlineMedium.copyWith(
                color: foreground,
                fontSize: useBackIcon ? 30 : 24,
                fontWeight: FontWeight.w700,
                letterSpacing: 0,
              ),
            ),
          ),
          if (showTrailing)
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

class _ErrorPanel extends StatelessWidget {
  const _ErrorPanel({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF3A1020),
        border: Border.all(color: const Color(0xFFFB7185)),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        message,
        style: AppTextStyles.bodySmall.copyWith(
          color: const Color(0xFFFFCCD5),
          letterSpacing: 0,
        ),
      ),
    );
  }
}

enum _PostVisibility { public, followers, connections }

extension _PostVisibilityLabel on _PostVisibility {
  String get title {
    switch (this) {
      case _PostVisibility.public:
        return 'Everyone';
      case _PostVisibility.followers:
        return 'Followers Only';
      case _PostVisibility.connections:
        return 'Connections Only';
    }
  }

  String get subtitle {
    switch (this) {
      case _PostVisibility.public:
        return '';
      case _PostVisibility.followers:
        return 'People following you';
      case _PostVisibility.connections:
        return 'People you have connected with';
    }
  }

  IconData get icon {
    switch (this) {
      case _PostVisibility.public:
        return Icons.groups_rounded;
      case _PostVisibility.followers:
        return Icons.person_add_alt_1_rounded;
      case _PostVisibility.connections:
        return Icons.star_rounded;
    }
  }

  Color get iconBackground {
    switch (this) {
      case _PostVisibility.public:
        return Colors.transparent;
      case _PostVisibility.followers:
        return _creatorPurple;
      case _PostVisibility.connections:
        return const Color(0xFF22C55E);
    }
  }
}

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

  int get durationMs {
    final value = asset;
    if (value == null || value.duration <= 0) return 15000;
    return (value.duration * 1000).clamp(1, 90000).round();
  }

  int? get width {
    final value = asset;
    return value == null || value.width <= 0 ? null : value.width;
  }

  int? get height {
    final value = asset;
    return value == null || value.height <= 0 ? null : value.height;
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
  final filter = _recentFirstMediaFilter();
  final common = await PhotoManager.getAssetPathList(
    hasAll: true,
    onlyAll: false,
    type: RequestType.common,
    filterOption: filter,
  );
  final videos = await PhotoManager.getAssetPathList(
    onlyAll: true,
    type: RequestType.video,
    filterOption: _recentFirstMediaFilter(),
  );
  final photos = await PhotoManager.getAssetPathList(
    onlyAll: true,
    type: RequestType.image,
    filterOption: _recentFirstMediaFilter(),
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

FilterOptionGroup _recentFirstMediaFilter() {
  return FilterOptionGroup(
    orders: const [
      OrderOption(type: OrderOptionType.updateDate, asc: false),
      OrderOption(type: OrderOptionType.createDate, asc: false),
    ],
  );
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

List<String> _extractMentions(String text) {
  return RegExp(r'@([A-Za-z0-9_.-]+)')
      .allMatches(text)
      .map((match) => match.group(1)?.toLowerCase())
      .whereType<String>()
      .toSet()
      .toList();
}

String _jpegFileName(String fileName) {
  final trimmed = fileName.trim();
  final base = trimmed.isEmpty
      ? 'tierloom-spotlight'
      : trimmed.replaceFirst(RegExp(r'\.[^.]+$'), '');
  final safeBase = base.trim().isEmpty ? 'tierloom-spotlight' : base.trim();
  return '$safeBase.jpg';
}

String _reelVisibility(_PostVisibility visibility) {
  switch (visibility) {
    case _PostVisibility.public:
      return 'PUBLIC';
    case _PostVisibility.followers:
    case _PostVisibility.connections:
      return 'FOLLOWERS';
  }
}

String _durationLabel(int seconds) {
  final minutes = seconds ~/ 60;
  final secs = seconds % 60;
  return '${minutes.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
}

class _MoreOptionsResult {
  final bool allowLikes;
  final bool allowComments;
  final bool allowSharing;

  _MoreOptionsResult({
    required this.allowLikes,
    required this.allowComments,
    required this.allowSharing,
  });
}

class CreatePostMoreOptionsScreen extends StatefulWidget {
  final bool allowLikes;
  final bool allowComments;
  final bool allowSharing;

  const CreatePostMoreOptionsScreen({
    super.key,
    required this.allowLikes,
    required this.allowComments,
    required this.allowSharing,
  });

  @override
  State<CreatePostMoreOptionsScreen> createState() =>
      _CreatePostMoreOptionsScreenState();
}

class _CreatePostMoreOptionsScreenState
    extends State<CreatePostMoreOptionsScreen> {
  late bool _hideLikes;
  late bool _turnOffCommenting;
  late bool _hideSharing;

  @override
  void initState() {
    super.initState();
    _hideLikes = !widget.allowLikes;
    _turnOffCommenting = !widget.allowComments;
    _hideSharing = !widget.allowSharing;
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        Navigator.of(context).pop(
          _MoreOptionsResult(
            allowLikes: !_hideLikes,
            allowComments: !_turnOffCommenting,
            allowSharing: !_hideSharing,
          ),
        );
        return false;
      },
      child: Scaffold(
        backgroundColor: const Color(0xFF000000),
        appBar: AppBar(
          backgroundColor: const Color(0xFF000000),
          elevation: 0,
          leading: IconButton(
            icon: const Icon(
              Icons.arrow_back_rounded,
              color: Colors.white,
              size: 28,
            ),
            onPressed: () {
              Navigator.of(context).pop(
                _MoreOptionsResult(
                  allowLikes: !_hideLikes,
                  allowComments: !_turnOffCommenting,
                  allowSharing: !_hideSharing,
                ),
              );
            },
          ),
          title: Text(
            'More options',
            style: AppTextStyles.headlineSmall.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        body: ListView(
          padding: const EdgeInsets.symmetric(vertical: 8),
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Text(
                'How others can interact with your post',
                style: AppTextStyles.titleMedium.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: 16,
                ),
              ),
            ),
            _buildSwitchRow(
              icon: Icons.comments_disabled_outlined,
              label: 'Turn off commenting',
              value: _turnOffCommenting,
              onChanged: (v) => setState(() => _turnOffCommenting = v),
              description:
                  'You can change this later by going to the ⋮ menu at the top of your post.',
            ),
            _buildSwitchRow(
              icon: Icons.visibility_off_outlined,
              label: 'Hide like count on this post',
              value: _hideLikes,
              onChanged: (v) => setState(() => _hideLikes = v),
            ),
            _buildSwitchRow(
              icon: Icons.share_rounded,
              label: 'Hide share count on this post',
              value: _hideSharing,
              onChanged: (v) => setState(() => _hideSharing = v),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              child: Text(
                'Only you will see the total number of likes and shares on this post. You can change this later by going to the ⋮ menu at the top of the post.',
                style: AppTextStyles.bodyMedium.copyWith(
                  color: const Color(0xFF8E8E8E),
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSwitchRow({
    required IconData icon,
    required String label,
    required bool value,
    required ValueChanged<bool> onChanged,
    String? description,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        crossAxisAlignment: description != null
            ? CrossAxisAlignment.start
            : CrossAxisAlignment.center,
        children: [
          Padding(
            padding: EdgeInsets.only(top: description != null ? 4 : 0),
            child: Icon(icon, color: Colors.white, size: 26),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: AppTextStyles.titleMedium.copyWith(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w400,
                  ),
                ),
                if (description != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    description,
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: const Color(0xFF8E8E8E),
                      fontSize: 13,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 16),
          Switch.adaptive(
            value: value,
            onChanged: onChanged,
            activeColor: Colors.white,
            activeTrackColor: Colors.blue,
            inactiveThumbColor: const Color(0xFF8E8E8E),
            inactiveTrackColor: const Color(0xFF333333),
          ),
        ],
      ),
    );
  }
}
