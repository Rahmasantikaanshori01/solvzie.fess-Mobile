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
