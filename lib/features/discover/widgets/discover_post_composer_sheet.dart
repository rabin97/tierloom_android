import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:flutter/services.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../auth/data/auth_models.dart';
import '../../auth/data/auth_session_store.dart';
import '../data/discover_api_service.dart';
import '../data/discover_models.dart';
import '../utils/discover_colors.dart';

class DiscoverPostComposerSheet extends StatefulWidget {
  const DiscoverPostComposerSheet({super.key, required this.repository});

  final DiscoverFeedRepository repository;

  static Future<DiscoverPost?> show(
    BuildContext context, {
    required DiscoverFeedRepository repository,
  }) {
    return showModalBottomSheet<DiscoverPost>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => DiscoverPostComposerSheet(repository: repository),
    );
  }

  @override
  State<DiscoverPostComposerSheet> createState() =>
      _DiscoverPostComposerSheetState();
}

class _DiscoverPostComposerSheetState extends State<DiscoverPostComposerSheet> {
  static const _titleLimit = 160;
  static const _bodyLimit = 8000;

  final _titleController = TextEditingController();
  final _bodyController = quill.QuillController.basic();
  final _bodyFocusNode = FocusNode();
  final _bodyScrollController = ScrollController();

  _ComposerCategory _category = _ComposerCategory.announcement;
  _ComposerMediaType _mediaType = _ComposerMediaType.text;
  PlatformFile? _upload;
  String? _submitError;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _bodyController.addListener(_clearSubmitError);
  }

  @override
  void dispose() {
    _bodyController.removeListener(_clearSubmitError);
    _titleController.dispose();
    _bodyController.dispose();
    _bodyFocusNode.dispose();
    _bodyScrollController.dispose();
    super.dispose();
  }

  void _clearSubmitError() {
    if (_submitError == null || !mounted) return;
    setState(() => _submitError = null);
  }

  void _resetDraft() {
    setState(() {
      _titleController.clear();
      _bodyController.document = quill.Document();
      _bodyController.updateSelection(
        const TextSelection.collapsed(offset: 0),
        quill.ChangeSource.local,
      );
      _category = _ComposerCategory.announcement;
      _mediaType = _ComposerMediaType.text;
      _upload = null;
      _submitError = null;
    });
  }

  Future<void> _pickFile() async {
    FilePickerResult? result;
    try {
      final shouldUseReadStream = !Platform.isIOS;
      result = await FilePicker.pickFiles(
        type: switch (_mediaType) {
          _ComposerMediaType.image => FileType.image,
          _ComposerMediaType.video => FileType.video,
          _ComposerMediaType.pdf => FileType.custom,
          _ComposerMediaType.text => FileType.any,
        },
        allowedExtensions: _mediaType == _ComposerMediaType.pdf
            ? const ['pdf']
            : null,
        withData: false,
        withReadStream: shouldUseReadStream,
      );
    } on PlatformException catch (error) {
      if (!mounted) return;
      setState(() => _submitError = _filePickerErrorMessage(error));
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _submitError = 'Could not open the file picker. Please try again.';
      });
      return;
    }

    final file = result?.files.single;
    if (file == null) return;
    setState(() {
      _upload = file;
      _submitError = null;
    });
  }

  void _setMediaType(_ComposerMediaType type) {
    setState(() {
      _mediaType = type;
      _upload = null;
      _submitError = null;
    });
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;

    final bodyPlainText = _bodyPlainText();
    final hasUpload = _mediaType != _ComposerMediaType.text && _upload != null;
    final fileName = _upload?.name ?? '';
    final body = bodyPlainText.isNotEmpty
        ? bodyPlainText
        : hasUpload
        ? 'Shared $fileName on Discover.'
        : '';

    if (body.isEmpty) {
      setState(() => _submitError = 'Add a short note or attach a file.');
      return;
    }
    if (_mediaType != _ComposerMediaType.text && _upload == null) {
      setState(() => _submitError = 'Choose a file for the selected media.');
      return;
    }
    if (body.length > _bodyLimit) {
      setState(
        () =>
            _submitError = 'Keep the description under $_bodyLimit characters.',
      );
      return;
    }

    final attachment = _attachmentForUpload();
    if (_mediaType != _ComposerMediaType.text && attachment == null) {
      setState(() => _submitError = 'The selected file could not be read.');
      return;
    }

    final title = _resolvedTitle(body, fileName);
    final draft = DiscoverCreatePostDraft(
      title: title,
      body: body,
      bodyJson: bodyPlainText.isNotEmpty
          ? _tipTapJsonFromQuill(_bodyController.document.toDelta().toJson())
          : _bodyJsonFromText(body),
      format: _category.format,
      formatLabel: _category.label,
      tone: _toneForCurrentUser(),
      mediaKind: _mediaType.serverKind,
      mediaTitle: title,
      mediaMeta: hasUpload ? fileName : null,
      mediaAspectRatio: _fallbackAspectRatio(),
      tags: _extractTags(body),
      modes: _mediaType == _ComposerMediaType.video
          ? const ['VIDEO', 'MOMENTUM']
          : const ['MOMENTUM'],
      attachment: attachment,
    );

    setState(() {
      _isSubmitting = true;
      _submitError = null;
    });

    try {
      final post = await widget.repository.createPost(draft);
      if (!mounted) return;
      Navigator.of(context).pop(post);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _submitError = error.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _submitError = 'Post failed. Please try again later.');
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  String _bodyPlainText() => _bodyController.document
      .toPlainText()
      .replaceAll(RegExp(r'\n+$'), '')
      .trim();

  DiscoverPostAttachment? _attachmentForUpload() {
    final file = _upload;
    final path = file?.path;
    final readStream = file?.readStream;
    if (file == null) return null;
    if ((path == null || path.isEmpty) && readStream == null) return null;

    return DiscoverPostAttachment(
      path: path,
      readStream: readStream,
      fileName: file.name,
      contentType: _contentTypeFor(file.name, _mediaType),
      contentLength: file.size,
    );
  }

  String _resolvedTitle(String body, String fileName) {
    final explicit = _titleController.text.trim();
    if (explicit.isNotEmpty) return explicit;
    if (body.isNotEmpty) {
      final collapsed = body.replaceAll(RegExp(r'\s+'), ' ');
      return collapsed.length > 80
          ? '${collapsed.substring(0, 80)}...'
          : collapsed;
    }
    return fileName.isNotEmpty ? fileName : 'New post';
  }

  String? _fallbackAspectRatio() {
    if (_mediaType == _ComposerMediaType.video &&
        _category == _ComposerCategory.ugcVideo) {
      return '9/16';
    }
    if (_mediaType == _ComposerMediaType.image) return '1/1';
    return null;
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
        minChildSize: 0.55,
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
                _ComposerHeader(colors: colors),
                Expanded(
                  child: ListView(
                    controller: scrollController,
                    padding: const EdgeInsets.fromLTRB(18, 8, 18, 18),
                    children: [
                      _SectionLabel(colors: colors, label: 'Post Category'),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _ComposerCategory.values.map((category) {
                          return _ChoiceChipButton(
                            colors: colors,
                            label: category.label,
                            icon: category.icon,
                            selected: _category == category,
                            onTap: () => setState(() => _category = category),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 18),
                      TextField(
                        controller: _titleController,
                        maxLength: _titleLimit,
                        style: AppTextStyles.titleMedium.copyWith(
                          color: colors.textPrimary,
                          letterSpacing: 0,
                        ),
                        decoration: _inputDecoration(
                          colors,
                          hint: 'Headline (optional)',
                        ),
                        onChanged: (_) => setState(() => _submitError = null),
                      ),
                      const SizedBox(height: 8),
                      _RichDescriptionEditor(
                        colors: colors,
                        controller: _bodyController,
                        focusNode: _bodyFocusNode,
                        scrollController: _bodyScrollController,
                      ),
                      const SizedBox(height: 10),
                      _SectionLabel(colors: colors, label: 'Attach Media'),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _ComposerMediaType.values.map((type) {
                          return _ChoiceChipButton(
                            colors: colors,
                            label: type.label,
                            icon: type.icon,
                            selected: _mediaType == type,
                            onTap: () => _setMediaType(type),
                          );
                        }).toList(),
                      ),
                      if (_mediaType != _ComposerMediaType.text) ...[
                        const SizedBox(height: 14),
                        _UploadPanel(
                          colors: colors,
                          mediaType: _mediaType,
                          upload: _upload,
                          onPick: _pickFile,
                          onClear: () => setState(() => _upload = null),
                        ),
                      ],
                      if (_submitError != null) ...[
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFF1F2),
                            border: Border.all(color: const Color(0xFFFDA4AF)),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            _submitError!,
                            style: AppTextStyles.bodySmall.copyWith(
                              color: const Color(0xFFBE123C),
                              letterSpacing: 0,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                _ComposerActions(
                  colors: colors,
                  isSubmitting: _isSubmitting,
                  onReset: _resetDraft,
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
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: colors.textMuted),
      filled: true,
      fillColor: colors.searchFill,
      counterStyle: TextStyle(color: colors.textMuted, fontSize: 11),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: colors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: colors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: colors.accent),
      ),
    );
  }
}

String _filePickerErrorMessage(PlatformException error) {
  final detail = error.message ?? error.code;
  if (detail.trim().isEmpty) {
    return 'Could not open the file picker. Please try again.';
  }
  return 'Could not open the file picker: $detail';
}

class _ComposerHeader extends StatelessWidget {
  const _ComposerHeader({required this.colors});

  final DiscoverColors colors;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 18, 10, 12),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: colors.accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(Icons.edit_outlined, color: colors.accent, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'New Post',
                  style: AppTextStyles.titleMedium.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0,
                  ),
                ),
                Text(
                  'Share your thoughts with the community',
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

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.colors, required this.label});

  final DiscoverColors colors;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        label,
        style: AppTextStyles.labelSmall.copyWith(
          color: colors.textMuted,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.6,
        ),
      ),
    );
  }
}

class _RichDescriptionEditor extends StatelessWidget {
  const _RichDescriptionEditor({
    required this.colors,
    required this.controller,
    required this.focusNode,
    required this.scrollController,
  });

  final DiscoverColors colors;
  final quill.QuillController controller;
  final FocusNode focusNode;
  final ScrollController scrollController;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: colors.searchFill,
        border: Border.all(color: colors.border),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
            child: quill.QuillSimpleToolbar(
              controller: controller,
              config: quill.QuillSimpleToolbarConfig(
                multiRowsDisplay: false,
                showDividers: false,
                showFontFamily: false,
                showFontSize: false,
                showSmallButton: false,
                showColorButton: false,
                showBackgroundColorButton: false,
                showAlignmentButtons: false,
                showLeftAlignment: false,
                showCenterAlignment: false,
                showRightAlignment: false,
                showJustifyAlignment: false,
                showListCheck: false,
                showCodeBlock: false,
                showIndent: false,
                showDirection: false,
                showSearchButton: false,
                showSubscript: false,
                showSuperscript: false,
                color: colors.searchFill,
                buttonOptions: quill.QuillSimpleToolbarButtonOptions(
                  base: quill.QuillToolbarBaseButtonOptions(
                    iconTheme: quill.QuillIconTheme(
                      iconButtonSelectedData: quill.IconButtonData(
                        color: colors.accent,
                      ),
                      iconButtonUnselectedData: quill.IconButtonData(
                        color: colors.textSecondary,
                      ),
                    ),
                    afterButtonPressed: focusNode.requestFocus,
                  ),
                ),
              ),
            ),
          ),
          Divider(height: 1, color: colors.border),
          SizedBox(
            height: 180,
            child: quill.QuillEditor(
              key: const ValueKey('discover-post-body-editor'),
              controller: controller,
              focusNode: focusNode,
              scrollController: scrollController,
              config: quill.QuillEditorConfig(
                placeholder: 'Share an update, win, collab, or idea...',
                padding: const EdgeInsets.all(14),
                customStyles: quill.DefaultStyles(
                  paragraph: quill.DefaultTextBlockStyle(
                    AppTextStyles.bodyMedium.copyWith(
                      color: colors.textPrimary,
                      letterSpacing: 0,
                      height: 1.45,
                    ),
                    const quill.HorizontalSpacing(0, 0),
                    const quill.VerticalSpacing(0, 0),
                    const quill.VerticalSpacing(0, 0),
                    null,
                  ),
                  placeHolder: quill.DefaultTextBlockStyle(
                    AppTextStyles.bodyMedium.copyWith(
                      color: colors.textMuted,
                      letterSpacing: 0,
                    ),
                    const quill.HorizontalSpacing(0, 0),
                    const quill.VerticalSpacing(0, 0),
                    const quill.VerticalSpacing(0, 0),
                    null,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChoiceChipButton extends StatelessWidget {
  const _ChoiceChipButton({
    required this.colors,
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final DiscoverColors colors;
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final foreground = selected ? colors.accent : colors.textSecondary;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: selected
              ? colors.accent.withValues(alpha: 0.1)
              : colors.searchFill,
          border: Border.all(
            color: selected
                ? colors.accent.withValues(alpha: 0.45)
                : colors.border,
          ),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: foreground),
            const SizedBox(width: 6),
            Text(
              label,
              style: AppTextStyles.labelMedium.copyWith(
                color: foreground,
                fontWeight: FontWeight.w700,
                letterSpacing: 0,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _UploadPanel extends StatelessWidget {
  const _UploadPanel({
    required this.colors,
    required this.mediaType,
    required this.upload,
    required this.onPick,
    required this.onClear,
  });

  final DiscoverColors colors;
  final _ComposerMediaType mediaType;
  final PlatformFile? upload;
  final VoidCallback onPick;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final file = upload;

    if (file == null) {
      return InkWell(
        onTap: onPick,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
          decoration: BoxDecoration(
            color: colors.searchFill,
            border: Border.all(color: colors.border),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            children: [
              Icon(
                Icons.upload_file_rounded,
                color: colors.textMuted,
                size: 28,
              ),
              const SizedBox(height: 8),
              Text(
                mediaType.pickLabel,
                style: AppTextStyles.titleSmall.copyWith(
                  color: colors.textPrimary,
                  letterSpacing: 0,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                mediaType.helpText,
                style: AppTextStyles.bodySmall.copyWith(
                  color: colors.textMuted,
                  letterSpacing: 0,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.searchFill,
        border: Border.all(color: colors.border),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          _UploadPreview(colors: colors, mediaType: mediaType, file: file),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  file.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.titleSmall.copyWith(
                    color: colors.textPrimary,
                    letterSpacing: 0,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${(file.size / 1024 / 1024).toStringAsFixed(2)} MB',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: colors.textMuted,
                    letterSpacing: 0,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onClear,
            icon: Icon(Icons.close_rounded, color: colors.textMuted),
          ),
        ],
      ),
    );
  }
}

class _UploadPreview extends StatelessWidget {
  const _UploadPreview({
    required this.colors,
    required this.mediaType,
    required this.file,
  });

  final DiscoverColors colors;
  final _ComposerMediaType mediaType;
  final PlatformFile file;

  @override
  Widget build(BuildContext context) {
    final path = file.path;
    if (mediaType == _ComposerMediaType.image && path != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Image.file(
          File(path),
          width: 58,
          height: 58,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => _fallback(),
        ),
      );
    }
    return _fallback();
  }

  Widget _fallback() {
    return Container(
      width: 58,
      height: 58,
      decoration: BoxDecoration(
        color: colors.mediaFill,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(mediaType.icon, color: colors.textMuted),
    );
  }
}

class _ComposerActions extends StatelessWidget {
  const _ComposerActions({
    required this.colors,
    required this.isSubmitting,
    required this.onReset,
    required this.onSubmit,
  });

  final DiscoverColors colors;
  final bool isSubmitting;
  final VoidCallback onReset;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
      decoration: BoxDecoration(
        color: colors.card,
        border: Border(top: BorderSide(color: colors.border)),
      ),
      child: Row(
        children: [
          OutlinedButton(
            onPressed: isSubmitting ? null : onReset,
            child: const Text('Reset'),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: FilledButton.icon(
              onPressed: isSubmitting ? null : onSubmit,
              icon: isSubmitting
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.arrow_forward_rounded),
              label: Text(isSubmitting ? 'Uploading...' : 'Post to Discover'),
            ),
          ),
        ],
      ),
    );
  }
}

enum _ComposerCategory {
  brandCollab('Brand Collab', 'BRAND_COLLAB', Icons.auto_awesome_outlined),
  announcement('Announcement', 'ANNOUNCEMENT', Icons.campaign_outlined),
  ugcVideo('UGC Video', 'UGC_VIDEO', Icons.videocam_outlined),
  collabRecap('Collab Recap', 'COLLAB_RECAP', Icons.file_copy_outlined),
  milestone('Milestone', 'MILESTONE', Icons.track_changes_outlined);

  const _ComposerCategory(this.label, this.format, this.icon);

  final String label;
  final String format;
  final IconData icon;
}

enum _ComposerMediaType {
  text('Text only', 'ANNOUNCEMENT', Icons.format_align_left_rounded),
  image('Image', 'PHOTO', Icons.image_outlined),
  video('Video', 'VIDEO', Icons.videocam_outlined),
  pdf('PDF', 'DOCUMENT', Icons.picture_as_pdf_outlined);

  const _ComposerMediaType(this.label, this.serverKind, this.icon);

  final String label;
  final String serverKind;
  final IconData icon;

  String get pickLabel => switch (this) {
    _ComposerMediaType.image => 'Upload an image',
    _ComposerMediaType.video => 'Upload a video',
    _ComposerMediaType.pdf => 'Upload a PDF',
    _ComposerMediaType.text => 'Choose a file',
  };

  String get helpText => switch (this) {
    _ComposerMediaType.image => 'PNG, JPG, GIF, WebP',
    _ComposerMediaType.video => 'MP4, MOV, WebM',
    _ComposerMediaType.pdf => 'PDF files only',
    _ComposerMediaType.text => '',
  };
}

String _contentTypeFor(String fileName, _ComposerMediaType mediaType) {
  final extension = fileName.split('.').last.toLowerCase();
  switch (extension) {
    case 'png':
      return 'image/png';
    case 'gif':
      return 'image/gif';
    case 'webp':
      return 'image/webp';
    case 'mp4':
      return 'video/mp4';
    case 'mov':
      return 'video/quicktime';
    case 'webm':
      return 'video/webm';
    case 'pdf':
      return 'application/pdf';
  }

  return switch (mediaType) {
    _ComposerMediaType.image => 'image/jpeg',
    _ComposerMediaType.video => 'video/mp4',
    _ComposerMediaType.pdf => 'application/pdf',
    _ComposerMediaType.text => 'application/octet-stream',
  };
}

Map<String, Object?> _bodyJsonFromText(String text) {
  final paragraphs = text
      .split(RegExp(r'\n{2,}'))
      .map((part) => part.trim())
      .where((part) => part.isNotEmpty)
      .toList();

  return {
    'type': 'doc',
    'content': [
      for (final paragraph in paragraphs)
        {
          'type': 'paragraph',
          'content': [
            {'type': 'text', 'text': paragraph},
          ],
        },
    ],
  };
}

Map<String, Object?> _tipTapJsonFromQuill(List<dynamic> deltaJson) {
  final lines = _quillLinesFromDelta(deltaJson);
  final content = <Map<String, Object?>>[];

  var index = 0;
  while (index < lines.length) {
    final listType = lines[index].listType;
    if (listType == null) {
      content.add(_blockNodeFromLine(lines[index]));
      index += 1;
      continue;
    }

    final items = <Map<String, Object?>>[];
    while (index < lines.length && lines[index].listType == listType) {
      items.add({
        'type': 'listItem',
        'content': [_paragraphNode(lines[index].content)],
      });
      index += 1;
    }

    content.add({
      'type': listType == 'ordered' ? 'orderedList' : 'bulletList',
      'content': items,
    });
  }

  return {
    'type': 'doc',
    'content': content.isEmpty ? const <Map<String, Object?>>[] : content,
  };
}

List<_QuillLine> _quillLinesFromDelta(List<dynamic> deltaJson) {
  final lines = <_QuillLine>[];
  var current = <Map<String, Object?>>[];

  for (final rawOperation in deltaJson) {
    if (rawOperation is! Map) continue;
    final insert = rawOperation['insert'];
    if (insert is! String) continue;

    final attributes = _asStringKeyMap(rawOperation['attributes']);
    var remaining = insert;

    while (remaining.isNotEmpty) {
      final newlineIndex = remaining.indexOf('\n');
      if (newlineIndex == -1) {
        current.addAll(_textNodes(remaining, attributes));
        remaining = '';
        continue;
      }

      final beforeNewline = remaining.substring(0, newlineIndex);
      if (beforeNewline.isNotEmpty) {
        current.addAll(_textNodes(beforeNewline, attributes));
      }

      lines.add(_QuillLine(current, attributes));
      current = <Map<String, Object?>>[];
      remaining = remaining.substring(newlineIndex + 1);
    }
  }

  if (current.isNotEmpty) {
    lines.add(_QuillLine(current, const {}));
  }

  return lines
      .where((line) => line.content.isNotEmpty || line.hasBlockFormatting)
      .toList(growable: false);
}

Map<String, Object?> _blockNodeFromLine(_QuillLine line) {
  final header = line.headerLevel;
  if (header != null) {
    return {
      'type': 'heading',
      'attrs': {'level': header},
      'content': line.content,
    };
  }

  if (line.isBlockquote) {
    return {
      'type': 'blockquote',
      'content': [_paragraphNode(line.content)],
    };
  }

  return _paragraphNode(line.content);
}

Map<String, Object?> _paragraphNode(List<Map<String, Object?>> content) => {
  'type': 'paragraph',
  if (content.isNotEmpty) 'content': content,
};

List<Map<String, Object?>> _textNodes(
  String text,
  Map<String, Object?> attributes,
) {
  if (text.isEmpty) return const [];
  final marks = _marksFromAttributes(attributes);
  return [
    {'type': 'text', 'text': text, if (marks.isNotEmpty) 'marks': marks},
  ];
}

List<Map<String, Object?>> _marksFromAttributes(
  Map<String, Object?> attributes,
) {
  final marks = <Map<String, Object?>>[];
  if (attributes['bold'] == true) marks.add({'type': 'bold'});
  if (attributes['italic'] == true) marks.add({'type': 'italic'});
  if (attributes['underline'] == true) marks.add({'type': 'underline'});
  if (attributes['strike'] == true) marks.add({'type': 'strike'});
  if (attributes['code'] == true) marks.add({'type': 'code'});

  final link = attributes['link'];
  if (link is String && link.trim().isNotEmpty) {
    marks.add({
      'type': 'link',
      'attrs': {'href': link.trim()},
    });
  }

  return marks;
}

Map<String, Object?> _asStringKeyMap(Object? value) {
  if (value is! Map) return const {};
  return value.map((key, value) => MapEntry('$key', value));
}

class _QuillLine {
  const _QuillLine(this.content, this.attributes);

  final List<Map<String, Object?>> content;
  final Map<String, Object?> attributes;

  bool get hasBlockFormatting =>
      headerLevel != null || isBlockquote || listType != null;

  int? get headerLevel {
    final header = attributes['header'];
    final parsed = header is num
        ? header.toInt()
        : header is String
        ? int.tryParse(header)
        : null;
    if (parsed == null) return null;
    return parsed.clamp(1, 6);
  }

  bool get isBlockquote => attributes['blockquote'] == true;

  String? get listType {
    final list = attributes['list'];
    if (list == 'ordered') return 'ordered';
    if (list == 'bullet') return 'bullet';
    return null;
  }
}

List<String> _extractTags(String text) {
  final seen = <String>{};
  final tags = <String>[];
  for (final match in RegExp(r'#[A-Za-z0-9_]+').allMatches(text)) {
    final tag = match.group(0)!.substring(1).toLowerCase();
    if (seen.add(tag)) tags.add(tag);
    if (tags.length == 20) break;
  }
  return tags;
}

String _toneForCurrentUser() {
  switch (authSessionStore.user?.systemRole) {
    case SystemRole.brand:
      return 'AMBER';
    case SystemRole.agency:
      return 'VIOLET';
    case SystemRole.admin:
    case SystemRole.moderator:
    case SystemRole.creator:
    case null:
      return 'CYAN';
  }
}
