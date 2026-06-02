import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../data/campaign_models.dart';
import '../utils/campaign_colors.dart';
import '../utils/campaign_helpers.dart';
import 'campaign_typography.dart';

class PitchSheet extends StatefulWidget {
  const PitchSheet({super.key, required this.campaign});

  final CampaignRecord campaign;

  @override
  State<PitchSheet> createState() => _PitchSheetState();
}

class _PitchSheetState extends State<PitchSheet> {
  final _formKey = GlobalKey<FormState>();
  final _messageController = TextEditingController();
  final _rateController = TextEditingController();
  final _portfolioController = TextEditingController();
  String _currency = 'INR';

  @override
  void dispose() {
    _messageController.dispose();
    _rateController.dispose();
    _portfolioController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final portfolioUrls = _portfolioController.text
        .split(RegExp(r'[\n,]'))
        .map((url) => url.trim())
        .where((url) => url.isNotEmpty)
        .toList();
    Navigator.of(context).pop(
      CampaignPitch(
        pitchMessage: _messageController.text,
        proposedRate: num.tryParse(_rateController.text.trim()),
        currency: _currency,
        portfolioUrls: portfolioUrls,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = CampaignColors.of(context);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return CampaignTypography(
      child: Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: colors.card,
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(22)),
            border: Border(top: BorderSide(color: colors.border)),
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Center(
                    child: Container(
                      width: 42,
                      height: 4,
                      decoration: BoxDecoration(
                        color: colors.border,
                        borderRadius:
                            BorderRadius.circular(AppRadius.full),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Pitch a Collaboration',
                    style: AppTextStyles.titleLarge.copyWith(
                      color: colors.textPrimary,
                      letterSpacing: 0,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    widget.campaign.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: colors.textMuted,
                      letterSpacing: 0,
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _messageController,
                    minLines: 5,
                    maxLines: 7,
                    textInputAction: TextInputAction.newline,
                    style: campaignInputTextStyle(colors),
                    decoration: campaignInputDecoration(
                      colors,
                      labelText: 'Pitch message',
                      hintText:
                          'Share why you are a fit, your content idea, and timing.',
                      alignLabelWithHint: true,
                    ),
                    validator: (value) {
                      if (value == null || value.trim().length < 20) {
                        return 'Add a pitch message with at least 20 characters.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      SizedBox(
                        width: 104,
                        child: DropdownButtonFormField<String>(
                          initialValue: _currency,
                          style: campaignInputTextStyle(colors),
                          decoration: campaignInputDecoration(
                            colors,
                            labelText: 'Currency',
                          ),
                          items: const ['INR', 'USD', 'EUR', 'GBP']
                              .map(
                                (currency) => DropdownMenuItem(
                                  value: currency,
                                  child: Text(
                                    currency,
                                    style: campaignInputTextStyle(colors),
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: (value) {
                            if (value != null) {
                              setState(() => _currency = value);
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: _rateController,
                          keyboardType: TextInputType.number,
                          style: campaignInputTextStyle(colors),
                          decoration: campaignInputDecoration(
                            colors,
                            labelText: 'Proposed rate',
                            hintText: 'Optional',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _portfolioController,
                    minLines: 2,
                    maxLines: 4,
                    style: campaignInputTextStyle(colors),
                    decoration: campaignInputDecoration(
                      colors,
                      labelText: 'Portfolio URLs',
                      hintText: 'Optional, one URL per line',
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: _submit,
                    icon: const Icon(Icons.send_rounded),
                    label: const Text('Send pitch'),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                      textStyle: AppTextStyles.labelLarge.copyWith(
                        fontFamilyFallback: campaignFontFallback,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
