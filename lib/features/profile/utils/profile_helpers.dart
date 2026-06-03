import '../data/profile_models.dart';
import '../../discover/data/discover_models.dart';

// ── Service helpers ──────────────────────────────────────────────────────────

CreatorServicePackage? profileNormalizedService(CreatorServicePackage service) {
  final normalized = service.copyWith(
    name: service.name.trim(),
    duration: service.duration.trim(),
    price: service.price.trim(),
    features: service.features
        .map((feature) => feature.trim())
        .where((feature) => feature.isNotEmpty)
        .toSet()
        .toList(),
  );

  if (normalized.name.isEmpty ||
      normalized.duration.isEmpty ||
      normalized.price.isEmpty) {
    return null;
  }

  return normalized;
}

String profileDurationLabel(String value) {
  final trimmed = value.trim();
  if (trimmed.isEmpty) return 'Duration on request';
  return RegExp(r'^\d+$').hasMatch(trimmed) ? '$trimmed Days' : trimmed;
}

String profilePriceLabel(String value) {
  final trimmed = value.trim();
  if (trimmed.isEmpty) return 'Rate on request';
  return RegExp(r'^\d+$').hasMatch(trimmed) ? '\$$trimmed' : trimmed;
}

// ── Proof helpers ─────────────────────────────────────────────────────────────

CreatorWorkHighlight? profileNormalizedProof(CreatorWorkHighlight item) {
  final normalized = item.copyWith(
    title: item.title.trim(),
    client: item.client.trim(),
    platform: item.platform.trim(),
    summary: profilePlainProofText(item.summary),
    result: item.result.trim(),
    coverUrl: item.coverUrl.trim(),
    tags: item.tags
        .map((tag) => tag.trim())
        .where((tag) => tag.length >= 2)
        .toSet()
        .take(12)
        .toList(),
  );

  if (normalized.title.length < 4 ||
      normalized.client.length < 2 ||
      normalized.summary.isEmpty ||
      normalized.result.length < 2) {
    return null;
  }

  return normalized;
}

List<String> profileSplitTags(String value) {
  return value
      .split(',')
      .map((tag) => tag.trim())
      .where((tag) => tag.isNotEmpty)
      .toSet()
      .take(12)
      .toList();
}

String profilePlainProofText(String value) {
  return value
      .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), ' ')
      .replaceAll(RegExp(r'</p>', caseSensitive: false), ' ')
      .replaceAll(RegExp(r'<[^>]+>'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

// ── Activity helpers ──────────────────────────────────────────────────────────

String profileActivityBody(DiscoverPost post) {
  final raw = post.body.trim().isNotEmpty
      ? post.body
      : post.mediaTitle.trim().isNotEmpty
      ? post.mediaTitle
      : 'Shared a new update.';
  return raw
      .replaceAll(RegExp(r'<[^>]+>'), ' ')
      .replaceAll('&nbsp;', ' ')
      .replaceAll('&amp;', '&')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

String profileCompactFormatLabel(String value) {
  final trimmed = value.trim();
  if (trimmed.length <= 8) return trimmed.toUpperCase();
  return '${trimmed.substring(0, 5).toUpperCase()}...';
}

String profileFormatActivityCount(int value) {
  if (value >= 1000000) return '${(value / 1000000).toStringAsFixed(1)}M';
  if (value >= 1000) return '${(value / 1000).toStringAsFixed(1)}K';
  return '$value';
}
