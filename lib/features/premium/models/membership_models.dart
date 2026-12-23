// Models for the Laravel Membership & Premium Order API.
//
// Field names verified directly against:
// - `MembershipService::getPlans()`
// - `MembershipService::getStatus()`
// - `PremiumOrderResource::toArray()`

enum OrderPaymentMethod { bank, qris }

extension OrderPaymentMethodX on OrderPaymentMethod {
  String get apiValue => name; // 'bank' | 'qris'

  String get label {
    switch (this) {
      case OrderPaymentMethod.bank:
        return 'Transfer Bank';
      case OrderPaymentMethod.qris:
        return 'QRIS';
    }
  }

  static OrderPaymentMethod fromApi(String? raw) {
    switch (raw?.trim().toLowerCase()) {
      case 'qris':
        return OrderPaymentMethod.qris;
      default:
        return OrderPaymentMethod.bank;
    }
  }
}

enum PremiumOrderState { pending, approved, rejected }

extension PremiumOrderStateX on PremiumOrderState {
  String get apiValue => name;

  String get label {
    switch (this) {
      case PremiumOrderState.pending:
        return 'Menunggu Persetujuan';
      case PremiumOrderState.approved:
        return 'Disetujui';
      case PremiumOrderState.rejected:
        return 'Ditolak';
    }
  }

  static PremiumOrderState fromApi(String? raw) {
    switch (raw?.trim().toLowerCase()) {
      case 'approved':
        return PremiumOrderState.approved;
      case 'rejected':
        return PremiumOrderState.rejected;
      default:
        return PremiumOrderState.pending;
    }
  }
}

/// Represents a membership plan returned by `GET /api/v1/membership/plans`.
class MembershipPlanModel {
  final String code; // 'FREE' | 'WEEK' | 'MONTH'
  final String name;
  final int price;
  final int durationDays;
  final bool isPurchasable;

  const MembershipPlanModel({
    required this.code,
    required this.name,
    required this.price,
    required this.durationDays,
    required this.isPurchasable,
  });

  bool get isFree => code.toUpperCase() == 'FREE' || price <= 0;

  String get formattedPrice {
    if (price <= 0) return 'Rp 0';
    final digits = price.toString();
    final buffer = StringBuffer();
    for (int i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) {
        buffer.write('.');
      }
      buffer.write(digits[i]);
    }
    return 'Rp $buffer';
  }

  factory MembershipPlanModel.fromJson(Map<String, dynamic> json) {
    final code = _readString(json, 'code').toUpperCase();
    final price = _readInt(json['price']);
    final durationDays = _readInt(json['duration_days']);
    final purchasable = json['purchasable'];

    return MembershipPlanModel(
      code: code,
      name: _readString(json, 'name', fallback: code),
      price: price,
      durationDays: durationDays,
      isPurchasable: purchasable is bool
          ? purchasable
          : (code != 'FREE' && price > 0),
    );
  }
}

/// Represents the active user's membership status from `GET /api/v1/membership`.
class MembershipStatusModel {
  final String planCode; // 'FREE' | 'WEEK' | 'MONTH'
  final String planName;
  final bool isPremium;
  final bool isExpired;
  final DateTime? startedAt;
  final DateTime? expiresAt;
  final int remainingDays;
  final String lastPlanCode;
  final DateTime? lastExpiresAt;

  const MembershipStatusModel({
    required this.planCode,
    this.planName = 'Free',
    required this.isPremium,
    this.isExpired = false,
    this.startedAt,
    this.expiresAt,
    this.remainingDays = 0,
    this.lastPlanCode = 'FREE',
    this.lastExpiresAt,
  });

  const MembershipStatusModel.free()
    : planCode = 'FREE',
      planName = 'Free',
      isPremium = false,
      isExpired = false,
      startedAt = null,
      expiresAt = null,
      remainingDays = 0,
      lastPlanCode = 'FREE',
      lastExpiresAt = null;

  bool get isActivePremium =>
      isPremium && (expiresAt == null || expiresAt!.isAfter(DateTime.now()));

  factory MembershipStatusModel.fromJson(Map<String, dynamic> json) {
    final planCode = _readString(
      json,
      'plan_code',
      fallback: 'FREE',
    ).toUpperCase();
    final expiresAt = _readDateTime(json['expires_at']);
    final isPremium = json['is_premium'] == true;

    return MembershipStatusModel(
      planCode: planCode,
      planName: _readString(json, 'plan_name', fallback: planCode),
      isPremium: isPremium,
      isExpired: json['is_expired'] == true,
      startedAt: _readDateTime(json['started_at']),
      expiresAt: expiresAt,
      remainingDays: _readInt(json['remaining_days']),
      lastPlanCode: _readString(
        json,
        'last_plan_code',
        fallback: planCode,
      ).toUpperCase(),
      lastExpiresAt: _readDateTime(json['last_expires_at']),
    );
  }
}

/// Represents a premium order from `/api/v1/premium-orders` (`PremiumOrderResource`).
class PremiumOrderModel {
  final String id;
  final String orderCode;
  final String planCode;
  final int amount;
  final int durationDays;
  final OrderPaymentMethod paymentMethod;
  final bool hasPaymentProof;
  final String? paymentProofUrl;
  final PremiumOrderState status;
  final String? rejectionReason;
  final DateTime? reviewedAt;
  final DateTime? activatedAt;
  final DateTime? expiresAt;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const PremiumOrderModel({
    required this.id,
    required this.orderCode,
    required this.planCode,
    required this.amount,
    required this.durationDays,
    required this.paymentMethod,
    required this.hasPaymentProof,
    this.paymentProofUrl,
    required this.status,
    this.rejectionReason,
    this.reviewedAt,
    this.activatedAt,
    this.expiresAt,
    this.createdAt,
    this.updatedAt,
  });

  bool get isPending => status == PremiumOrderState.pending;
  bool get isApproved => status == PremiumOrderState.approved;
  bool get isRejected => status == PremiumOrderState.rejected;

  factory PremiumOrderModel.fromJson(Map<String, dynamic> json) {
    return PremiumOrderModel(
      id: (json['id'] ?? '').toString(),
      orderCode: _readString(json, 'order_code'),
      planCode: _readString(json, 'plan_code').toUpperCase(),
      amount: _readInt(json['amount']),
      durationDays: _readInt(json['duration_days']),
      paymentMethod: OrderPaymentMethodX.fromApi(
        _readNullableString(json, 'payment_method'),
      ),
      hasPaymentProof: json['has_payment_proof'] == true,
      paymentProofUrl: _readNullableString(json, 'payment_proof_url'),
      status: PremiumOrderStateX.fromApi(_readNullableString(json, 'status')),
      rejectionReason: _readNullableString(json, 'rejection_reason'),
      reviewedAt: _readDateTime(json['reviewed_at']),
      activatedAt: _readDateTime(json['activated_at']),
      expiresAt: _readDateTime(json['expires_at']),
      createdAt: _readDateTime(json['created_at']),
      updatedAt: _readDateTime(json['updated_at']),
    );
  }
}

String _readString(
  Map<String, dynamic> json,
  String key, {
  String fallback = '',
}) {
  final value = json[key];
  if (value == null) return fallback;
  final text = value.toString().trim();
  return text.isNotEmpty ? text : fallback;
}

String? _readNullableString(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value == null) return null;
  final text = value.toString().trim();
  return text.isNotEmpty ? text : null;
}

int _readInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) {
    final parsed = num.tryParse(value.trim());
    if (parsed != null) return parsed.toInt();
  }
  return 0;
}

DateTime? _readDateTime(dynamic value) {
  if (value == null) return null;
  if (value is DateTime) return value;
  final text = value.toString().trim();
  if (text.isEmpty) return null;
  return DateTime.tryParse(text)?.toLocal();
}
