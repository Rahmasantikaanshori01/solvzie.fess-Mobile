import 'package:flutter/foundation.dart';
import 'package:mobile/features/premium/models/membership_models.dart';

/// Maximum allowed payment proof size: 5 MB.
const int kMaxPaymentProofBytes = 5 * 1024 * 1024;

/// Allowed payment proof file extensions matching Backend validation.
const Set<String> kAllowedPaymentProofExtensions = {'jpg', 'jpeg', 'png'};

/// Contract for Membership & Premium Order data operations.
///
/// Backed by [ApiMembershipRepository] in production.
abstract class MembershipRepository extends ChangeNotifier {
  /// Available membership plans from Backend (`FREE`, `WEEK`, `MONTH`).
  List<MembershipPlanModel> get plans;

  /// Current authenticated account's membership status.
  /// Defaults to [MembershipStatusModel.free] when signed out or unverified.
  MembershipStatusModel get membership;

  /// Authenticated account's premium orders.
  List<PremiumOrderModel> get orders;

  /// Whether the active account currently holds an active Premium membership.
  bool get isPremium => membership.isActivePremium;

  /// Most recent pending order, if any.
  PremiumOrderModel? get pendingOrder {
    for (final order in orders) {
      if (order.isPending) return order;
    }
    return null;
  }

  /// Whether an orders/plans network request is currently running.
  bool get isLoading;

  /// Whether a membership status refresh is currently running.
  /// Use this in UI so a loading account is not mistaken for FREE.
  bool get isMembershipLoading;

  /// Whether membership status has been fetched at least once for the current session.
  bool get hasLoadedMembership;

  /// Latest user-facing error message, if any.
  String? get errorMessage;

  /// Fetches available membership plans (`GET /api/v1/membership/plans`).
  Future<List<MembershipPlanModel>> fetchPlans();

  /// Refreshes the active account's membership status (`GET /api/v1/membership`).
  Future<MembershipStatusModel> refreshMembership();

  /// Fetches the active account's order history (`GET /api/v1/premium-orders`).
  Future<List<PremiumOrderModel>> fetchOrders();

  /// Fetches one order's details (`GET /api/v1/premium-orders/{id}`).
  Future<PremiumOrderModel?> fetchOrderDetail(String orderId);

  /// Creates a new premium order with payment proof (`POST /api/v1/premium-orders`).
  Future<PremiumOrderModel> createOrder({
    required String planCode,
    required OrderPaymentMethod paymentMethod,
    required Uint8List proofBytes,
    required String proofFileName,
  });

  /// Downloads the payment proof bytes for an order (`GET /api/v1/premium-orders/{id}/proof`).
  Future<Uint8List?> fetchProofBytes(String orderId);

  /// Clears all in-memory membership and order state on logout or session expiry.
  void clearSessionCache();
}

/// Default fallback plans matching Backend `config/membership.php`
/// (`FREE`, `WEEK`, `MONTH`). Used for tests and initial display before
/// `/api/v1/membership/plans` finishes loading.
const List<MembershipPlanModel> kDefaultMembershipPlans = [
  MembershipPlanModel(
    code: 'FREE',
    name: 'Free',
    price: 0,
    durationDays: 0,
    isPurchasable: false,
  ),
  MembershipPlanModel(
    code: 'WEEK',
    name: 'Week',
    price: 10000,
    durationDays: 7,
    isPurchasable: true,
  ),
  MembershipPlanModel(
    code: 'MONTH',
    name: 'Month',
    price: 35000,
    durationDays: 30,
    isPurchasable: true,
  ),
];

/// In-memory [MembershipRepository] for widget tests and standalone previews.
/// Does NOT allow client-side self-approval of orders.
class MockMembershipRepository extends MembershipRepository {
  MockMembershipRepository({
    List<MembershipPlanModel>? initialPlans,
    MembershipStatusModel? initialMembership,
    List<PremiumOrderModel>? initialOrders,
  }) : _plans = List<MembershipPlanModel>.from(
         initialPlans ?? kDefaultMembershipPlans,
       ),
       _membership = initialMembership ?? const MembershipStatusModel.free(),
       _orders = List<PremiumOrderModel>.from(initialOrders ?? const []);

  static final MockMembershipRepository instance = MockMembershipRepository();

  final List<MembershipPlanModel> _plans;
  MembershipStatusModel _membership;
  final List<PremiumOrderModel> _orders;
  bool _isLoading = false;
  bool _isMembershipLoading = false;
  bool _hasLoadedMembership = true;
  String? _errorMessage;

  @override
  List<MembershipPlanModel> get plans => List.unmodifiable(_plans);

  @override
  MembershipStatusModel get membership => _membership;

  @override
  List<PremiumOrderModel> get orders => List.unmodifiable(_orders);

  @override
  bool get isLoading => _isLoading;

  @override
  bool get isMembershipLoading => _isMembershipLoading;

  @override
  bool get hasLoadedMembership => _hasLoadedMembership;

  @override
  String? get errorMessage => _errorMessage;

  @override
  Future<List<MembershipPlanModel>> fetchPlans() async => plans;

  @override
  Future<MembershipStatusModel> refreshMembership() async => _membership;

  @override
  Future<List<PremiumOrderModel>> fetchOrders() async => orders;

  @override
  Future<PremiumOrderModel?> fetchOrderDetail(String orderId) async {
    for (final order in _orders) {
      if (order.id == orderId) return order;
    }
    return null;
  }

  @override
  Future<PremiumOrderModel> createOrder({
    required String planCode,
    required OrderPaymentMethod paymentMethod,
    required Uint8List proofBytes,
    required String proofFileName,
  }) async {
    final normalized = planCode.trim().toUpperCase();
    final matched = _plans.firstWhere(
      (p) => p.code == normalized && p.isPurchasable,
      orElse: () => kDefaultMembershipPlans[2],
    );
    final created = PremiumOrderModel(
      id: '${_orders.length + 1}',
      orderCode: 'ORD-TEST-${_orders.length + 1}',
      planCode: matched.code,
      amount: matched.price,
      durationDays: matched.durationDays,
      paymentMethod: paymentMethod,
      hasPaymentProof: true,
      status: PremiumOrderState.pending,
      createdAt: DateTime.now(),
    );
    _orders.insert(0, created);
    notifyListeners();
    return created;
  }

  @override
  Future<Uint8List?> fetchProofBytes(String orderId) async => null;

  @override
  void clearSessionCache() {
    _membership = const MembershipStatusModel.free();
    _orders.clear();
    _isLoading = false;
    _isMembershipLoading = false;
    _hasLoadedMembership = false;
    _errorMessage = null;
    notifyListeners();
  }

  void resetForTest({
    MembershipStatusModel? membership,
    List<PremiumOrderModel>? orders,
  }) {
    _plans
      ..clear()
      ..addAll(kDefaultMembershipPlans);
    _membership = membership ?? const MembershipStatusModel.free();
    _orders
      ..clear()
      ..addAll(orders ?? const []);
    _isLoading = false;
    _isMembershipLoading = false;
    _hasLoadedMembership = true;
    _errorMessage = null;
    notifyListeners();
  }
}
