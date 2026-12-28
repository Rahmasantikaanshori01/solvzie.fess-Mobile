import 'package:flutter/foundation.dart';
import 'package:mobile/features/premium/models/membership_models.dart';

/// UI selection state for the Premium pricing screen (`WEEK` or `MONTH`).
///
/// Membership activation and order approval are controlled exclusively by the
/// Laravel Backend Admin; no client-side approval simulation exists.
class PremiumSelectionController extends ChangeNotifier {
  String _selectedPlanCode = 'MONTH';

  String get selectedPlanCode => _selectedPlanCode;

  void selectPlanCode(String code) {
    final normalized = code.trim().toUpperCase();
    if (normalized != 'WEEK' && normalized != 'MONTH') return;
    if (_selectedPlanCode == normalized) return;
    _selectedPlanCode = normalized;
    notifyListeners();
  }

  MembershipPlanModel resolveSelectedPlan(List<MembershipPlanModel> plans) {
    for (final plan in plans) {
      if (plan.code.toUpperCase() == _selectedPlanCode && plan.isPurchasable) {
        return plan;
      }
    }
    for (final plan in plans) {
      if (plan.isPurchasable) return plan;
    }
    return const MembershipPlanModel(
      code: 'MONTH',
      name: 'Month',
      price: 35000,
      durationDays: 30,
      isPurchasable: true,
    );
  }
}
