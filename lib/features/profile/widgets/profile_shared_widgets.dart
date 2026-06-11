import 'package:flutter/material.dart';

import '../data/profile_models.dart';
import '../utils/profile_colors.dart';

// ── Surface container ─────────────────────────────────────────────────────────

class ProfileSurfaceCard extends StatelessWidget {
  const ProfileSurfaceCard({super.key, required this.child, this.padding});

  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final colors = ProfileColors.of(context);

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: colors.border),
      ),
      padding: padding ?? const EdgeInsets.all(24),
      child: child,
    );
  }
}

// ── Section title ─────────────────────────────────────────────────────────────

class ProfileSectionTitle extends StatelessWidget {
  const ProfileSectionTitle({
    super.key,
    required this.title,
    required this.subtitle,
  });

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final colors = ProfileColors.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            color: colors.text,
            fontSize: 25,
            height: 1.1,
            fontWeight: FontWeight.w800,
            fontFamily: 'serif',
          ),
        ),
        const SizedBox(height: 8),
        Text(
          subtitle,
          style: TextStyle(color: colors.faint, fontSize: 14, height: 1.45),
        ),
      ],
    );
  }
}

// ── Icon heading ──────────────────────────────────────────────────────────────

class ProfileIconHeading extends StatelessWidget {
  const ProfileIconHeading({
    super.key,
    required this.icon,
    required this.title,
  });

  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    final colors = ProfileColors.of(context);

    return Row(
      children: [
        Icon(icon, color: colors.blue, size: 31),
        const SizedBox(width: 14),
        Text(
          title,
          style: TextStyle(
            color: colors.text,
            fontSize: 27,
            height: 1.08,
            fontWeight: FontWeight.w900,
            fontFamily: 'serif',
          ),
        ),
      ],
    );
  }
}

// ── Chips ─────────────────────────────────────────────────────────────────────

class ProfileFilledChip extends StatelessWidget {
  const ProfileFilledChip({super.key, required this.label, this.markerColor});

  final String label;
  final Color? markerColor;

  @override
  Widget build(BuildContext context) {
    final colors = ProfileColors.of(context);

    return Container(
      decoration: BoxDecoration(
        color: colors.chip.withValues(alpha: colors.isDark ? 1 : 0.66),
        borderRadius: BorderRadius.circular(999),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (markerColor != null) ...[
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: markerColor,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
            const SizedBox(width: 8),
          ],
          Text(
            label,
            style: TextStyle(
              color: colors.isDark ? colors.muted : const Color(0xFF334155),
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class ProfileOutlinedChip extends StatelessWidget {
  const ProfileOutlinedChip({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = ProfileColors.of(context);

    return Container(
      decoration: BoxDecoration(
        color: colors.card.withValues(alpha: colors.isDark ? 0 : 0.2),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: colors.chipBorder),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
      child: Text(
        label,
        style: TextStyle(
          color: colors.isDark ? colors.muted : const Color(0xFF334155),
          fontSize: 15,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

// ── Skeleton ──────────────────────────────────────────────────────────────────

class ProfileChipSkeleton extends StatelessWidget {
  const ProfileChipSkeleton({super.key, this.lines = 1});

  final int lines;

  @override
  Widget build(BuildContext context) {
    final colors = ProfileColors.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: List.generate(
        lines,
        (line) => Padding(
          padding: EdgeInsets.only(bottom: line == lines - 1 ? 0 : 16),
          child: Wrap(
            spacing: 10,
            children: List.generate(
              line == 0 ? 3 : 4,
              (index) => Container(
                width: index.isEven ? 92 : 118,
                height: 34,
                decoration: BoxDecoration(
                  color: colors.cardDeep,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: colors.chipBorder),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ── Small state ───────────────────────────────────────────────────────────────

class ProfileSmallState extends StatelessWidget {
  const ProfileSmallState({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final colors = ProfileColors.of(context);

    return Text(
      message,
      style: TextStyle(color: colors.faint, fontSize: 14, height: 1.45),
    );
  }
}

// ── Activity state message ────────────────────────────────────────────────────

class ProfileActivityStateMessage extends StatelessWidget {
  const ProfileActivityStateMessage({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final colors = ProfileColors.of(context);

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: colors.emptyBg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: colors.dashed),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      child: Column(
        children: [
          Icon(icon, color: colors.faint, size: 30),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: colors.text,
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            body,
            textAlign: TextAlign.center,
            style: TextStyle(color: colors.muted, fontSize: 13.5),
          ),
        ],
      ),
    );
  }
}

// ── Dashed empty box ──────────────────────────────────────────────────────────

class ProfileDashedEmptyBox extends StatelessWidget {
  const ProfileDashedEmptyBox({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
    this.action,
  });

  final IconData icon;
  final String title;
  final String body;
  final String? action;

  @override
  Widget build(BuildContext context) {
    final colors = ProfileColors.of(context);

    return CustomPaint(
      painter: ProfileDashedBorderPainter(color: colors.dashed),
      child: Container(
        width: double.infinity,
        constraints: const BoxConstraints(minHeight: 162),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 32),
        decoration: BoxDecoration(
          color: colors.emptyBg,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: colors.muted, size: 32),
            const SizedBox(height: 14),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: colors.text,
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              body,
              textAlign: TextAlign.center,
              style: TextStyle(color: colors.faint, fontSize: 14, height: 1.45),
            ),
            if (action != null) ...[
              const SizedBox(height: 22),
              Text(
                action!,
                style: TextStyle(
                  color: colors.text,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ── Dashed border painter ─────────────────────────────────────────────────────

class ProfileDashedBorderPainter extends CustomPainter {
  const ProfileDashedBorderPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const radius = Radius.circular(24);
    final rect = RRect.fromRectAndRadius(Offset.zero & size, radius);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final path = Path()..addRRect(rect);
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final dash = metric.extractPath(distance, distance + 4);
        canvas.drawPath(dash, paint);
        distance += 8;
      }
    }
  }

  @override
  bool shouldRepaint(covariant ProfileDashedBorderPainter oldDelegate) =>
      color != oldDelegate.color;
}

// ── Buttons ───────────────────────────────────────────────────────────────────

class ProfilePillButton extends StatelessWidget {
  const ProfilePillButton({
    super.key,
    required this.icon,
    required this.label,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = ProfileColors.of(context);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Ink(
          decoration: BoxDecoration(
            color: colors.overlayButton,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: colors.overlayBorder),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: colors.text, size: 16),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  color: colors.text,
                  fontSize: 14,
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

class ProfileCircleIconButton extends StatelessWidget {
  const ProfileCircleIconButton({
    super.key,
    required this.icon,
    this.tooltip,
    this.onTap,
  });

  final IconData icon;
  final String? tooltip;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = ProfileColors.of(context);
    final isEnabled = onTap != null;
    final button = Material(
      color: Colors.transparent,
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Ink(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: colors.overlayButton.withValues(alpha: isEnabled ? 1 : 0.42),
            border: Border.all(color: colors.overlayBorder),
          ),
          child: Icon(
            icon,
            color: isEnabled ? colors.text : colors.muted,
            size: 18,
          ),
        ),
      ),
    );

    return tooltip == null ? button : Tooltip(message: tooltip!, child: button);
  }
}

class ProfileDarkButton extends StatelessWidget {
  const ProfileDarkButton({super.key, required this.icon, this.label});

  final IconData icon;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final colors = ProfileColors.of(context);

    return Container(
      decoration: BoxDecoration(
        color: colors.chip,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: colors.chipBorder),
      ),
      padding: EdgeInsets.symmetric(
        horizontal: label == null ? 10 : 14,
        vertical: 8,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: colors.muted, size: 16),
          if (label != null) ...[
            const SizedBox(width: 7),
            Text(
              label!,
              style: TextStyle(
                color: colors.muted,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class ProfileLightButton extends StatelessWidget {
  const ProfileLightButton({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = ProfileColors.of(context);

    return Container(
      decoration: BoxDecoration(
        color: colors.lightButtonBg,
        borderRadius: BorderRadius.circular(999),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Text(
        label,
        style: TextStyle(
          color: colors.lightButtonText,
          fontSize: 13,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

// ── Inline meta / availability ────────────────────────────────────────────────

class ProfileInlineMeta extends StatelessWidget {
  const ProfileInlineMeta({super.key, required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = ProfileColors.of(context);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: colors.muted, size: 16),
        const SizedBox(width: 5),
        Text(text, style: TextStyle(color: colors.muted, fontSize: 13.5)),
      ],
    );
  }
}

class ProfileOpenToWorkLabel extends StatelessWidget {
  const ProfileOpenToWorkLabel({super.key, required this.availability});

  final ProfileAvailability availability;

  @override
  Widget build(BuildContext context) {
    final colors = ProfileColors.of(context);
    final color = availability == ProfileAvailability.open
        ? colors.blue
        : const Color(0xFFF59E0B);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        CircleAvatar(radius: 4, backgroundColor: color),
        const SizedBox(width: 5),
        Text(availability.label, style: TextStyle(color: color, fontSize: 14)),
      ],
    );
  }
}

class ProfileDot extends StatelessWidget {
  const ProfileDot({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = ProfileColors.of(context);
    return Text('•', style: TextStyle(color: colors.muted));
  }
}

// ── Shared form field (used by service + proof editor sheets) ─────────────────

class ProfileServiceTextField extends StatelessWidget {
  const ProfileServiceTextField({
    super.key,
    required this.label,
    required this.initialValue,
    required this.onChanged,
    this.keyboardType,
    this.maxLines = 1,
  });

  final String label;
  final String initialValue;
  final ValueChanged<String> onChanged;
  final TextInputType? keyboardType;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    final colors = ProfileColors.of(context);

    return TextFormField(
      initialValue: initialValue,
      keyboardType: keyboardType,
      maxLines: maxLines,
      style: TextStyle(color: colors.text, fontSize: 14),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: colors.faint, fontSize: 12),
        filled: true,
        fillColor: colors.card,
        isDense: true,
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
          borderSide: BorderSide(color: colors.blue, width: 1.4),
        ),
      ),
      onChanged: onChanged,
    );
  }
}
