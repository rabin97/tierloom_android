class SettingsPlan {
  const SettingsPlan({
    required this.tier,
    required this.label,
    required this.audience,
    required this.priceInr,
  });

  final String tier;
  final String label;
  final String audience;
  final int priceInr;

  factory SettingsPlan.fromJson(Map<String, dynamic> json) => SettingsPlan(
    tier: _string(json['tier'], fallback: 'FREE'),
    label: _string(json['label'], fallback: 'Free'),
    audience: _string(json['audience'], fallback: 'all'),
    priceInr: _int(json['priceInr']),
  );
}

class SettingsSubscription {
  const SettingsSubscription({
    required this.tier,
    required this.tierLabel,
    required this.status,
    required this.cancelAtPeriodEnd,
    this.currentPeriodEnd,
  });

  final String tier;
  final String tierLabel;
  final String status;
  final DateTime? currentPeriodEnd;
  final bool cancelAtPeriodEnd;

  bool get isPremium => tier.toUpperCase() == 'PREMIUM';
  bool get isActive => status.toLowerCase() == 'active';

  factory SettingsSubscription.fromJson(Map<String, dynamic> json) =>
      SettingsSubscription(
        tier: _string(json['tier'], fallback: 'FREE'),
        tierLabel: _string(json['tierLabel'], fallback: 'Free'),
        status: _string(json['status'], fallback: 'active'),
        currentPeriodEnd: _date(json['currentPeriodEnd']),
        cancelAtPeriodEnd: json['cancelAtPeriodEnd'] == true,
      );
}

class SettingsBillingHistory {
  const SettingsBillingHistory({required this.invoices, required this.history});

  final List<SettingsInvoice> invoices;
  final List<SettingsHistoryItem> history;

  factory SettingsBillingHistory.empty() =>
      const SettingsBillingHistory(invoices: [], history: []);

  factory SettingsBillingHistory.fromJson(Map<String, dynamic> json) =>
      SettingsBillingHistory(
        invoices: _list(json['invoices'])
            .whereType<Map>()
            .map((item) => SettingsInvoice.fromJson(Map.from(item)))
            .toList(growable: false),
        history: _list(json['history'])
            .whereType<Map>()
            .map((item) => SettingsHistoryItem.fromJson(Map.from(item)))
            .toList(growable: false),
      );
}

class SettingsInvoice {
  const SettingsInvoice({
    required this.id,
    required this.amount,
    required this.currency,
    required this.status,
    required this.createdAt,
    this.invoiceNumber,
    this.planLabel,
    this.paidAt,
    this.paymentId,
    this.invoiceUrl,
    this.downloadUrl,
  });

  final String id;
  final String? invoiceNumber;
  final String? planLabel;
  final int amount;
  final String currency;
  final String status;
  final DateTime createdAt;
  final DateTime? paidAt;
  final String? paymentId;
  final String? invoiceUrl;
  final String? downloadUrl;

  String? get bestUrl {
    final download = downloadUrl?.trim();
    if (download != null && download.startsWith('http')) return download;
    final invoice = invoiceUrl?.trim();
    if (invoice != null && invoice.startsWith('http')) return invoice;
    return null;
  }

  factory SettingsInvoice.fromJson(Map<String, dynamic> json) =>
      SettingsInvoice(
        id: _string(json['id']),
        invoiceNumber: _nullableString(json['invoiceNumber']),
        planLabel: _nullableString(json['planLabel']),
        amount: _int(json['amount']),
        currency: _string(json['currency'], fallback: 'INR'),
        status: _string(json['status'], fallback: 'pending'),
        paidAt: _date(json['paidAt']),
        createdAt: _date(json['createdAt']) ?? DateTime.now(),
        paymentId: _nullableString(json['paymentId']),
        invoiceUrl: _nullableString(json['invoiceUrl']),
        downloadUrl: _nullableString(json['downloadUrl']),
      );
}

class SettingsHistoryItem {
  const SettingsHistoryItem({
    required this.id,
    required this.label,
    required this.status,
    required this.occurredAt,
    this.description,
  });

  final String id;
  final String label;
  final String? description;
  final String status;
  final DateTime occurredAt;

  factory SettingsHistoryItem.fromJson(Map<String, dynamic> json) =>
      SettingsHistoryItem(
        id: _string(json['id']),
        label: _string(json['label'], fallback: 'Subscription update'),
        description: _nullableString(json['description']),
        status: _string(json['status'], fallback: 'active'),
        occurredAt: _date(json['occurredAt']) ?? DateTime.now(),
      );
}

List<Object?> _list(Object? value) => value is List ? value : const [];

String _string(Object? value, {String fallback = ''}) {
  if (value is String && value.trim().isNotEmpty) return value.trim();
  if (value is num || value is bool) return value.toString();
  return fallback;
}

String? _nullableString(Object? value) {
  final string = _string(value);
  return string.isEmpty ? null : string;
}

int _int(Object? value) {
  if (value is int) return value;
  if (value is num && value.isFinite) return value.round();
  if (value is String) return int.tryParse(value) ?? 0;
  return 0;
}

DateTime? _date(Object? value) {
  if (value is DateTime) return value;
  if (value is String && value.trim().isNotEmpty) {
    return DateTime.tryParse(value);
  }
  return null;
}
