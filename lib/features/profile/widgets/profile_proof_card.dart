import 'package:flutter/material.dart';

import '../data/profile_models.dart';
import '../utils/profile_colors.dart';
import '../utils/profile_helpers.dart';
import 'profile_shared_widgets.dart';

// ── Proof card ────────────────────────────────────────────────────────────────

class ProfileProofCard extends StatefulWidget {
  const ProfileProofCard({
    super.key,
    required this.proofFuture,
    required this.onSave,
    this.isOwner = true,
  });

  final Future<List<CreatorWorkHighlight>> proofFuture;
  final Future<void> Function(List<CreatorWorkHighlight> items) onSave;
  final bool isOwner;

  @override
  State<ProfileProofCard> createState() => _ProfileProofCardState();
}

class _ProfileProofCardState extends State<ProfileProofCard> {
  bool _isSaving = false;

  @override
  Widget build(BuildContext context) {
    return ProfileSurfaceCard(
      child: FutureBuilder<List<CreatorWorkHighlight>>(
        future: widget.proofFuture,
        builder: (context, snapshot) {
          final items = snapshot.data ?? const <CreatorWorkHighlight>[];
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Expanded(
                    child: ProfileSectionTitle(
                      title: 'Proven Work Highlights',
                      subtitle:
                          'Curated proof cases from past campaigns — the brand, the outcome, and why the work mattered.\nAdd your strongest collaborations here to show buyers what you actually deliver.',
                    ),
                  ),
                  if (widget.isOwner)
                    GestureDetector(
                      onTap: _isSaving ? null : () => _openAddEditor(items),
                      child: ProfileDarkButton(
                        icon: _isSaving
                            ? Icons.hourglass_empty_rounded
                            : Icons.add_rounded,
                        label: _isSaving ? 'Saving' : 'Add proof',
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 26),
              if (snapshot.connectionState == ConnectionState.waiting)
                const _ProofLoading()
              else if (snapshot.hasError)
                const ProfileActivityStateMessage(
                  icon: Icons.wifi_off_rounded,
                  title: 'Proof cases could not load right now.',
                  body: 'Try again in a moment.',
                )
              else if (items.isEmpty)
                widget.isOwner
                    ? GestureDetector(
                        onTap: _isSaving ? null : () => _openAddEditor(items),
                        child: const ProfileDashedEmptyBox(
                          icon: Icons.check_circle_outline,
                          title: 'No proof cases yet',
                          body:
                              'Add your best campaign outcomes to show brands what you can deliver.',
                          action: '+ Add your first proof case',
                        ),
                      )
                    : const ProfileDashedEmptyBox(
                        icon: Icons.check_circle_outline,
                        title: 'No proof cases yet',
                        body:
                            'Campaign outcomes and public work highlights will appear here.',
                        action: 'No public proof yet',
                      )
              else
                _ProofGrid(
                  items: items,
                  isOwner: widget.isOwner,
                  onEdit: (item) => _openEditEditor(items, item),
                  onDelete: (item) => _deleteProof(items, item),
                ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _openAddEditor(List<CreatorWorkHighlight> items) async {
    if (!widget.isOwner) return;
    final proof = await showModalBottomSheet<CreatorWorkHighlight>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _ProofEditorSheet(
        title: 'Add proof case',
        proof: CreatorWorkHighlight.blank(),
      ),
    );
    if (proof == null || !mounted) return;

    setState(() => _isSaving = true);
    try {
      await widget.onSave([proof, ...items]);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _openEditEditor(
    List<CreatorWorkHighlight> items,
    CreatorWorkHighlight target,
  ) async {
    if (!widget.isOwner) return;
    final proof = await showModalBottomSheet<CreatorWorkHighlight>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (context) =>
          _ProofEditorSheet(title: 'Edit proof case', proof: target),
    );
    if (proof == null || !mounted) return;

    setState(() => _isSaving = true);
    try {
      await widget.onSave(
        items
            .map((item) => item.id == target.id ? proof : item)
            .toList(growable: false),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _deleteProof(
    List<CreatorWorkHighlight> items,
    CreatorWorkHighlight target,
  ) async {
    if (!widget.isOwner) return;
    setState(() => _isSaving = true);
    try {
      await widget.onSave(
        items.where((item) => item.id != target.id).toList(growable: false),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }
}

// ── Loading (reuses same skeleton shape as services) ──────────────────────────

class _ProofLoading extends StatelessWidget {
  const _ProofLoading();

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

// ── Proof grid ────────────────────────────────────────────────────────────────

class _ProofGrid extends StatelessWidget {
  const _ProofGrid({
    required this.items,
    required this.isOwner,
    required this.onEdit,
    required this.onDelete,
  });

  final List<CreatorWorkHighlight> items;
  final bool isOwner;
  final ValueChanged<CreatorWorkHighlight> onEdit;
  final ValueChanged<CreatorWorkHighlight> onDelete;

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
          children: items
              .map(
                (item) => SizedBox(
                  width: cardWidth,
                  child: _ProofCaseCard(
                    item: item,
                    isOwner: isOwner,
                    onEdit: () => onEdit(item),
                    onDelete: () => onDelete(item),
                  ),
                ),
              )
              .toList(),
        );
      },
    );
  }
}

// ── Proof case card ───────────────────────────────────────────────────────────

class _ProofCaseCard extends StatelessWidget {
  const _ProofCaseCard({
    required this.item,
    required this.isOwner,
    required this.onEdit,
    required this.onDelete,
  });

  final CreatorWorkHighlight item;
  final bool isOwner;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = ProfileColors.of(context);
    final summary = profilePlainProofText(item.summary);

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: colors.cardDeep,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: colors.chipBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 170,
            width: double.infinity,
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (item.coverUrl.isEmpty)
                  const _ProofCoverFallback()
                else
                  Image.network(
                    item.coverUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const _ProofCoverFallback(),
                  ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.06),
                        Colors.black.withValues(alpha: 0.45),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  left: 12,
                  top: 12,
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.92),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    child: Text(
                      item.client.isEmpty ? 'Client' : item.client,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFF0F172A),
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
                if (item.platform.isNotEmpty)
                  Positioned(
                    right: 12,
                    bottom: 12,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.54),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.2),
                        ),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 5,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.trending_up_rounded,
                            color: Color(0xFF06B6D4),
                            size: 14,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            item.platform,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                if (isOwner)
                  Positioned(
                    right: 10,
                    top: 10,
                    child: Row(
                      children: [
                        _ProofIconButton(
                          icon: Icons.edit_outlined,
                          tooltip: 'Edit proof',
                          onTap: onEdit,
                        ),
                        const SizedBox(width: 8),
                        _ProofIconButton(
                          icon: Icons.delete_outline_rounded,
                          tooltip: 'Delete proof',
                          onTap: onDelete,
                          isDanger: true,
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  style: TextStyle(
                    color: colors.text,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    fontFamily: 'serif',
                  ),
                ),
                if (summary.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    summary,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: colors.muted,
                      fontSize: 13.5,
                      height: 1.45,
                    ),
                  ),
                ],
                if (item.result.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFF10B981).withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: const Color(0xFF10B981).withValues(alpha: 0.22),
                      ),
                    ),
                    padding: const EdgeInsets.all(10),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.check_circle_outline,
                          color: Color(0xFF10B981),
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            item.result,
                            style: TextStyle(
                              color: colors.text,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                if (item.tags.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 7,
                    runSpacing: 7,
                    children: item.tags
                        .take(8)
                        .map(
                          (tag) => Container(
                            decoration: BoxDecoration(
                              color: colors.chip,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: colors.chipBorder),
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            child: Text(
                              tag,
                              style: TextStyle(
                                color: colors.muted,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Proof cover fallback ──────────────────────────────────────────────────────

class _ProofCoverFallback extends StatelessWidget {
  const _ProofCoverFallback();

  @override
  Widget build(BuildContext context) {
    return const DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF334155), Color(0xFF020617)],
        ),
      ),
      child: Center(
        child: Icon(Icons.image_outlined, color: Colors.white70, size: 34),
      ),
    );
  }
}

// ── Proof icon button ─────────────────────────────────────────────────────────

class _ProofIconButton extends StatelessWidget {
  const _ProofIconButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.isDanger = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final bool isDanger;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.92),
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.12),
                blurRadius: 12,
              ),
            ],
          ),
          child: Icon(
            icon,
            color: isDanger ? const Color(0xFFE11D48) : const Color(0xFF334155),
            size: 17,
          ),
        ),
      ),
    );
  }
}

// ── Proof editor sheet ────────────────────────────────────────────────────────

class _ProofEditorSheet extends StatefulWidget {
  const _ProofEditorSheet({required this.title, required this.proof});

  final String title;
  final CreatorWorkHighlight proof;

  @override
  State<_ProofEditorSheet> createState() => _ProofEditorSheetState();
}

class _ProofEditorSheetState extends State<_ProofEditorSheet> {
  late CreatorWorkHighlight _draft;
  String? _error;

  @override
  void initState() {
    super.initState();
    _draft = widget.proof.copyWith();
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
                    label: 'Title',
                    initialValue: _draft.title,
                    onChanged: (value) =>
                        setState(() => _draft = _draft.copyWith(title: value)),
                  ),
                  const SizedBox(height: 10),
                  ProfileServiceTextField(
                    label: 'Client',
                    initialValue: _draft.client,
                    onChanged: (value) =>
                        setState(() => _draft = _draft.copyWith(client: value)),
                  ),
                  const SizedBox(height: 10),
                  ProfileServiceTextField(
                    label: 'Platform',
                    initialValue: _draft.platform,
                    onChanged: (value) => setState(
                      () => _draft = _draft.copyWith(platform: value),
                    ),
                  ),
                  const SizedBox(height: 10),
                  ProfileServiceTextField(
                    label: 'Summary',
                    initialValue: profilePlainProofText(_draft.summary),
                    maxLines: 4,
                    onChanged: (value) => setState(
                      () => _draft = _draft.copyWith(summary: value),
                    ),
                  ),
                  const SizedBox(height: 10),
                  ProfileServiceTextField(
                    label: 'Verified result',
                    initialValue: _draft.result,
                    onChanged: (value) =>
                        setState(() => _draft = _draft.copyWith(result: value)),
                  ),
                  const SizedBox(height: 10),
                  ProfileServiceTextField(
                    label: 'Cover image URL',
                    initialValue: _draft.coverUrl,
                    keyboardType: TextInputType.url,
                    onChanged: (value) => setState(
                      () => _draft = _draft.copyWith(coverUrl: value),
                    ),
                  ),
                  const SizedBox(height: 10),
                  ProfileServiceTextField(
                    label: 'Tags',
                    initialValue: _draft.tags.join(', '),
                    onChanged: (value) => setState(
                      () => _draft = _draft.copyWith(
                        tags: profileSplitTags(value),
                      ),
                    ),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      _error!,
                      style: const TextStyle(
                        color: Color(0xFFE11D48),
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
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
                    onPressed: _save,
                    icon: const Icon(Icons.save_outlined, size: 17),
                    label: const Text('Save proof'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _save() {
    final normalized = profileNormalizedProof(_draft);
    if (normalized == null) {
      setState(() {
        _error =
            'Add a title, client, summary, and verified result before saving.';
      });
      return;
    }
    Navigator.pop(context, normalized);
  }
}
