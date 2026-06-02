import 'package:flutter/material.dart';

import '../../../core/theme/app_text_styles.dart';
import '../data/campaign_api_service.dart';
import '../data/campaign_models.dart';
import '../utils/campaign_colors.dart';
import '../utils/campaign_helpers.dart';
import '../widgets/campaign_details_body.dart';
import '../widgets/campaign_empty_or_error.dart';
import '../widgets/campaign_typography.dart';
import '../widgets/pitch_sheet.dart';

class CampaignDetailsScreen extends StatefulWidget {
  const CampaignDetailsScreen({
    super.key,
    required this.campaignId,
    required this.repository,
    this.initialCampaign,
    this.onCampaignUpdated,
  });

  final String campaignId;
  final CampaignRepository repository;
  final CampaignRecord? initialCampaign;
  final ValueChanged<CampaignRecord>? onCampaignUpdated;

  @override
  State<CampaignDetailsScreen> createState() =>
      _CampaignDetailsScreenState();
}

class _CampaignDetailsScreenState extends State<CampaignDetailsScreen> {
  CampaignRecord? _campaign;
  bool _isLoading = true;
  bool _isPitching = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _campaign = widget.initialCampaign;
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = _campaign == null;
      _error = null;
    });

    try {
      final campaign =
          await widget.repository.fetchCampaign(widget.campaignId);
      if (!mounted) return;
      setState(() => _campaign = campaign);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = campaignErrorMessage(error));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _pitch() async {
    final campaign = _campaign;
    if (campaign == null || campaign.hasApplied || _isPitching) return;

    final pitch = await showModalBottomSheet<CampaignPitch>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => PitchSheet(campaign: campaign),
    );
    if (pitch == null) return;

    setState(() => _isPitching = true);
    try {
      await widget.repository.pitchCampaign(
        campaignId: campaign.id,
        pitch: pitch,
      );
      if (!mounted) return;
      final updated = campaign.copyWith(hasApplied: true);
      setState(() => _campaign = updated);
      widget.onCampaignUpdated?.call(updated);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pitch sent to the brand.')),
      );
    } catch (error) {
      if (!mounted) return;
      final message = campaignErrorMessage(error);
      if (message.toLowerCase().contains('already applied')) {
        final updated = campaign.copyWith(hasApplied: true);
        setState(() => _campaign = updated);
        widget.onCampaignUpdated?.call(updated);
      }
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    } finally {
      if (mounted) setState(() => _isPitching = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = CampaignColors.of(context);
    final campaign = _campaign;

    return CampaignTypography(
      child: Scaffold(
        backgroundColor: colors.background,
        appBar: AppBar(
          title: Text(
            'Campaign details',
            style: AppTextStyles.titleLarge.copyWith(
              color: colors.textPrimary,
              letterSpacing: 0,
              fontFamilyFallback: campaignFontFallback,
            ),
          ),
          backgroundColor: colors.background,
          surfaceTintColor: Colors.transparent,
        ),
        body: _isLoading && campaign == null
            ? Center(
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: colors.accent,
                ),
              )
            : campaign == null
            ? CampaignEmptyOrError(
                colors: colors,
                title: 'Campaign not found',
                message: _error ?? 'The brief may have moved or closed.',
                actionLabel: 'Retry',
                onAction: _load,
              )
            : CampaignDetailsBody(
                campaign: campaign,
                colors: colors,
                isPitching: _isPitching,
                onPitch: _pitch,
                onRefresh: _load,
              ),
      ),
    );
  }
}
