import 'package:flutter/foundation.dart';

enum PremiumPlan { mingguan, bulanan, tahunan }

enum PaymentMethod { bank, qris }

enum PremiumOrderStatus { pending, approved }

extension PremiumPlanX on PremiumPlan {
  String get label {
    switch (this) {
      case PremiumPlan.mingguan:
        return 'Mingguan';
      case PremiumPlan.bulanan:
        return 'Bulanan';
      case PremiumPlan.tahunan:
        return 'Tahunan';
    }
  }

  String get priceText => 'Rp 0';
}

extension PaymentMethodX on PaymentMethod {
  String get label {
    switch (this) {
      case PaymentMethod.bank:
        return 'Transfer Bank';
      case PaymentMethod.qris:
        return 'QRIS';
    }
  }

  String get description {
    switch (this) {
      case PaymentMethod.bank:
        return 'Transfer melalui rekening bank.';
      case PaymentMethod.qris:
        return 'Pindai kode QR untuk pembayaran.';
    }
  }

  String get availabilityNote {
    switch (this) {
      case PaymentMethod.bank:
        return 'Nomor rekening belum tersedia.';
      case PaymentMethod.qris:
        return 'Kode QR pembayaran belum tersedia.';
    }
  }

  String get simulationInstruction {
    switch (this) {
      case PaymentMethod.bank:
        return 'Untuk simulasi Transfer Bank, jangan transfer uang. Pilih gambar contoh di bawah.';
      case PaymentMethod.qris:
        return 'Untuk simulasi QRIS, tidak ada kode yang perlu dipindai. Pilih gambar contoh di bawah.';
    }
  }
}

class PremiumOrder {
  final PremiumPlan plan;
  final PaymentMethod method;
  final String proofName;
  final DateTime date;
  final PremiumOrderStatus status;

  const PremiumOrder({
    required this.plan,
    required this.method,
    required this.proofName,
    required this.date,
    required this.status,
  });

  PremiumOrder copyWith({PremiumOrderStatus? status}) {
    return PremiumOrder(
      plan: plan,
      method: method,
      proofName: proofName,
      date: date,
      status: status ?? this.status,
    );
  }
}

/// Client-side state controller for the Premium simulation flow from Figma.
///
/// Kept separate from Backend API repositories because Premium endpoints are
/// not yet implemented in the Laravel backend.
class PremiumController extends ChangeNotifier {
  PremiumController._();

  static final PremiumController instance = PremiumController._();

  PremiumPlan _selectedPlan = PremiumPlan.bulanan;
  PremiumOrder? _order;

  PremiumPlan get selectedPlan => _selectedPlan;
  PremiumOrder? get order => _order;
  bool get isPremium => _order?.status == PremiumOrderStatus.approved;

  void selectPlan(PremiumPlan plan) {
    if (_order != null) return;
    _selectedPlan = plan;
    notifyListeners();
  }

  void submitOrder({
    required PaymentMethod method,
    required String proofName,
  }) {
    _order = PremiumOrder(
      plan: _selectedPlan,
      method: method,
      proofName: proofName,
      date: DateTime.now(),
      status: PremiumOrderStatus.pending,
    );
    notifyListeners();
  }

  void simulateApprove() {
    if (_order == null || _order!.status == PremiumOrderStatus.approved) return;
    _order = _order!.copyWith(status: PremiumOrderStatus.approved);
    notifyListeners();
  }

  void resetForTest() {
    _selectedPlan = PremiumPlan.bulanan;
    _order = null;
    notifyListeners();
  }
}
