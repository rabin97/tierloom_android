import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../discover/utils/discover_colors.dart';
import '../data/reel_api_service.dart';
import '../data/reel_models.dart';

class ReelComposerSheet extends StatefulWidget {
  const ReelComposerSheet({super.key, required this.repository});

  final ReelFeedRepository repository;

  static Future<SpotlightReel?> show(
    BuildContext context, {
    required ReelFeedRepository repository,
  }) {
    return showModalBottomSheet<SpotlightReel>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ReelComposerSheet(repository: repository),
    );
  }

  @override
  State<ReelComposerSheet> createState() => _ReelComposerSheetState();
}

class _ReelComposerSheetState extends State<ReelComposerSheet> {
  static const _captionLimit = 2200;

  final _captionController = TextEditingController();
  final _campaignController = TextEditingController();
  final _imagePicker = ImagePicker();
  PlatformFile? _video;
  XFile? _coverImage;
  int _durationMs = 15000;
  bool _isSubmitting = false;
  double? _publishProgress;
  String? _publishLabel;
  String? _submitError;

  @override
  void initState() {
    super.initState();
    _captionController.addListener(_clearError);
    _campaignController.addListener(_clearError);
  }

  @override
  void dispose() {
    _captionController.removeListener(_clearError);
    _campaignController.removeListener(_clearError);
    _captionController.dispose();
    _campaignController.dispose();
    super.dispose();
  }

  void _clearError() {
    if (_submitError == null || !mounted) return;
    setState(() => _submitError = null);
  }

  Future<void> _pickVideo() async {
    FilePickerResult? result;
    try {
      final shouldUseReadStream = !Platform.isIOS;
      result = await FilePicker.pickFiles(
        type: FileType.video,
        allowMultiple: false,
        withData: false,
        withReadStream: shouldUseReadStream,
      );
    } on PlatformException catch (error) {
      if (!mounted) return;
      setState(() => _submitError = _filePickerErrorMessage(error));
      return;
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _submitError = 'Could not open the video picker. Please try again.';
      });
      return;
    }

    final file = result?.files.single;
    if (file == null) return;
    final contentType = _contentTypeFor(file.name);
    if (contentType == null) {
      setState(() {
        _submitError = 'Reels currently support MP4 and MOV videos only.';
      });
      return;
    }
    setState(() {
      _video = file;
      _submitError = null;
    });
  }

  Future<void> _pickCoverImage() async {
    XFile? image;
    try {
      image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        imageQuality: 90,
      );
    } on PlatformException catch (error) {
      if (!mounted) return;
      setState(() => _submitError = _filePickerErrorMessage(error));
      return;
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _submitError = 'Could not open the cover picker. Please try again.';
      });
      return;
    }

    if (image == null) return;
    final contentType = _imageContentTypeFor(image);
    if (contentType == null) {
      setState(() {
        _submitError = 'Cover images must be JPG, PNG, WebP, or AVIF.';
      });
      return;
    }
    setState(() {
      _coverImage = image;
      _submitError = null;
    });
  }

  void _handlePublishProgress(ReelPublishStage stage, double? progress) {
    if (!mounted) return;
    setState(() {
      _publishProgress = progress;
      _publishLabel = switch (stage) {
        ReelPublishStage.preparing => 'Preparing reel...',
        ReelPublishStage.uploadingVideo => 'Uploading video...',
        ReelPublishStage.uploadingCover => 'Uploading cover...',
        ReelPublishStage.publishing => 'Publishing reel...',
        ReelPublishStage.success => 'Reel published.',
      };
    });
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    final video = _video;
    final caption = _captionController.text.trim();

    if (video == null) {
      setState(() => _submitError = 'Choose a video for your reel.');
      return;
    }
    if (caption.isEmpty) {
      setState(() => _submitError = 'Add a caption for your reel.');
      return;
    }
    if (caption.length > _captionLimit) {
      setState(
        () =>
            _submitError = 'Keep the caption under $_captionLimit characters.',
      );
      return;
    }

    final attachment = _attachmentFor(video);
    if (attachment == null) {
      setState(() => _submitError = 'The selected video could not be read.');
      return;
    }

    setState(() {
      _isSubmitting = true;
      _publishProgress = null;
      _publishLabel = 'Preparing reel...';
      _submitError = null;
    });

    try {
      final coverAttachment = await _coverAttachmentFor(_coverImage);
      final reel = await widget.repository.createReel(
        ReelCreateDraft(
          caption: caption,
          attachment: attachment,
          coverAttachment: coverAttachment,
          durationMs: _durationMs,
          hashtags: _extractHashtags(caption),
          brandMentions: _extractMentions(caption),
          campaignTags: _extractCampaignTags(_campaignController.text),
        ),
        onProgress: _handlePublishProgress,
      );
      if (!mounted) return;
      Navigator.of(context).pop(reel);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _submitError = _friendlyReelCreateError(error));
    } catch (_) {
      if (!mounted) return;
      setState(() => _submitError = 'Reel failed. Please try again later.');
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
          _publishProgress = null;
          _publishLabel = null;
        });
      }
    }
  }

  ReelAttachment? _attachmentFor(PlatformFile file) {
    final contentType = _contentTypeFor(file.name);
    final path = file.path;
    final readStream = file.readStream;
    if (contentType == null) return null;
    if ((path == null || path.isEmpty) && readStream == null) return null;
    return ReelAttachment(
      path: path,
      readStream: readStream,
      fileName: file.name,
      contentType: contentType,
      contentLength: file.size,
    );
  }

  Future<ReelAttachment?> _coverAttachmentFor(XFile? image) async {
    if (image == null) return null;
    final contentType = _imageContentTypeFor(image);
    if (contentType == null) return null;
    final length = await image.length();
    return ReelAttachment(
      path: image.path,
      fileName: _imageFileName(image),
      contentType: contentType,
      contentLength: length,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = DiscoverColors.of(context);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return AnimatedPadding(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      padding: EdgeInsets.only(bottom: bottomInset),
      child: DraggableScrollableSheet(
        initialChildSize: 0.92,
        minChildSize: 0.62,
        maxChildSize: 0.96,
        expand: false,
        builder: (context, scrollController) {
          return Container(
            decoration: BoxDecoration(
              color: colors.card,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(24),
              ),
              border: Border(top: BorderSide(color: colors.border)),
            ),
            child: Column(
              children: [
                const SizedBox(height: 10),
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: colors.border,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                _ReelComposerHeader(colors: colors),
                Expanded(
                  child: ListView(
                    controller: scrollController,
                    padding: const EdgeInsets.fromLTRB(18, 6, 18, 18),
                    children: [
                      _ReelMediaStage(
                        colors: colors,
                        video: _video,
                        onPick: _pickVideo,
                        onClear: () => setState(() => _video = null),
                      ),
                      const SizedBox(height: 16),
                      _CoverImageRow(
                        colors: colors,
                        coverImage: _coverImage,
                        onPick: _pickCoverImage,
                        onClear: () => setState(() => _coverImage = null),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _captionController,
                        maxLength: _captionLimit,
                        maxLines: 5,
                        minLines: 3,
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: colors.textPrimary,
                          letterSpacing: 0,
                        ),
                        decoration: _inputDecoration(
                          colors,
                          hint:
                              'Write a caption... #fashion @brand campaign idea',
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _campaignController,
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: colors.textPrimary,
                          letterSpacing: 0,
                        ),
                        decoration: _inputDecoration(
                          colors,
                          hint: 'Campaign tags (optional)',
                          prefixIcon: Icons.local_offer_outlined,
                        ),
                      ),
                      const SizedBox(height: 16),
                      _DurationControl(
                        colors: colors,
                        durationMs: _durationMs,
                        onChanged: (value) {
                          setState(() => _durationMs = value.round());
                        },
                      ),
                      if (_submitError != null) ...[
                        const SizedBox(height: 14),
                        _ErrorPanel(message: _submitError!),
                      ],
                      if (_publishLabel != null) ...[
                        const SizedBox(height: 14),
                        _PublishProgressCard(
                          colors: colors,
                          label: _publishLabel!,
                          progress: _publishProgress,
                        ),
                      ],
                    ],
                  ),
                ),
                _ReelComposerActions(
                  colors: colors,
                  isSubmitting: _isSubmitting,
                  onPick: _pickVideo,
                  onSubmit: _submit,
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  InputDecoration _inputDecoration(
    DiscoverColors colors, {
    required String hint,
    IconData? prefixIcon,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: colors.textMuted),
      prefixIcon: prefixIcon == null
          ? null
          : Icon(prefixIcon, color: colors.textMuted, size: 20),
      filled: true,
      fillColor: colors.searchFill,
      counterStyle: TextStyle(color: colors.textMuted, fontSize: 11),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: colors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: colors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: colors.accent),
      ),
    );
  }
}

class _ReelComposerHeader extends StatelessWidget {
  const _ReelComposerHeader({required this.colors});

  final DiscoverColors colors;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 18, 10, 12),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: const Color(0xFFFF3B6B).withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.movie_creation_outlined,
              color: Color(0xFFFF3B6B),
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'New Reel',
                  style: AppTextStyles.titleMedium.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0,
                  ),
                ),
                Text(
                  'Post a vertical video to Spotlight',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: colors.textMuted,
                    letterSpacing: 0,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () => Navigator.of(context).pop(),
            icon: Icon(Icons.close_rounded, color: colors.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _ReelMediaStage extends StatelessWidget {
  const _ReelMediaStage({
    required this.colors,
    required this.video,
    required this.onPick,
    required this.onClear,
  });

  final DiscoverColors colors;
  final PlatformFile? video;
  final VoidCallback onPick;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final hasVideo = video != null;
    return Material(
      color: Colors.black,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: onPick,
        borderRadius: BorderRadius.circular(22),
        child: AspectRatio(
          aspectRatio: 9 / 13,
          child: Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: hasVideo
                    ? const Color(0xFFFF3B6B).withValues(alpha: 0.6)
                    : colors.border,
              ),
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color(0xFF101828),
                        Color(0xFF0F766E),
                        Color(0xFFBE185D),
                      ],
                    ),
                  ),
                ),
                Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 74,
                          height: 74,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.16),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.34),
                            ),
                          ),
                          child: const Icon(
                            Icons.video_library_outlined,
                            color: Colors.white,
                            size: 34,
                          ),
                        ),
                        const SizedBox(height: 18),
                        Text(
                          hasVideo ? video!.name : 'Choose video',
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.titleMedium.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          hasVideo
                              ? _fileSizeLabel(video!.size)
                              : 'MP4 or MOV, vertical works best',
                          textAlign: TextAlign.center,
                          style: AppTextStyles.bodySmall.copyWith(
                            color: Colors.white.withValues(alpha: 0.78),
                            letterSpacing: 0,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (hasVideo)
                  Positioned(
                    top: 12,
                    right: 12,
                    child: IconButton.filledTonal(
                      onPressed: onClear,
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CoverImageRow extends StatelessWidget {
  const _CoverImageRow({
    required this.colors,
    required this.coverImage,
    required this.onPick,
    required this.onClear,
  });

  final DiscoverColors colors;
  final XFile? coverImage;
  final VoidCallback onPick;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final image = coverImage;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.searchFill,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.border),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              width: 58,
              height: 58,
              child: image == null
                  ? DecoratedBox(
                      decoration: BoxDecoration(
                        color: colors.card,
                        border: Border.all(color: colors.border),
                      ),
                      child: Icon(
                        Icons.image_outlined,
                        color: colors.textMuted,
                        size: 24,
                      ),
                    )
                  : Image.file(File(image.path), fit: BoxFit.cover),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Cover image',
                  style: AppTextStyles.labelLarge.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  image == null ? 'Optional custom poster frame' : image.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: colors.textMuted,
                    letterSpacing: 0,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: image == null ? 'Choose cover' : 'Replace cover',
            onPressed: onPick,
            icon: const Icon(Icons.add_photo_alternate_outlined),
          ),
          if (image != null)
            IconButton(
              tooltip: 'Remove cover',
              onPressed: onClear,
              icon: const Icon(Icons.close_rounded),
            ),
        ],
      ),
    );
  }
}

class _PublishProgressCard extends StatelessWidget {
  const _PublishProgressCard({
    required this.colors,
    required this.label,
    required this.progress,
  });

  final DiscoverColors colors;
  final String label;
  final double? progress;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTextStyles.labelLarge.copyWith(
            color: colors.textSecondary,
            fontWeight: FontWeight.w800,
            letterSpacing: 0,
          ),
        ),
        const SizedBox(height: 8),
        LinearProgressIndicator(value: progress),
      ],
    );
  }
}

class _DurationControl extends StatelessWidget {
  const _DurationControl({
    required this.colors,
    required this.durationMs,
    required this.onChanged,
  });

  final DiscoverColors colors;
  final int durationMs;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final seconds = (durationMs / 1000).round();
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
      decoration: BoxDecoration(
        color: colors.searchFill,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.timer_outlined, color: colors.textMuted, size: 18),
              const SizedBox(width: 8),
              Text(
                'Approx duration',
                style: AppTextStyles.labelMedium.copyWith(
                  color: colors.textSecondary,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0,
                ),
              ),
              const Spacer(),
              Text(
                '${seconds}s',
                style: AppTextStyles.labelLarge.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0,
                ),
              ),
            ],
          ),
          Slider(
            value: durationMs.toDouble(),
            min: 3000,
            max: 90000,
            divisions: 29,
            onChanged: onChanged,
          ),
        ],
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
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF1F2),
        border: Border.all(color: const Color(0xFFFDA4AF)),
        borderRadius: BorderRadius.circular(14),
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

class _ReelComposerActions extends StatelessWidget {
  const _ReelComposerActions({
    required this.colors,
    required this.isSubmitting,
    required this.onPick,
    required this.onSubmit,
  });

  final DiscoverColors colors;
  final bool isSubmitting;
  final VoidCallback onPick;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 12),
        decoration: BoxDecoration(
          color: colors.card,
          border: Border(top: BorderSide(color: colors.border)),
        ),
        child: Row(
          children: [
            IconButton.outlined(
              onPressed: isSubmitting ? null : onPick,
              tooltip: 'Choose video',
              icon: const Icon(Icons.video_library_outlined),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton.icon(
                onPressed: isSubmitting ? null : onSubmit,
                icon: isSubmitting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.publish_rounded),
                label: Text(isSubmitting ? 'Publishing...' : 'Publish Reel'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String? _contentTypeFor(String fileName) {
  final lower = fileName.toLowerCase();
  if (lower.endsWith('.mp4')) return 'video/mp4';
  if (lower.endsWith('.mov')) return 'video/quicktime';
  return null;
}

String? _imageContentTypeFor(XFile image) {
  final mimeType = image.mimeType;
  if (mimeType == 'image/jpeg' ||
      mimeType == 'image/png' ||
      mimeType == 'image/webp' ||
      mimeType == 'image/avif') {
    return mimeType;
  }
  final lower = image.path.toLowerCase();
  if (lower.endsWith('.jpg') || lower.endsWith('.jpeg')) return 'image/jpeg';
  if (lower.endsWith('.png')) return 'image/png';
  if (lower.endsWith('.webp')) return 'image/webp';
  if (lower.endsWith('.avif')) return 'image/avif';
  return null;
}

String _imageFileName(XFile image) {
  final name = image.name.trim();
  if (name.isNotEmpty) return name;
  final extension = switch (_imageContentTypeFor(image)) {
    'image/png' => 'png',
    'image/webp' => 'webp',
    'image/avif' => 'avif',
    _ => 'jpg',
  };
  return 'tierloom-reel-cover.$extension';
}

String _filePickerErrorMessage(PlatformException error) {
  final detail = error.message ?? error.code;
  if (detail.trim().isEmpty) {
    return 'Could not open the video picker. Please try again.';
  }
  return 'Could not open the video picker: $detail';
}

String _friendlyReelCreateError(ApiException error) {
  final message = error.message.toLowerCase();
  if (error.statusCode == 404 &&
      message.contains('cannot') &&
      message.contains('/reels')) {
    return 'Reel posting is not available on this server yet.';
  }
  return error.message;
}

List<String> _extractHashtags(String value) {
  return RegExp(r'#([A-Za-z0-9_]+)')
      .allMatches(value)
      .map((match) => match.group(1)?.toLowerCase())
      .whereType<String>()
      .toSet()
      .take(20)
      .toList();
}

List<String> _extractMentions(String value) {
  return RegExp(r'@([A-Za-z0-9_.-]+)')
      .allMatches(value)
      .map((match) => match.group(1)?.toLowerCase())
      .whereType<String>()
      .toSet()
      .take(20)
      .toList();
}

List<String> _extractCampaignTags(String value) {
  return value
      .split(RegExp(r'[,#\s]+'))
      .map((tag) => tag.trim().toLowerCase())
      .where((tag) => tag.isNotEmpty)
      .toSet()
      .take(20)
      .toList();
}

String _fileSizeLabel(int bytes) {
  if (bytes < 1024) return '$bytes B';
  final kb = bytes / 1024;
  if (kb < 1024) return '${kb.toStringAsFixed(1)} KB';
  return '${(kb / 1024).toStringAsFixed(1)} MB';
}
