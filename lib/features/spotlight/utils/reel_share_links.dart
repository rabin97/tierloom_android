import '../../auth/data/auth_models.dart';
import '../../discover/utils/discover_share_links.dart';

Uri buildReelShareUri({required String reelId, AuthUser? referrer}) {
  final url = Uri.parse(
    '$tierloomShareOrigin/reels/${Uri.encodeComponent(reelId)}',
  );
  final referrerKey = _referrerKey(referrer);

  return url.replace(
    queryParameters: {
      'utm_source': 'share',
      'utm_medium': 'member_mobile_app',
      'utm_campaign': 'reel',
      if (referrerKey != null) 'rcm': referrerKey,
    },
  );
}

String? reelIdFromShareUri(Uri uri) {
  final host = uri.host.toLowerCase();
  final isTierloomHost = host == 'www.tierloom.com' || host == 'tierloom.com';
  final isTierloomScheme = uri.scheme.toLowerCase() == 'tierloom';
  if (!isTierloomHost && !isTierloomScheme) return null;

  if (isTierloomScheme) {
    final host = uri.host.toLowerCase();
    if (host != 'reels' && host != 'spotlight') return null;
    final value = uri.pathSegments.isEmpty ? '' : uri.pathSegments.first.trim();
    return value.isEmpty ? null : value;
  }

  final segments = uri.pathSegments;
  if (segments.length < 2) return null;

  final prefix = segments.first.toLowerCase();
  if (prefix != 'reels' && prefix != 'spotlight') return null;

  final value = segments[1].trim();
  return value.isEmpty ? null : value;
}

String? _referrerKey(AuthUser? user) {
  final username = user?.username.trim();
  if (username != null && username.isNotEmpty) {
    return username.replaceFirst(RegExp(r'^@'), '');
  }

  final id = user?.id.trim();
  return id == null || id.isEmpty ? null : id;
}
