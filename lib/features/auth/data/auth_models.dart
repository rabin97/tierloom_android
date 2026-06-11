enum SystemRole {
  creator('CREATOR'),
  brand('BRAND'),
  agency('AGENCY'),
  admin('ADMIN'),
  moderator('MODERATOR');

  const SystemRole(this.value);

  final String value;

  static SystemRole fromJson(String value) => SystemRole.values.firstWhere(
    (role) => role.value == value,
    orElse: () => SystemRole.creator,
  );
}

enum SubscriptionTier {
  free('FREE'),
  premium('PREMIUM');

  const SubscriptionTier(this.value);

  final String value;

  static SubscriptionTier fromJson(String? value) =>
      SubscriptionTier.values.firstWhere(
        (tier) => tier.value == value,
        orElse: () => SubscriptionTier.free,
      );
}

class AuthSession {
  const AuthSession({
    required this.accessToken,
    required this.refreshToken,
    required this.user,
  });

  final String accessToken;
  final String refreshToken;
  final AuthUser user;

  factory AuthSession.fromJson(Map<String, dynamic> json) {
    final user = json['user'];
    if (user is! Map<String, dynamic>) {
      throw const FormatException('Missing auth user.');
    }

    return AuthSession(
      accessToken: _requiredString(json, 'accessToken'),
      refreshToken: _requiredString(json, 'refreshToken'),
      user: AuthUser.fromJson(user),
    );
  }

  Map<String, dynamic> toJson() => {
    'accessToken': accessToken,
    'refreshToken': refreshToken,
    'user': user.toJson(),
  };
}

class AuthUser {
  const AuthUser({
    required this.id,
    required this.email,
    required this.username,
    required this.firstName,
    required this.lastName,
    required this.systemRole,
    required this.subscriptionTier,
    this.avatarUrl,
    this.coverImageUrl,
    this.creatorProfile,
    this.brandProfile,
    this.agencyProfile,
  });

  final String id;
  final String email;
  final String username;
  final String firstName;
  final String lastName;
  final String? avatarUrl;
  final String? coverImageUrl;
  final SystemRole systemRole;
  final SubscriptionTier subscriptionTier;
  final CreatorProfileClaim? creatorProfile;
  final BrandProfileClaim? brandProfile;
  final AgencyProfileClaim? agencyProfile;

  String get displayName => '$firstName $lastName'.trim();

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    final creatorProfile = json['creatorProfile'];
    final brandProfile = json['brandProfile'];
    final agencyProfile = json['agencyProfile'];
    final brandProfileJson = _record(brandProfile);
    final agencyProfileJson = _record(agencyProfile);
    final creatorProfileJson = _record(creatorProfile);

    return AuthUser(
      id: _requiredString(json, 'id'),
      email: _requiredString(json, 'email'),
      username: _requiredString(json, 'username'),
      firstName: _requiredString(json, 'firstName'),
      lastName: json['lastName'] as String? ?? '',
      avatarUrl: _firstString([
        json['avatarUrl'],
        brandProfileJson?['logoUrl'],
        brandProfileJson?['avatarUrl'],
        brandProfileJson?['profileImageUrl'],
        agencyProfileJson?['logoUrl'],
        agencyProfileJson?['avatarUrl'],
        agencyProfileJson?['profileImageUrl'],
        creatorProfileJson?['avatarUrl'],
        creatorProfileJson?['profileImageUrl'],
      ]),
      coverImageUrl: _firstString([
        json['coverImageUrl'],
        brandProfileJson?['coverImageUrl'],
        agencyProfileJson?['coverImageUrl'],
        creatorProfileJson?['coverImageUrl'],
      ]),
      systemRole: SystemRole.fromJson(_requiredString(json, 'systemRole')),
      subscriptionTier: SubscriptionTier.fromJson(
        json['subscriptionTier'] as String?,
      ),
      creatorProfile: creatorProfileJson == null
          ? null
          : CreatorProfileClaim.fromJson(creatorProfileJson),
      brandProfile: brandProfileJson == null
          ? null
          : BrandProfileClaim.fromJson(brandProfileJson),
      agencyProfile: agencyProfileJson == null
          ? null
          : AgencyProfileClaim.fromJson(agencyProfileJson),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'email': email,
    'username': username,
    'firstName': firstName,
    'lastName': lastName,
    'avatarUrl': avatarUrl,
    'coverImageUrl': coverImageUrl,
    'systemRole': systemRole.value,
    'subscriptionTier': subscriptionTier.value,
    if (creatorProfile != null) 'creatorProfile': creatorProfile!.toJson(),
    if (brandProfile != null) 'brandProfile': brandProfile!.toJson(),
    if (agencyProfile != null) 'agencyProfile': agencyProfile!.toJson(),
  };
}

class CreatorProfileClaim {
  const CreatorProfileClaim({
    required this.id,
    this.profileSlug,
    this.careerTier,
    this.coverImageUrl,
  });

  final String id;
  final String? profileSlug;
  final String? careerTier;
  final String? coverImageUrl;

  factory CreatorProfileClaim.fromJson(Map<String, dynamic> json) =>
      CreatorProfileClaim(
        id: _requiredString(json, 'id'),
        profileSlug: json['profileSlug'] as String?,
        careerTier: json['careerTier'] as String?,
        coverImageUrl: json['coverImageUrl'] as String?,
      );

  Map<String, dynamic> toJson() => {
    'id': id,
    'profileSlug': profileSlug,
    'careerTier': careerTier,
    'coverImageUrl': coverImageUrl,
  };
}

class BrandProfileClaim {
  const BrandProfileClaim({
    required this.id,
    this.workspaceId,
    this.companyName,
    this.logoUrl,
    this.coverImageUrl,
  });

  final String id;
  final String? workspaceId;
  final String? companyName;
  final String? logoUrl;
  final String? coverImageUrl;

  factory BrandProfileClaim.fromJson(Map<String, dynamic> json) =>
      BrandProfileClaim(
        id: _requiredString(json, 'id'),
        workspaceId: json['workspaceId'] as String?,
        companyName: json['companyName'] as String?,
        logoUrl: _firstString([
          json['logoUrl'],
          json['avatarUrl'],
          json['profileImageUrl'],
        ]),
        coverImageUrl: json['coverImageUrl'] as String?,
      );

  Map<String, dynamic> toJson() => {
    'id': id,
    'workspaceId': workspaceId,
    'companyName': companyName,
    'logoUrl': logoUrl,
    'coverImageUrl': coverImageUrl,
  };
}

class AgencyProfileClaim {
  const AgencyProfileClaim({
    required this.id,
    this.workspaceId,
    this.agencyName,
    this.logoUrl,
    this.coverImageUrl,
  });

  final String id;
  final String? workspaceId;
  final String? agencyName;
  final String? logoUrl;
  final String? coverImageUrl;

  factory AgencyProfileClaim.fromJson(Map<String, dynamic> json) =>
      AgencyProfileClaim(
        id: _requiredString(json, 'id'),
        workspaceId: json['workspaceId'] as String?,
        agencyName: json['agencyName'] as String?,
        logoUrl: _firstString([
          json['logoUrl'],
          json['avatarUrl'],
          json['profileImageUrl'],
        ]),
        coverImageUrl: json['coverImageUrl'] as String?,
      );

  Map<String, dynamic> toJson() => {
    'id': id,
    'workspaceId': workspaceId,
    'agencyName': agencyName,
    'logoUrl': logoUrl,
    'coverImageUrl': coverImageUrl,
  };
}

Map<String, dynamic>? _record(Object? value) =>
    value is Map ? Map<String, dynamic>.from(value) : null;

String? _firstString(List<Object?> values) {
  for (final value in values) {
    if (value is String && value.trim().isNotEmpty) return value.trim();
  }
  return null;
}

String _requiredString(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is String && value.isNotEmpty) return value;
  throw FormatException('Missing required field "$key".');
}
