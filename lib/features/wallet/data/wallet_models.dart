enum WalletTransactionFilter {
  all,
  pendingPayment,
  escrow,
  inReview,
  settled,
  withdrawals,
}

enum WalletTransactionSort { recent, amount }

enum WalletTransactionType { hold, payment, withdrawal }

enum WithdrawalStatus {
  pending,
  processing,
  completed,
  rejected,
  failed,
  unknown,
}

class WalletRecord {
  const WalletRecord({
    required this.id,
    required this.userId,
    required this.balance,
    required this.heldAmount,
    required this.currency,
    required this.holds,
    required this.recentPayments,
    required this.recentWithdrawals,
  });

  final String id;
  final String userId;
  final num balance;
  final num heldAmount;
  final String currency;
  final List<WalletHoldRecord> holds;
  final List<WalletPaymentRecord> recentPayments;
  final List<WithdrawalRecord> recentWithdrawals;

  int get fundedHoldCount => transactions.where((item) {
    return item.filter == WalletTransactionFilter.escrow;
  }).length;

  int get pendingPaymentCount => transactions.where((item) {
    return item.filter == WalletTransactionFilter.pendingPayment;
  }).length;

  int get inReviewCount => transactions.where((item) {
    return item.filter == WalletTransactionFilter.inReview;
  }).length;

  int get settledCount => transactions.where((item) {
    return item.filter == WalletTransactionFilter.settled;
  }).length;

  num get lifetimeEarnings => recentPayments
      .where(
        (payment) => payment.toUserId == userId && payment.settledAt != null,
      )
      .fold<num>(0, (total, payment) => total + payment.netPayout);

  List<WalletTransactionRecord> get transactions {
    final feed = <WalletTransactionRecord>[];

    for (final hold in holds) {
      var filter = WalletTransactionFilter.escrow;
      if (hold.status != 'ACTIVE') {
        filter = WalletTransactionFilter.settled;
      } else if (hold.offerStatus == 'UNDER_REVIEW' ||
          hold.offerStatus == 'REVISION_REQUESTED' ||
          hold.offerStatus == 'DISPUTED') {
        filter = WalletTransactionFilter.inReview;
      } else if (hold.offerStatus == 'PAYMENT_PENDING') {
        filter = WalletTransactionFilter.pendingPayment;
      }

      feed.add(
        WalletTransactionRecord(
          id: hold.id,
          title: hold.offerDescription.isNotEmpty
              ? hold.offerDescription
              : 'Offer ${_shortId(hold.offerId)}',
          amount: hold.amount,
          currency: hold.currency,
          date: hold.heldAt,
          filter: filter,
          type: WalletTransactionType.hold,
          offerId: hold.offerId,
        ),
      );
    }

    for (final payment in recentPayments) {
      final isInbound = payment.toUserId == userId;
      final isRefund = payment.type == 'REFUND';
      feed.add(
        WalletTransactionRecord(
          id: payment.id,
          title: isRefund
              ? 'Refund for Offer ${_shortId(payment.offerId)}'
              : 'Payment for Offer ${_shortId(payment.offerId)}',
          amount: isInbound ? payment.netPayout : payment.brandTotalCost,
          currency: payment.currency,
          date: payment.createdAt,
          filter: WalletTransactionFilter.settled,
          type: WalletTransactionType.payment,
          offerId: payment.offerId,
          isInbound: isInbound,
          isRefund: isRefund,
        ),
      );
    }

    for (final withdrawal in recentWithdrawals) {
      feed.add(
        WalletTransactionRecord(
          id: withdrawal.id,
          title: 'Withdrawal to ${withdrawal.maskedAccountNumber}',
          amount: withdrawal.amount,
          currency: withdrawal.currency,
          date: withdrawal.createdAt,
          filter: WalletTransactionFilter.withdrawals,
          type: WalletTransactionType.withdrawal,
          withdrawalStatus: withdrawal.status,
        ),
      );
    }

    return feed;
  }

  factory WalletRecord.fromJson(Map<String, dynamic> json) {
    final payload = _record(json['data']) ?? json;
    return WalletRecord(
      id: _string(payload['id']) ?? '',
      userId: _string(payload['userId']) ?? '',
      balance: _number(payload['balance']),
      heldAmount: _number(payload['heldAmount']),
      currency: _string(payload['currency']) ?? 'INR',
      holds: _list(payload['holds'])
          .map(WalletHoldRecord.fromJson)
          .whereType<WalletHoldRecord>()
          .toList(growable: false),
      recentPayments: _list(payload['recentPayments'])
          .map(WalletPaymentRecord.fromJson)
          .whereType<WalletPaymentRecord>()
          .toList(growable: false),
      recentWithdrawals: _list(payload['recentWithdrawals'])
          .map(WithdrawalRecord.fromJson)
          .whereType<WithdrawalRecord>()
          .toList(growable: false),
    );
  }
}

class WalletHoldRecord {
  const WalletHoldRecord({
    required this.id,
    required this.walletId,
    required this.offerId,
    required this.amount,
    required this.currency,
    required this.status,
    required this.heldAt,
    required this.releasedAt,
    required this.offerDescription,
    required this.offerStatus,
  });

  final String id;
  final String walletId;
  final String offerId;
  final num amount;
  final String currency;
  final String status;
  final DateTime? heldAt;
  final DateTime? releasedAt;
  final String offerDescription;
  final String offerStatus;

  static WalletHoldRecord? fromJson(Object? input) {
    final json = _record(input);
    if (json == null) return null;
    final offer = _record(json['offer']);
    return WalletHoldRecord(
      id: _string(json['id']) ?? '',
      walletId: _string(json['walletId']) ?? '',
      offerId: _string(json['offerId']) ?? '',
      amount: _number(json['amount']),
      currency: _string(json['currency']) ?? 'INR',
      status: _string(json['status']) ?? 'ACTIVE',
      heldAt: _date(json['heldAt']),
      releasedAt: _date(json['releasedAt']),
      offerDescription: _string(offer?['description']) ?? '',
      offerStatus: _string(offer?['status']) ?? '',
    );
  }
}

class WalletPaymentRecord {
  const WalletPaymentRecord({
    required this.id,
    required this.offerId,
    required this.fromUserId,
    required this.toUserId,
    required this.grossAmount,
    required this.brandFeeAmount,
    required this.creatorFeeAmount,
    required this.gatewayFeeAmount,
    required this.brandTotalCost,
    required this.netPayout,
    required this.currency,
    required this.status,
    required this.type,
    required this.createdAt,
    required this.settledAt,
  });

  final String id;
  final String offerId;
  final String fromUserId;
  final String? toUserId;
  final num grossAmount;
  final num brandFeeAmount;
  final num creatorFeeAmount;
  final num gatewayFeeAmount;
  final num brandTotalCost;
  final num netPayout;
  final String currency;
  final String status;
  final String type;
  final DateTime? createdAt;
  final DateTime? settledAt;

  static WalletPaymentRecord? fromJson(Object? input) {
    final json = _record(input);
    if (json == null) return null;
    return WalletPaymentRecord(
      id: _string(json['id']) ?? '',
      offerId: _string(json['offerId']) ?? '',
      fromUserId: _string(json['fromUserId']) ?? '',
      toUserId: _string(json['toUserId']),
      grossAmount: _number(json['grossAmount']),
      brandFeeAmount: _number(json['brandFeeAmount']),
      creatorFeeAmount: _number(json['creatorFeeAmount']),
      gatewayFeeAmount: _number(json['gatewayFeeAmount']),
      brandTotalCost: _number(json['brandTotalCost']),
      netPayout: _number(json['netPayout']),
      currency: _string(json['currency']) ?? 'INR',
      status: _string(json['status']) ?? '',
      type: _string(json['type']) ?? 'OFFER_PAYMENT',
      createdAt: _date(json['createdAt']),
      settledAt: _date(json['settledAt']),
    );
  }
}

class WithdrawalRecord {
  const WithdrawalRecord({
    required this.id,
    required this.userId,
    required this.amount,
    required this.currency,
    required this.accountHolderName,
    required this.accountNumber,
    required this.ifsc,
    required this.razorpayPayoutId,
    required this.transactionReferenceNumber,
    required this.status,
    required this.failureReason,
    required this.createdAt,
    required this.processedAt,
  });

  final String id;
  final String userId;
  final num amount;
  final String currency;
  final String accountHolderName;
  final String accountNumber;
  final String ifsc;
  final String? razorpayPayoutId;
  final String? transactionReferenceNumber;
  final WithdrawalStatus status;
  final String? failureReason;
  final DateTime? createdAt;
  final DateTime? processedAt;

  String get maskedAccountNumber {
    final tail = accountNumber.length >= 4
        ? accountNumber.substring(accountNumber.length - 4)
        : accountNumber;
    return '••••$tail';
  }

  static WithdrawalRecord? fromJson(Object? input) {
    final json = _record(input);
    if (json == null) return null;
    final payload = _record(json['data']) ?? json;
    return WithdrawalRecord(
      id: _string(payload['id']) ?? '',
      userId: _string(payload['userId']) ?? '',
      amount: _number(payload['amount']),
      currency: _string(payload['currency']) ?? 'INR',
      accountHolderName: _string(payload['accountHolderName']) ?? '',
      accountNumber: _string(payload['accountNumber']) ?? '',
      ifsc: _string(payload['ifsc']) ?? '',
      razorpayPayoutId: _string(payload['razorpayPayoutId']),
      transactionReferenceNumber: _string(
        payload['transactionReferenceNumber'],
      ),
      status: withdrawalStatusFromApi(_string(payload['status'])),
      failureReason: _string(payload['failureReason']),
      createdAt: _date(payload['createdAt']),
      processedAt: _date(payload['processedAt']),
    );
  }
}

class WithdrawalRequest {
  const WithdrawalRequest({
    required this.amount,
    required this.accountHolderName,
    required this.accountNumber,
    required this.ifsc,
  });

  final num amount;
  final String accountHolderName;
  final String accountNumber;
  final String ifsc;

  Map<String, dynamic> toJson() => {
    'amount': amount,
    'accountHolderName': accountHolderName,
    'accountNumber': accountNumber,
    'ifsc': ifsc.toUpperCase(),
  };
}

class WalletTransactionRecord {
  const WalletTransactionRecord({
    required this.id,
    required this.title,
    required this.amount,
    required this.currency,
    required this.date,
    required this.filter,
    required this.type,
    this.offerId,
    this.isInbound = false,
    this.isRefund = false,
    this.withdrawalStatus,
  });

  final String id;
  final String title;
  final num amount;
  final String currency;
  final DateTime? date;
  final WalletTransactionFilter filter;
  final WalletTransactionType type;
  final String? offerId;
  final bool isInbound;
  final bool isRefund;
  final WithdrawalStatus? withdrawalStatus;

  bool get isDebit =>
      type == WalletTransactionType.withdrawal ||
      (type == WalletTransactionType.payment && !isInbound && !isRefund);
}

WithdrawalStatus withdrawalStatusFromApi(String? value) {
  switch ((value ?? '').toUpperCase()) {
    case 'PENDING':
      return WithdrawalStatus.pending;
    case 'PROCESSING':
      return WithdrawalStatus.processing;
    case 'COMPLETED':
      return WithdrawalStatus.completed;
    case 'REJECTED':
      return WithdrawalStatus.rejected;
    case 'FAILED':
      return WithdrawalStatus.failed;
    default:
      return WithdrawalStatus.unknown;
  }
}

String walletFilterLabel(WalletTransactionFilter filter) {
  switch (filter) {
    case WalletTransactionFilter.all:
      return 'All transactions';
    case WalletTransactionFilter.pendingPayment:
      return 'Pending payment';
    case WalletTransactionFilter.escrow:
      return 'Escrow';
    case WalletTransactionFilter.inReview:
      return 'In review';
    case WalletTransactionFilter.settled:
      return 'Settled';
    case WalletTransactionFilter.withdrawals:
      return 'Withdrawals';
  }
}

String walletTransactionTypeLabel(WalletTransactionType type) {
  switch (type) {
    case WalletTransactionType.hold:
      return 'HOLD';
    case WalletTransactionType.payment:
      return 'PAYMENT';
    case WalletTransactionType.withdrawal:
      return 'WITHDRAWAL';
  }
}

String withdrawalStatusLabel(WithdrawalStatus status) {
  switch (status) {
    case WithdrawalStatus.pending:
      return 'Pending';
    case WithdrawalStatus.processing:
      return 'Processing';
    case WithdrawalStatus.completed:
      return 'Completed';
    case WithdrawalStatus.rejected:
      return 'Rejected';
    case WithdrawalStatus.failed:
      return 'Failed';
    case WithdrawalStatus.unknown:
      return 'Unknown';
  }
}

String formatWalletCurrency(num value, String currency) {
  final symbol = switch (currency.toUpperCase()) {
    'INR' => '₹',
    'GBP' => '£',
    'EUR' => '€',
    'USD' => r'$',
    _ => '${currency.toUpperCase()} ',
  };
  final whole = value == value.roundToDouble();
  final formatted = whole ? value.round().toString() : value.toStringAsFixed(2);
  final chars = formatted.split('.');
  final sign = chars.first.startsWith('-') ? '-' : '';
  final intPart = chars.first.replaceFirst('-', '');
  final grouped = _formatIndianInteger(intPart);
  final decimal = chars.length > 1 ? '.${chars.last}' : '';
  return '$symbol$sign$grouped$decimal';
}

String formatWalletDate(DateTime? date) {
  if (date == null) return '-';
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  final hour = date.hour == 0
      ? 12
      : date.hour > 12
      ? date.hour - 12
      : date.hour;
  final minute = date.minute.toString().padLeft(2, '0');
  final suffix = date.hour >= 12 ? 'PM' : 'AM';
  return '${months[date.month - 1]} ${date.day}, ${date.year} $hour:$minute $suffix';
}

Map<String, Object?>? _record(Object? value) {
  if (value is Map<String, Object?>) return value;
  if (value is Map) return value.map((key, value) => MapEntry('$key', value));
  return null;
}

List<Object?> _list(Object? value) => value is List ? value : const [];

String? _string(Object? value) => value is String ? value : null;

num _number(Object? value) {
  if (value is num && value.isFinite) return value;
  if (value is String) return num.tryParse(value) ?? 0;
  return 0;
}

DateTime? _date(Object? value) {
  final raw = _string(value);
  if (raw == null || raw.isEmpty) return null;
  return DateTime.tryParse(raw)?.toLocal();
}

String _shortId(String value) =>
    value.length <= 8 ? value : value.substring(0, 8);

String _formatIndianInteger(String value) {
  if (value.length <= 3) return value;
  final lastThree = value.substring(value.length - 3);
  var head = value.substring(0, value.length - 3);
  final groups = <String>[];
  while (head.length > 2) {
    groups.insert(0, head.substring(head.length - 2));
    head = head.substring(0, head.length - 2);
  }
  if (head.isNotEmpty) groups.insert(0, head);
  return '${groups.join(',')},$lastThree';
}
