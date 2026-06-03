import 'package:flutter/material.dart';

import '../utils/profile_colors.dart';
import 'profile_shared_widgets.dart';

class ProfileToolkitCard extends StatelessWidget {
  const ProfileToolkitCard({super.key, required this.toolkitFuture});

  final Future<List<String>> toolkitFuture;

  @override
  Widget build(BuildContext context) {
    return ProfileSurfaceCard(
      child: FutureBuilder<List<String>>(
        future: toolkitFuture,
        builder: (context, snapshot) {
          final skills = snapshot.data ?? const <String>[];
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const ProfileIconHeading(
                icon: Icons.construction_rounded,
                title: 'Toolkit',
              ),
              const SizedBox(height: 24),
              if (snapshot.connectionState == ConnectionState.waiting)
                const ProfileChipSkeleton()
              else if (snapshot.hasError)
                const ProfileSmallState(
                  message: 'Toolkit could not load right now.',
                )
              else if (skills.isEmpty)
                const ProfileSmallState(
                  message:
                      'Add the capabilities brands should remember first.',
                )
              else
                _ToolkitChipWrap(skills: skills),
            ],
          );
        },
      ),
    );
  }
}

// ── Chip wrap (private) ───────────────────────────────────────────────────────

class _ToolkitChipWrap extends StatelessWidget {
  const _ToolkitChipWrap({required this.skills});

  final List<String> skills;

  static const _chipColors = [
    Color(0xFF0EA5E9),
    Color(0xFF10B981),
    Color(0xFFF59E0B),
    Color(0xFFEC4899),
    Color(0xFF7C3AED),
    Color(0xFFF43F5E),
    Color(0xFF06B6D4),
    Color(0xFF84CC16),
  ];

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        for (var i = 0; i < skills.length; i++)
          ProfileFilledChip(
            label: skills[i],
            markerColor: _chipColors[i % _chipColors.length],
          ),
      ],
    );
  }
}
