import 'package:flutter/material.dart';

import '../data/profile_models.dart';
import '../utils/profile_colors.dart';
import 'profile_shared_widgets.dart';

class ProfileQuickFitCard extends StatelessWidget {
  const ProfileQuickFitCard({super.key, required this.profileFuture});

  final Future<CreatorProfileDetails> profileFuture;

  @override
  Widget build(BuildContext context) {
    return ProfileSurfaceCard(
      child: FutureBuilder<CreatorProfileDetails>(
        future: profileFuture,
        builder: (context, snapshot) {
          final quickFit = snapshot.hasData
              ? ProfileQuickFitData.fromProfile(snapshot.data!)
              : const ProfileQuickFitData(
                  niches: [],
                  formats: [],
                  workStyle: '',
                );
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const ProfileIconHeading(
                icon: Icons.track_changes_rounded,
                title: 'Quick Fit',
              ),
              const SizedBox(height: 26),
              if (snapshot.connectionState == ConnectionState.waiting)
                const ProfileChipSkeleton(lines: 2)
              else if (snapshot.hasError)
                const ProfileSmallState(
                  message: 'Quick Fit could not load right now.',
                )
              else if (quickFit.isEmpty)
                const ProfileSmallState(
                  message:
                      'A quick-glance summary of your niches and content formats.',
                )
              else
                _QuickFitContent(data: quickFit),
            ],
          );
        },
      ),
    );
  }
}

// ── Quick fit content (private) ───────────────────────────────────────────────

class _QuickFitContent extends StatelessWidget {
  const _QuickFitContent({required this.data});

  final ProfileQuickFitData data;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (data.niches.isNotEmpty) ...[
          const _QuickFitLabel('NICHES'),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: data.niches
                .map((item) => ProfileFilledChip(label: item))
                .toList(),
          ),
        ],
        if (data.formats.isNotEmpty) ...[
          if (data.niches.isNotEmpty) const SizedBox(height: 26),
          const _QuickFitLabel('FORMATS'),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: data.formats
                .map((item) => ProfileOutlinedChip(label: item))
                .toList(),
          ),
        ],
        if (data.workStyle.trim().isNotEmpty) ...[
          if (data.niches.isNotEmpty || data.formats.isNotEmpty)
            const SizedBox(height: 26),
          const _QuickFitLabel('WORK STYLE'),
          const SizedBox(height: 8),
          Text(
            data.workStyle,
            style: TextStyle(
              color: ProfileColors.of(context).muted,
              fontSize: 14,
              height: 1.45,
            ),
          ),
        ],
      ],
    );
  }
}

class _QuickFitLabel extends StatelessWidget {
  const _QuickFitLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = ProfileColors.of(context);

    return Text(
      label,
      style: TextStyle(
        color: colors.faint,
        fontSize: 14,
        fontWeight: FontWeight.w900,
        letterSpacing: 1.2,
      ),
    );
  }
}
