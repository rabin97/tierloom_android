import 'package:flutter/material.dart';

import '../data/profile_models.dart';
import '../utils/profile_colors.dart';
import '../utils/profile_helpers.dart';
import 'profile_shared_widgets.dart';

// ── Services card ─────────────────────────────────────────────────────────────

class ProfileServicesCard extends StatefulWidget {
  const ProfileServicesCard({
    super.key,
    required this.servicesFuture,
    required this.onSave,
    this.isOwner = true,
  });

  final Future<List<CreatorServicePackage>> servicesFuture;
  final Future<void> Function(List<CreatorServicePackage> services) onSave;
  final bool isOwner;

  @override
  State<ProfileServicesCard> createState() => _ProfileServicesCardState();
}

class _ProfileServicesCardState extends State<ProfileServicesCard> {
  bool _isSaving = false;

  @override
  Widget build(BuildContext context) {
    return ProfileSurfaceCard(
      child: FutureBuilder<List<CreatorServicePackage>>(
        future: widget.servicesFuture,
        builder: (context, snapshot) {
          final services = snapshot.data ?? const <CreatorServicePackage>[];
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Expanded(
                    child: ProfileSectionTitle(
                      title: 'Services & rates',
                      subtitle:
                          'Starting prices for the most-requested packages. Custom scopes welcome.',
                    ),
                  ),
                  if (widget.isOwner)
                    GestureDetector(
                      onTap: _isSaving ? null : () => _openAddEditor(services),
                      child: ProfileDarkButton(
                        icon: _isSaving
                            ? Icons.hourglass_empty_rounded
                            : Icons.add_rounded,
                        label: _isSaving ? 'Saving' : 'Add',
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 24),
              if (snapshot.connectionState == ConnectionState.waiting)
                const _ServicesLoading()
              else if (snapshot.hasError)
                const ProfileActivityStateMessage(
                  icon: Icons.wifi_off_rounded,
                  title: 'Service packages could not load right now.',
                  body: 'Try again in a moment.',
                )
              else if (services.isEmpty)
                _ServiceEmptyState(isOwner: widget.isOwner)
              else
                _ServicesGrid(
                  services: services,
                  isOwner: widget.isOwner,
                  onEdit: (service) => _openEditEditor(services, service),
                ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _openAddEditor(List<CreatorServicePackage> services) async {
    if (!widget.isOwner) return;
    final service = await showModalBottomSheet<CreatorServicePackage>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (context) => ProfileServiceEditorSheet(
        title: 'Add service package',
        service: CreatorServicePackage.blank(),
      ),
    );
    if (service == null || !mounted) return;

    setState(() => _isSaving = true);
    try {
      await widget.onSave([...services, service]);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _openEditEditor(
    List<CreatorServicePackage> services,
    CreatorServicePackage target,
  ) async {
    if (!widget.isOwner) return;
    final service = await showModalBottomSheet<CreatorServicePackage>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (context) => ProfileServiceEditorSheet(
        title: 'Edit service package',
        service: target,
      ),
    );
    if (service == null || !mounted) return;

    setState(() => _isSaving = true);
    try {
      await widget.onSave(
        services
            .map((item) => item.id == target.id ? service : item)
            .toList(growable: false),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }
}

// ── Loading skeleton ──────────────────────────────────────────────────────────

class _ServicesLoading extends StatelessWidget {
  const _ServicesLoading();

  @override
  Widget build(BuildContext context) {
    final colors = ProfileColors.of(context);
    return Column(
      children: List.generate(
        2,
        (index) => Container(
          height: 88,
          margin: EdgeInsets.only(bottom: index == 0 ? 12 : 0),
          decoration: BoxDecoration(
            color: colors.cardDeep,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: colors.chipBorder),
          ),
        ),
      ),
    );
  }
}

// ── Empty state ───────────────────────────────────────────────────────────────

class _ServiceEmptyState extends StatelessWidget {
  const _ServiceEmptyState({required this.isOwner});

  final bool isOwner;

  @override
  Widget build(BuildContext context) {
    final colors = ProfileColors.of(context);

    return CustomPaint(
      painter: ProfileDashedBorderPainter(color: colors.dashed),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 42),
        child: Column(
          children: [
            Icon(Icons.business_center_outlined, color: colors.faint, size: 32),
            const SizedBox(height: 14),
            Text(
              'No service packages yet',
              style: TextStyle(color: colors.faint, fontSize: 14),
            ),
            const SizedBox(height: 8),
            Text(
              isOwner
                  ? 'Add the services you offer and starting rates.'
                  : 'Public service packages will appear here.',
              textAlign: TextAlign.center,
              style: TextStyle(color: colors.faint, fontSize: 14),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Services grid ─────────────────────────────────────────────────────────────

class _ServicesGrid extends StatelessWidget {
  const _ServicesGrid({
    required this.services,
    required this.isOwner,
    required this.onEdit,
  });

  final List<CreatorServicePackage> services;
  final bool isOwner;
  final ValueChanged<CreatorServicePackage> onEdit;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final cardWidth = constraints.maxWidth < 620
            ? constraints.maxWidth
            : (constraints.maxWidth - 14) / 2;
        return Wrap(
          spacing: 14,
          runSpacing: 14,
          children: services
              .map(
                (service) => SizedBox(
                  width: cardWidth,
                  child: _ServicePackageCard(
                    service: service,
                    isOwner: isOwner,
                    onEdit: () => onEdit(service),
                  ),
                ),
              )
              .toList(),
        );
      },
    );
  }
}

// ── Service package card ──────────────────────────────────────────────────────

class _ServicePackageCard extends StatelessWidget {
  const _ServicePackageCard({
    required this.service,
    required this.isOwner,
    required this.onEdit,
  });

  final CreatorServicePackage service;
  final bool isOwner;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final colors = ProfileColors.of(context);

    return Container(
      decoration: BoxDecoration(
        color: colors.cardDeep,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: colors.chipBorder),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.business_center_outlined,
                color: colors.muted,
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  service.name,
                  style: TextStyle(
                    color: colors.text,
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    fontFamily: 'serif',
                  ),
                ),
              ),
              if (isOwner)
                IconButton(
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined),
                  color: colors.muted,
                  tooltip: 'Edit service',
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            profileDurationLabel(service.duration),
            style: TextStyle(color: colors.muted, fontSize: 13.5),
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Flexible(
                child: Text(
                  profilePriceLabel(service.price),
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: colors.text,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    fontFamily: 'serif',
                  ),
                ),
              ),
              const SizedBox(width: 5),
              Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: Text(
                  'starting',
                  style: TextStyle(color: colors.faint, fontSize: 13),
                ),
              ),
            ],
          ),
          if (service.features.isNotEmpty) ...[
            const SizedBox(height: 12),
            for (final feature in service.features.take(4)) ...[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.check_rounded,
                    color: Color(0xFF10B981),
                    size: 16,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      feature,
                      style: TextStyle(color: colors.muted, fontSize: 13.5),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
            ],
          ],
        ],
      ),
    );
  }
}

// ── Service editor sheet ──────────────────────────────────────────────────────

class ProfileServiceEditorSheet extends StatefulWidget {
  const ProfileServiceEditorSheet({
    super.key,
    required this.title,
    required this.service,
  });

  final String title;
  final CreatorServicePackage service;

  @override
  State<ProfileServiceEditorSheet> createState() =>
      _ProfileServiceEditorSheetState();
}

class _ProfileServiceEditorSheetState extends State<ProfileServiceEditorSheet> {
  late CreatorServicePackage _draft;

  @override
  void initState() {
    super.initState();
    _draft = widget.service.copyWith();
  }

  @override
  Widget build(BuildContext context) {
    final colors = ProfileColors.of(context);
    final viewInsets = MediaQuery.viewInsetsOf(context);

    return Padding(
      padding: EdgeInsets.only(bottom: viewInsets.bottom),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.9,
        ),
        decoration: BoxDecoration(
          color: colors.card,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
          border: Border.all(color: colors.border),
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 16, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.title,
                      style: TextStyle(
                        color: colors.text,
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        fontFamily: 'serif',
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: Icon(Icons.close_rounded, color: colors.muted),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                children: [
                  ProfileServiceTextField(
                    label: 'Name',
                    initialValue: _draft.name,
                    onChanged: (value) =>
                        setState(() => _draft = _draft.copyWith(name: value)),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: ProfileServiceTextField(
                          label: 'Duration',
                          initialValue: _draft.duration,
                          keyboardType: TextInputType.number,
                          onChanged: (value) => setState(
                            () => _draft = _draft.copyWith(duration: value),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ProfileServiceTextField(
                          label: 'Price',
                          initialValue: _draft.price,
                          keyboardType: TextInputType.number,
                          onChanged: (value) => setState(
                            () => _draft = _draft.copyWith(price: value),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'FEATURES',
                    style: TextStyle(
                      color: colors.faint,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 8),
                  for (var i = 0; i < _draft.features.length; i++) ...[
                    Row(
                      children: [
                        Expanded(
                          child: ProfileServiceTextField(
                            label: 'Feature ${i + 1}',
                            initialValue: _draft.features[i],
                            onChanged: (value) {
                              final features = [..._draft.features];
                              features[i] = value;
                              setState(
                                () => _draft = _draft.copyWith(
                                  features: features,
                                ),
                              );
                            },
                          ),
                        ),
                        IconButton(
                          onPressed: () {
                            final features = [..._draft.features]..removeAt(i);
                            setState(
                              () =>
                                  _draft = _draft.copyWith(features: features),
                            );
                          },
                          icon: const Icon(Icons.close_rounded),
                          color: colors.muted,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                  ],
                  TextButton.icon(
                    onPressed: () => setState(
                      () => _draft = _draft.copyWith(
                        features: [..._draft.features, ''],
                      ),
                    ),
                    icon: const Icon(Icons.add, size: 17),
                    label: const Text('Feature'),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              child: Row(
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                  const Spacer(),
                  FilledButton.icon(
                    onPressed: () {
                      final normalized = profileNormalizedService(_draft);
                      if (normalized != null) {
                        Navigator.pop(context, normalized);
                      }
                    },
                    icon: const Icon(Icons.save_outlined, size: 17),
                    label: const Text('Save'),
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
