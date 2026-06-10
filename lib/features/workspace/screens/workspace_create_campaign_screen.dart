import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_text_styles.dart';
import '../../auth/data/auth_session_store.dart';
import '../data/workspace_api_service.dart';
import '../data/workspace_models.dart';
import '../utils/workspace_helpers.dart';

class WorkspaceCreateCampaignScreen extends StatefulWidget {
  const WorkspaceCreateCampaignScreen({
    super.key,
    required this.workspaceId,
    required this.repository,
  });

  final String workspaceId;
  final WorkspaceRepository repository;

  @override
  State<WorkspaceCreateCampaignScreen> createState() =>
      _WorkspaceCreateCampaignScreenState();
}

class _WorkspaceCreateCampaignScreenState
    extends State<WorkspaceCreateCampaignScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _budgetController = TextEditingController();
  final _locationController = TextEditingController();
  final _noteController = TextEditingController();
  final _productNameController = TextEditingController();
  final _productDescriptionController = TextEditingController();
  final _productImageController = TextEditingController();
  final _coverImageController = TextEditingController();
  final _languagesController = TextEditingController(text: 'English');
  final _dosController = TextEditingController(
    text: 'Share the content preview before upload.',
  );
  final _dontsController = TextEditingController(
    text: 'Avoid featuring competing brands.',
  );

  String _campaignType = 'Paid';
  String _contentType = 'Creation + posting';
  String _tierRequirement = 'ANY';
  String _gender = 'All genders';
  bool _isPublic = true;
  bool _includeProduct = false;
  bool _exclusivityRequired = false;
  bool _isSubmitting = false;
  bool _isLaunching = false;
  int _reels = 1;
  int _stories = 2;
  int _posts = 1;
  int _youtubeSeconds = 0;
  int _creatorCount = 1;
  int _responseDays = 3;
  int? _minFollowers;
  int _ageMin = 18;
  int _ageMax = 30;
  int? _exclusivityDays;
  DateTime? _campaignEndDate;
  DateTime? _contentDeadline;
  final Set<String> _categories = {'BEAUTY'};
  final Set<String> _platforms = {'INSTAGRAM'};
  final Set<String> _contentTypes = {'REEL', 'STORY'};

  @override
  void dispose() {
    _titleController.dispose();
    _budgetController.dispose();
    _locationController.dispose();
    _noteController.dispose();
    _productNameController.dispose();
    _productDescriptionController.dispose();
    _productImageController.dispose();
    _coverImageController.dispose();
    _languagesController.dispose();
    _dosController.dispose();
    _dontsController.dispose();
    super.dispose();
  }

  Future<void> _submit({required bool launch}) async {
    if (_isSubmitting) return;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final isValid = _formKey.currentState?.validate() ?? false;
    if (!isValid) return;

    if (_reels + _stories + _posts + _youtubeSeconds <= 0) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Add at least one deliverable.')),
      );
      return;
    }

    setState(() {
      _isSubmitting = true;
      _isLaunching = launch;
    });

    try {
      final created = await widget.repository.createWorkspaceCampaign(_draft());
      if (launch) {
        await widget.repository.publishWorkspaceCampaign(created.id);
      }
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            launch ? 'Campaign launched.' : 'Campaign draft saved.',
          ),
        ),
      );
      navigator.pop(true);
    } catch (error) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text(workspaceErrorMessage(error))),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
          _isLaunching = false;
        });
      }
    }
  }

  WorkspaceCampaignDraft _draft() {
    return WorkspaceCampaignDraft(
      title: _titleController.text,
      type: _campaignType == 'Paid' ? 'SPONSORED_POST' : 'AFFILIATE',
      description: _noteController.text,
      numberOfReels: _reels,
      numberOfStories: _stories,
      numberOfPosts: _posts,
      numberOfVideos: _youtubeSeconds,
      maxCreators: _creatorCount,
      applicationWindowDays: _responseDays,
      isPublic: _isPublic,
      deliverableDos: _lines(_dosController.text),
      deliverableDonts: _lines(_dontsController.text),
      contentType: _contentType,
      budgetMax: _number(_budgetController.text),
      minFollowers: _minFollowers == 0 ? null : _minFollowers,
      tierRequirement: _tierRequirement,
      requiredNiches: _categories.toList(),
      targetPlatforms: _platforms.toList(),
      requiredContentTypes: _contentTypes.toList(),
      requiredLanguages: _lines(_languagesController.text),
      targetCountries: _lines(_locationController.text),
      targetGenders: _genderValues(_gender),
      targetAgeGroups: _ageGroups(_ageMin, _ageMax),
      exclusivityRequired: _exclusivityRequired,
      exclusivityDurationDays: _exclusivityDays,
      campaignEndDate: _campaignEndDate,
      contentDeadline: _contentDeadline,
      productName: _includeProduct ? _productNameController.text : null,
      productDescription: _includeProduct
          ? _productDescriptionController.text
          : null,
      productImageUrl: _includeProduct ? _productImageController.text : null,
      campaignImageUrl: _coverImageController.text,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = _CreateCampaignColors.of(context);
    final user = authSessionStore.user;
    final workspaceName = workspaceNameFor(user);
    final canCreate = widget.workspaceId.isNotEmpty;

    return Material(
      color: colors.background,
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _CreateHeader(
              colors: colors,
              workspaceName: workspaceName,
              onBack: () => Navigator.of(context).maybePop(),
            ),
            Expanded(
              child: Form(
                key: _formKey,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
                  children: [
                    if (!canCreate) ...[
                      _InlineNotice(
                        colors: colors,
                        icon: Icons.lock_outline_rounded,
                        title: 'Workspace unavailable',
                        message:
                            'This account does not have a workspace ready for campaign creation.',
                      ),
                      const SizedBox(height: 14),
                    ],
                    _Section(
                      colors: colors,
                      icon: Icons.campaign_outlined,
                      title: 'Setup',
                      child: Column(
                        children: [
                          _TextInput(
                            controller: _titleController,
                            colors: colors,
                            label: 'Campaign name',
                            hint: 'Spring launch creator brief',
                            validator: (value) {
                              final text = value?.trim() ?? '';
                              if (text.length < 3) {
                                return 'Campaign name is required.';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 14),
                          _TextInput(
                            controller: _coverImageController,
                            colors: colors,
                            label: 'Campaign cover image URL',
                            hint: 'https://...',
                            keyboardType: TextInputType.url,
                            optional: true,
                          ),
                          const SizedBox(height: 14),
                          _SegmentedPicker(
                            colors: colors,
                            label: 'Campaign type',
                            value: _campaignType,
                            options: const ['Paid', 'Barter'],
                            onChanged: (value) {
                              setState(() {
                                _campaignType = value;
                                if (value == 'Barter') _includeProduct = true;
                              });
                            },
                          ),
                          const SizedBox(height: 14),
                          _SegmentedPicker(
                            colors: colors,
                            label: 'Content type',
                            value: _contentType,
                            options: const [
                              'Creation + posting',
                              'Posting only',
                            ],
                            onChanged: (value) =>
                                setState(() => _contentType = value),
                          ),
                          const SizedBox(height: 14),
                          SwitchListTile.adaptive(
                            contentPadding: EdgeInsets.zero,
                            value: _includeProduct,
                            activeThumbColor: colors.accent,
                            title: Text(
                              'Include a free product',
                              style: _labelStyle(colors),
                            ),
                            subtitle: Text(
                              _campaignType == 'Barter'
                                  ? 'Required for barter collaborations.'
                                  : 'Creators receive a seeded product.',
                              style: _helperStyle(colors),
                            ),
                            onChanged: _campaignType == 'Barter'
                                ? null
                                : (value) =>
                                      setState(() => _includeProduct = value),
                          ),
                          if (_includeProduct) ...[
                            const SizedBox(height: 8),
                            _TextInput(
                              controller: _productNameController,
                              colors: colors,
                              label: 'Product name',
                              hint: 'GlowLab Barrier Serum Kit',
                              validator: (value) {
                                if (!_includeProduct) return null;
                                if ((value?.trim() ?? '').isEmpty) {
                                  return 'Product name is required.';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 14),
                            _TextInput(
                              controller: _productDescriptionController,
                              colors: colors,
                              label: 'Product description',
                              hint:
                                  'Describe what creators receive and how it should appear.',
                              minLines: 3,
                              maxLines: 5,
                              validator: (value) {
                                if (!_includeProduct) return null;
                                if ((value?.trim() ?? '').isEmpty) {
                                  return 'Product description is required.';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 14),
                            _TextInput(
                              controller: _productImageController,
                              colors: colors,
                              label: 'Product image URL',
                              hint: 'https://...',
                              keyboardType: TextInputType.url,
                              optional: true,
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    _Section(
                      colors: colors,
                      icon: Icons.groups_2_outlined,
                      title: 'Targeting',
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: _NumberStepper(
                                  colors: colors,
                                  label: 'Creators',
                                  value: _creatorCount,
                                  min: 1,
                                  max: 1000,
                                  onChanged: (value) =>
                                      setState(() => _creatorCount = value),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _NumberStepper(
                                  colors: colors,
                                  label: 'Response days',
                                  value: _responseDays,
                                  min: 1,
                                  max: 60,
                                  onChanged: (value) =>
                                      setState(() => _responseDays = value),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          _TextInput(
                            controller: _budgetController,
                            colors: colors,
                            label: 'Campaign budget (INR)',
                            hint: '25000',
                            optional: true,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                          ),
                          const SizedBox(height: 14),
                          _TextInput(
                            controller: _locationController,
                            colors: colors,
                            label: 'Influencer location',
                            hint: 'Pan India, Mumbai',
                            optional: true,
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: _DropdownInput<String>(
                                  colors: colors,
                                  label: 'Tier requirement',
                                  value: _tierRequirement,
                                  items: _tierOptions,
                                  onChanged: (value) => setState(
                                    () => _tierRequirement = value ?? 'ANY',
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _DropdownInput<int?>(
                                  colors: colors,
                                  label: 'Min followers',
                                  value: _minFollowers,
                                  items: _followerOptions,
                                  onChanged: (value) =>
                                      setState(() => _minFollowers = value),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          _SegmentedPicker(
                            colors: colors,
                            label: 'Visibility',
                            value: _isPublic ? 'Open call' : 'Targeted',
                            options: const ['Open call', 'Targeted'],
                            onChanged: (value) => setState(
                              () => _isPublic = value == 'Open call',
                            ),
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: _DropdownInput<String>(
                                  colors: colors,
                                  label: 'Gender',
                                  value: _gender,
                                  items: _genderOptions,
                                  onChanged: (value) => setState(
                                    () => _gender = value ?? 'All genders',
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _AgeRangeButton(
                                  colors: colors,
                                  min: _ageMin,
                                  max: _ageMax,
                                  onTap: _pickAgeRange,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          _ChipMultiSelect(
                            colors: colors,
                            label: 'Required categories',
                            options: _categoryOptions,
                            selected: _categories,
                            onChanged: (value) =>
                                setState(() => _replaceSet(_categories, value)),
                          ),
                          const SizedBox(height: 14),
                          _ChipMultiSelect(
                            colors: colors,
                            label: 'Required platforms',
                            options: _platformOptions,
                            selected: _platforms,
                            onChanged: (value) =>
                                setState(() => _replaceSet(_platforms, value)),
                          ),
                          const SizedBox(height: 14),
                          _TextInput(
                            controller: _languagesController,
                            colors: colors,
                            label: 'Required languages',
                            hint: 'Hindi, English',
                            optional: true,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    _Section(
                      colors: colors,
                      icon: Icons.view_carousel_outlined,
                      title: 'Deliverables',
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: _NumberStepper(
                                  colors: colors,
                                  label: 'Reels',
                                  value: _reels,
                                  max: 50,
                                  onChanged: (value) =>
                                      setState(() => _reels = value),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _NumberStepper(
                                  colors: colors,
                                  label: 'Stories',
                                  value: _stories,
                                  max: 50,
                                  onChanged: (value) =>
                                      setState(() => _stories = value),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: _NumberStepper(
                                  colors: colors,
                                  label: 'Posts',
                                  value: _posts,
                                  max: 50,
                                  onChanged: (value) =>
                                      setState(() => _posts = value),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _NumberStepper(
                                  colors: colors,
                                  label: 'YT seconds',
                                  value: _youtubeSeconds,
                                  max: 3600,
                                  step: 30,
                                  onChanged: (value) =>
                                      setState(() => _youtubeSeconds = value),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          _ChipMultiSelect(
                            colors: colors,
                            label: 'Required content types',
                            options: _mediaOptions,
                            selected: _contentTypes,
                            onChanged: (value) => setState(
                              () => _replaceSet(_contentTypes, value),
                            ),
                          ),
                          const SizedBox(height: 12),
                          SwitchListTile.adaptive(
                            contentPadding: EdgeInsets.zero,
                            value: _exclusivityRequired,
                            activeThumbColor: colors.accent,
                            title: Text(
                              'Require creator exclusivity',
                              style: _labelStyle(colors),
                            ),
                            subtitle: Text(
                              'Creators cannot work with competing brands during the period.',
                              style: _helperStyle(colors),
                            ),
                            onChanged: (value) => setState(() {
                              _exclusivityRequired = value;
                              _exclusivityDays ??= 30;
                            }),
                          ),
                          if (_exclusivityRequired) ...[
                            const SizedBox(height: 8),
                            _NumberStepper(
                              colors: colors,
                              label: 'Exclusivity days',
                              value: _exclusivityDays ?? 30,
                              min: 1,
                              max: 365,
                              onChanged: (value) =>
                                  setState(() => _exclusivityDays = value),
                            ),
                          ],
                          const SizedBox(height: 14),
                          _TextInput(
                            controller: _noteController,
                            colors: colors,
                            label: 'Deliverables note',
                            hint:
                                'Explain the brand context, content angle, and expectations.',
                            minLines: 5,
                            maxLines: 8,
                            validator: (value) {
                              if ((value?.trim() ?? '').length < 12) {
                                return 'Campaign note should give creators enough context.';
                              }
                              return null;
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    _Section(
                      colors: colors,
                      icon: Icons.event_available_outlined,
                      title: 'Timeline',
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: _DateButton(
                                  colors: colors,
                                  label: 'Campaign ends',
                                  value: _campaignEndDate,
                                  onTap: () => _pickDate(
                                    value: _campaignEndDate,
                                    onPicked: (date) =>
                                        setState(() => _campaignEndDate = date),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _DateButton(
                                  colors: colors,
                                  label: 'Content deadline',
                                  value: _contentDeadline,
                                  onTap: () => _pickDate(
                                    value: _contentDeadline,
                                    onPicked: (date) =>
                                        setState(() => _contentDeadline = date),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    _Section(
                      colors: colors,
                      icon: Icons.rule_folder_outlined,
                      title: 'Do\'s and don\'ts',
                      child: Column(
                        children: [
                          _TextInput(
                            controller: _dosController,
                            colors: colors,
                            label: 'Do\'s',
                            hint: 'Add one per line',
                            minLines: 3,
                            maxLines: 5,
                            validator: (value) {
                              if (_lines(value ?? '').isEmpty) {
                                return 'Add at least one do.';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 14),
                          _TextInput(
                            controller: _dontsController,
                            colors: colors,
                            label: 'Don\'ts',
                            hint: 'Add one per line',
                            minLines: 3,
                            maxLines: 5,
                            validator: (value) {
                              if (_lines(value ?? '').isEmpty) {
                                return 'Add at least one don\'t.';
                              }
                              return null;
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            _BottomActions(
              colors: colors,
              enabled: canCreate && !_isSubmitting,
              isSubmitting: _isSubmitting,
              isLaunching: _isLaunching,
              onSaveDraft: () => _submit(launch: false),
              onLaunch: () => _submit(launch: true),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickDate({
    required DateTime? value,
    required ValueChanged<DateTime?> onPicked,
  }) async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: value ?? now.add(const Duration(days: 7)),
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 3),
    );
    if (date != null) onPicked(date);
  }

  Future<void> _pickAgeRange() async {
    var values = RangeValues(_ageMin.toDouble(), _ageMax.toDouble());
    final picked = await showModalBottomSheet<RangeValues>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        final colors = _CreateCampaignColors.of(context);
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Age range',
                    style: AppTextStyles.titleMedium.copyWith(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    '${values.start.round()} - ${values.end.round()}',
                    style: AppTextStyles.headlineSmall.copyWith(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  RangeSlider(
                    min: 13,
                    max: 65,
                    divisions: 52,
                    values: values,
                    activeColor: colors.accent,
                    labels: RangeLabels(
                      values.start.round().toString(),
                      values.end.round().toString(),
                    ),
                    onChanged: (next) => setSheetState(() => values = next),
                  ),
                  const SizedBox(height: 8),
                  FilledButton(
                    onPressed: () => Navigator.of(context).pop(values),
                    child: const Text('Apply'),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
    if (picked == null) return;
    setState(() {
      _ageMin = picked.start.round();
      _ageMax = picked.end.round();
    });
  }
}

class _CreateHeader extends StatelessWidget {
  const _CreateHeader({
    required this.colors,
    required this.workspaceName,
    required this.onBack,
  });

  final _CreateCampaignColors colors;
  final String workspaceName;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.background,
        border: Border(bottom: BorderSide(color: colors.border)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
        child: Row(
          children: [
            IconButton.filledTonal(
              onPressed: onBack,
              icon: const Icon(Icons.arrow_back_rounded, size: 20),
              tooltip: 'Back to campaign board',
              style: IconButton.styleFrom(
                backgroundColor: colors.panel,
                foregroundColor: colors.textPrimary,
                fixedSize: const Size.square(40),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(color: colors.border),
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    workspaceName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.labelSmall.copyWith(
                      color: colors.textMuted,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.4,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Create campaign',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.titleLarge.copyWith(
                      color: colors.textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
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

class _Section extends StatelessWidget {
  const _Section({
    required this.colors,
    required this.icon,
    required this.title,
    required this.child,
  });

  final _CreateCampaignColors colors;
  final IconData icon;
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: colors.accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: colors.accent, size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.titleMedium.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}

class _TextInput extends StatelessWidget {
  const _TextInput({
    required this.controller,
    required this.colors,
    required this.label,
    required this.hint,
    this.optional = false,
    this.validator,
    this.keyboardType,
    this.inputFormatters,
    this.minLines = 1,
    this.maxLines = 1,
  });

  final TextEditingController controller;
  final _CreateCampaignColors colors;
  final String label;
  final String hint;
  final bool optional;
  final String? Function(String?)? validator;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final int minLines;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _InputLabel(colors: colors, label: label, optional: optional),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          validator: validator,
          keyboardType: keyboardType,
          inputFormatters: inputFormatters,
          minLines: minLines,
          maxLines: maxLines,
          style: AppTextStyles.bodyMedium.copyWith(
            color: colors.textPrimary,
            letterSpacing: 0,
          ),
          decoration: _inputDecoration(colors, hint),
        ),
      ],
    );
  }
}

class _SegmentedPicker extends StatelessWidget {
  const _SegmentedPicker({
    required this.colors,
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  final _CreateCampaignColors colors;
  final String label;
  final String value;
  final List<String> options;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _InputLabel(colors: colors, label: label),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: colors.panel,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: colors.border),
          ),
          child: Row(
            children: [
              for (final option in options)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: InkWell(
                      onTap: () => onChanged(option),
                      borderRadius: BorderRadius.circular(6),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: value == option
                              ? colors.textPrimary
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          option,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: AppTextStyles.labelMedium.copyWith(
                            color: value == option
                                ? colors.inverseText
                                : colors.textSecondary,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _NumberStepper extends StatelessWidget {
  const _NumberStepper({
    required this.colors,
    required this.label,
    required this.value,
    required this.onChanged,
    this.min = 0,
    this.max = 100,
    this.step = 1,
  });

  final _CreateCampaignColors colors;
  final String label;
  final int value;
  final int min;
  final int max;
  final int step;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: colors.panel,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: _helperStyle(colors).copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _StepperButton(
                colors: colors,
                icon: Icons.remove_rounded,
                onTap: value <= min
                    ? null
                    : () => onChanged((value - step).clamp(min, max)),
              ),
              Expanded(
                child: Text(
                  '$value',
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.titleMedium.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              _StepperButton(
                colors: colors,
                icon: Icons.add_rounded,
                onTap: value >= max
                    ? null
                    : () => onChanged((value + step).clamp(min, max)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StepperButton extends StatelessWidget {
  const _StepperButton({
    required this.colors,
    required this.icon,
    required this.onTap,
  });

  final _CreateCampaignColors colors;
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onTap,
      icon: Icon(icon, size: 18),
      style: IconButton.styleFrom(
        fixedSize: const Size.square(32),
        padding: EdgeInsets.zero,
        backgroundColor: colors.card,
        foregroundColor: colors.textPrimary,
        disabledForegroundColor: colors.textMuted.withValues(alpha: 0.5),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(color: colors.border),
        ),
      ),
    );
  }
}

class _DropdownInput<T> extends StatelessWidget {
  const _DropdownInput({
    required this.colors,
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  final _CreateCampaignColors colors;
  final String label;
  final T value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _InputLabel(colors: colors, label: label),
        const SizedBox(height: 8),
        DropdownButtonFormField<T>(
          initialValue: value,
          items: items,
          onChanged: onChanged,
          dropdownColor: colors.card,
          iconEnabledColor: colors.textMuted,
          style: AppTextStyles.bodyMedium.copyWith(
            color: colors.textPrimary,
            letterSpacing: 0,
          ),
          decoration: _inputDecoration(colors, ''),
        ),
      ],
    );
  }
}

class _ChipMultiSelect extends StatelessWidget {
  const _ChipMultiSelect({
    required this.colors,
    required this.label,
    required this.options,
    required this.selected,
    required this.onChanged,
  });

  final _CreateCampaignColors colors;
  final String label;
  final List<_Option> options;
  final Set<String> selected;
  final ValueChanged<Set<String>> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _InputLabel(colors: colors, label: label, optional: true),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final option in options)
              FilterChip(
                selected: selected.contains(option.value),
                label: Text(option.label),
                onSelected: (isSelected) {
                  final next = Set<String>.from(selected);
                  if (isSelected) {
                    next.add(option.value);
                  } else {
                    next.remove(option.value);
                  }
                  onChanged(next);
                },
                backgroundColor: colors.panel,
                selectedColor: colors.accent.withValues(alpha: 0.18),
                side: BorderSide(
                  color: selected.contains(option.value)
                      ? colors.accent.withValues(alpha: 0.65)
                      : colors.border,
                ),
                checkmarkColor: colors.accent,
                labelStyle: AppTextStyles.labelMedium.copyWith(
                  color: selected.contains(option.value)
                      ? colors.textPrimary
                      : colors.textSecondary,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0,
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _DateButton extends StatelessWidget {
  const _DateButton({
    required this.colors,
    required this.label,
    required this.value,
    required this.onTap,
  });

  final _CreateCampaignColors colors;
  final String label;
  final DateTime? value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return _ActionField(
      colors: colors,
      label: label,
      value: value == null
          ? 'Optional'
          : '${value!.day.toString().padLeft(2, '0')}/${value!.month.toString().padLeft(2, '0')}/${value!.year}',
      icon: Icons.calendar_month_outlined,
      onTap: onTap,
    );
  }
}

class _AgeRangeButton extends StatelessWidget {
  const _AgeRangeButton({
    required this.colors,
    required this.min,
    required this.max,
    required this.onTap,
  });

  final _CreateCampaignColors colors;
  final int min;
  final int max;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return _ActionField(
      colors: colors,
      label: 'Age range',
      value: '$min - $max',
      icon: Icons.tune_rounded,
      onTap: onTap,
    );
  }
}

class _ActionField extends StatelessWidget {
  const _ActionField({
    required this.colors,
    required this.label,
    required this.value,
    required this.icon,
    required this.onTap,
  });

  final _CreateCampaignColors colors;
  final String label;
  final String value;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _InputLabel(colors: colors, label: label, optional: true),
        const SizedBox(height: 8),
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: Container(
            height: 52,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: colors.panel,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: colors.border),
            ),
            child: Row(
              children: [
                Icon(icon, size: 18, color: colors.textMuted),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _InputLabel extends StatelessWidget {
  const _InputLabel({
    required this.colors,
    required this.label,
    this.optional = false,
  });

  final _CreateCampaignColors colors;
  final String label;
  final bool optional;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: _labelStyle(colors),
          ),
        ),
        if (optional) Text('Optional', style: _helperStyle(colors)),
      ],
    );
  }
}

class _InlineNotice extends StatelessWidget {
  const _InlineNotice({
    required this.colors,
    required this.icon,
    required this.title,
    required this.message,
  });

  final _CreateCampaignColors colors;
  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.warningSoft,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: colors.warning.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: colors.warning, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: _labelStyle(
                    colors,
                  ).copyWith(color: colors.textPrimary),
                ),
                const SizedBox(height: 4),
                Text(message, style: _helperStyle(colors)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BottomActions extends StatelessWidget {
  const _BottomActions({
    required this.colors,
    required this.enabled,
    required this.isSubmitting,
    required this.isLaunching,
    required this.onSaveDraft,
    required this.onLaunch,
  });

  final _CreateCampaignColors colors;
  final bool enabled;
  final bool isSubmitting;
  final bool isLaunching;
  final VoidCallback onSaveDraft;
  final VoidCallback onLaunch;

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.paddingOf(context).bottom + 12;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.background.withValues(alpha: 0.96),
        border: Border(top: BorderSide(color: colors.border)),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, 12, 16, bottomPadding),
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: enabled ? onSaveDraft : null,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                  side: BorderSide(color: colors.border),
                  foregroundColor: colors.textPrimary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                child: isSubmitting && !isLaunching
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Save draft'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton.icon(
                onPressed: enabled ? onLaunch : null,
                icon: isSubmitting && isLaunching
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.rocket_launch_outlined, size: 18),
                label: const Text('Launch'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                  backgroundColor: colors.textPrimary,
                  foregroundColor: colors.inverseText,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

@immutable
class _CreateCampaignColors {
  const _CreateCampaignColors({
    required this.background,
    required this.card,
    required this.panel,
    required this.border,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.inverseText,
    required this.accent,
    required this.warning,
    required this.warningSoft,
  });

  final Color background;
  final Color card;
  final Color panel;
  final Color border;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color inverseText;
  final Color accent;
  final Color warning;
  final Color warningSoft;

  static _CreateCampaignColors of(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (isDark) {
      return const _CreateCampaignColors(
        background: Color(0xFF09121A),
        card: Color(0xFF0D1A26),
        panel: Color(0xFF111827),
        border: Color(0x1FFFFFFF),
        textPrimary: Colors.white,
        textSecondary: Color(0xFFCBD5E1),
        textMuted: Color(0xFF94A3B8),
        inverseText: Color(0xFF070D16),
        accent: Color(0xFF22D3EE),
        warning: Color(0xFFF97316),
        warningSoft: Color(0x26F97316),
      );
    }
    return const _CreateCampaignColors(
      background: Color(0xFFF8FAFC),
      card: Colors.white,
      panel: Color(0xFFF1F5F9),
      border: Color(0xFFE2E8F0),
      textPrimary: Color(0xFF0F172A),
      textSecondary: Color(0xFF475569),
      textMuted: Color(0xFF64748B),
      inverseText: Colors.white,
      accent: Color(0xFF0891B2),
      warning: Color(0xFFC2410C),
      warningSoft: Color(0xFFFFEDD5),
    );
  }
}

InputDecoration _inputDecoration(_CreateCampaignColors colors, String hint) {
  return InputDecoration(
    hintText: hint,
    hintStyle: AppTextStyles.bodyMedium.copyWith(
      color: colors.textMuted,
      letterSpacing: 0,
    ),
    filled: true,
    fillColor: colors.panel,
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: BorderSide(color: colors.border),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: BorderSide(color: colors.border),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: BorderSide(color: colors.accent),
    ),
    errorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: const BorderSide(color: Color(0xFFFB7185)),
    ),
  );
}

TextStyle _labelStyle(_CreateCampaignColors colors) {
  return AppTextStyles.labelLarge.copyWith(
    color: colors.textPrimary,
    fontWeight: FontWeight.w800,
    letterSpacing: 0,
  );
}

TextStyle _helperStyle(_CreateCampaignColors colors) {
  return AppTextStyles.bodySmall.copyWith(
    color: colors.textMuted,
    letterSpacing: 0,
  );
}

void _replaceSet(Set<String> target, Set<String> value) {
  target
    ..clear()
    ..addAll(value);
}

num? _number(String value) {
  final cleaned = value.replaceAll(RegExp(r'[^0-9.]'), '').trim();
  if (cleaned.isEmpty) return null;
  return num.tryParse(cleaned);
}

List<String> _lines(String value) => value
    .split(RegExp(r'[\n,]+'))
    .map((part) => part.trim())
    .where((part) => part.isNotEmpty)
    .toList(growable: false);

List<String> _genderValues(String gender) {
  switch (gender) {
    case 'Women':
      return const ['FEMALE'];
    case 'Men':
      return const ['MALE'];
    case 'Non-binary':
      return const ['NON_BINARY'];
    default:
      return const [];
  }
}

List<String> _ageGroups(int min, int max) {
  final groups = <String>[];
  if (min <= 17) groups.add('AGE_13_17');
  if (max >= 18 && min <= 24) groups.add('AGE_18_24');
  if (max >= 25 && min <= 34) groups.add('AGE_25_34');
  if (max >= 35 && min <= 44) groups.add('AGE_35_44');
  if (max >= 45 && min <= 54) groups.add('AGE_45_54');
  if (max >= 55) groups.add('AGE_55_PLUS');
  return groups.isEmpty ? const ['AGE_18_24', 'AGE_25_34'] : groups;
}

class _Option {
  const _Option(this.value, this.label);

  final String value;
  final String label;
}

const _categoryOptions = [
  _Option('FASHION', 'Fashion'),
  _Option('BEAUTY', 'Beauty'),
  _Option('TECH', 'Tech'),
  _Option('FOOD', 'Food'),
  _Option('TRAVEL', 'Travel'),
  _Option('FITNESS', 'Fitness'),
  _Option('LIFESTYLE', 'Lifestyle'),
  _Option('FINANCE', 'Finance'),
  _Option('EDUCATION', 'Education'),
  _Option('SAAS', 'SaaS'),
];

const _platformOptions = [
  _Option('INSTAGRAM', 'Instagram'),
  _Option('YOUTUBE', 'YouTube'),
  _Option('TIKTOK', 'TikTok'),
  _Option('TWITTER_X', 'X / Twitter'),
  _Option('LINKEDIN', 'LinkedIn'),
  _Option('BLOG', 'Blog'),
];

const _mediaOptions = [
  _Option('IMAGE', 'Image'),
  _Option('VIDEO', 'Video'),
  _Option('REEL', 'Reel'),
  _Option('STORY', 'Story'),
  _Option('CAROUSEL', 'Carousel'),
  _Option('BLOG_POST', 'Blog post'),
];

final _tierOptions = const [
  DropdownMenuItem(value: 'ANY', child: Text('Open to all')),
  DropdownMenuItem(value: 'RISING_PLUS', child: Text('Rising and above')),
  DropdownMenuItem(value: 'TRUSTED_PLUS', child: Text('Trusted and above')),
  DropdownMenuItem(value: 'PRO_PLUS', child: Text('Pro and above')),
  DropdownMenuItem(value: 'ELITE_ONLY', child: Text('Elite only')),
];

final _followerOptions = const [
  DropdownMenuItem<int?>(value: null, child: Text('Any amount')),
  DropdownMenuItem<int?>(value: 1000, child: Text('1,000+')),
  DropdownMenuItem<int?>(value: 5000, child: Text('5,000+')),
  DropdownMenuItem<int?>(value: 10000, child: Text('10,000+')),
  DropdownMenuItem<int?>(value: 50000, child: Text('50,000+')),
  DropdownMenuItem<int?>(value: 100000, child: Text('1 Lakh+')),
];

final _genderOptions = const [
  DropdownMenuItem(value: 'All genders', child: Text('All genders')),
  DropdownMenuItem(value: 'Women', child: Text('Women')),
  DropdownMenuItem(value: 'Men', child: Text('Men')),
  DropdownMenuItem(value: 'Non-binary', child: Text('Non-binary')),
];
