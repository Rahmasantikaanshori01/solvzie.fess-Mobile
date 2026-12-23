import 'dart:typed_data';

import 'package:mobile/core/network/api_client.dart';
import 'package:mobile/features/premium/models/membership_models.dart';
import 'package:mobile/features/premium/repository/membership_repository.dart';

/// Remote implementation of [MembershipRepository] backed by the Laravel API.
///
/// Membership state is strictly kept in memory and never persisted to
/// SharedPreferences as an authorization source. Always call
/// [clearSessionCache] on logout, account switch, or HTTP 401 session expiry.
class ApiMembershipRepository extends MembershipRepository {
  final ApiClient _client;

  final List<MembershipPlanModel> _plans = [];
  MembershipStatusModel _membership = const MembershipStatusModel.free();
  final List<PremiumOrderModel> _orders = [];

  bool _isLoading = false;
  bool _isMembershipLoading = false;
  bool _hasLoadedMembership = false;
  String? _errorMessage;
  bool _disposed = false;

  ApiMembershipRepository({required ApiClient client}) : _client = client;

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
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  void _safeNotify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  Future<List<MembershipPlanModel>> fetchPlans() async {
    try {
      final res = await _client.get('/api/v1/membership/plans');
      final raw = res.data;
      if (raw is List) {
        final parsed = raw
            .whereType<Map<String, dynamic>>()
            .map(MembershipPlanModel.fromJson)
            .toList();
        _plans
          ..clear()
          ..addAll(parsed);
        _errorMessage = null;
        _safeNotify();
      }
      return plans;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      _safeNotify();
      rethrow;
    } catch (e) {
      _errorMessage = 'Gagal memuat daftar paket: $e';
      _safeNotify();
      rethrow;
    }
  }

  @override
  Future<MembershipStatusModel> refreshMembership() async {
    if (!_client.hasToken) {
      await _client.loadSavedToken();
      if (!_client.hasToken) {
        _membership = const MembershipStatusModel.free();
        _hasLoadedMembership = true;
        _isMembershipLoading = false;
        _safeNotify();
        return _membership;
      }
    }

    _isMembershipLoading = true;
    _safeNotify();

    try {
      final res = await _client.get('/api/v1/membership');
      final data = res.data;
      if (data is Map<String, dynamic>) {
        _membership = MembershipStatusModel.fromJson(data);
      } else {
        _membership = const MembershipStatusModel.free();
      }
      _hasLoadedMembership = true;
      _errorMessage = null;
      return _membership;
    } on ApiException catch (e) {
      if (e.statusCode == 401 || e.statusCode == 403) {
        clearSessionCache();
      } else {
        _errorMessage = e.message;
      }
      return _membership;
    } catch (e) {
      _errorMessage = 'Gagal memuat status membership: $e';
      return _membership;
    } finally {
      _isMembershipLoading = false;
      _safeNotify();
    }
  }

  @override
  Future<List<PremiumOrderModel>> fetchOrders() async {
    if (!_client.hasToken) {
      await _client.loadSavedToken();
      if (!_client.hasToken) {
        _orders.clear();
        _safeNotify();
        return orders;
      }
    }

    _isLoading = true;
    _errorMessage = null;
    _safeNotify();

    try {
      final res = await _client.get('/api/v1/premium-orders');
      final raw = res.data;
      if (raw is List) {
        final parsed = raw
            .whereType<Map<String, dynamic>>()
            .map(PremiumOrderModel.fromJson)
            .toList();
        _orders
          ..clear()
          ..addAll(parsed);
      }
      _errorMessage = null;
      return orders;
    } on ApiException catch (e) {
      if (e.statusCode == 401 || e.statusCode == 403) {
        clearSessionCache();
      } else {
        _errorMessage = e.message;
      }
      return orders;
    } catch (e) {
      _errorMessage = 'Gagal memuat daftar pesanan: $e';
      return orders;
    } finally {
      _isLoading = false;
      _safeNotify();
    }
  }

  @override
  Future<PremiumOrderModel?> fetchOrderDetail(String orderId) async {
    final trimmedId = orderId.trim();
    if (trimmedId.isEmpty) return null;

    if (!_client.hasToken) {
      await _client.loadSavedToken();
      if (!_client.hasToken) return null;
    }

    try {
      final res = await _client.get('/api/v1/premium-orders/$trimmedId');
      final data = res.data;
      if (data is Map<String, dynamic>) {
        final updated = PremiumOrderModel.fromJson(data);
        final idx = _orders.indexWhere((o) => o.id == updated.id);
        if (idx != -1) {
          _orders[idx] = updated;
        } else {
          _orders.insert(0, updated);
        }
        _errorMessage = null;
        _safeNotify();
        return updated;
      }
      return null;
    } on ApiException catch (e) {
      if (e.statusCode == 401 || e.statusCode == 403) {
        clearSessionCache();
      } else {
        _errorMessage = e.message;
        _safeNotify();
      }
      rethrow;
    }
  }

  @override
  Future<PremiumOrderModel> createOrder({
    required String planCode,
    required OrderPaymentMethod paymentMethod,
    required Uint8List proofBytes,
    required String proofFileName,
  }) async {
    final normalizedPlan = planCode.trim().toUpperCase();
    if (normalizedPlan != 'WEEK' && normalizedPlan != 'MONTH') {
      throw const ApiException(
        statusCode: 422,
        message: 'Paket yang dipilih tidak valid untuk pembelian.',
      );
    }

    final validationError = _validateProof(proofBytes, proofFileName);
    if (validationError != null) {
      throw ApiException(statusCode: 422, message: validationError);
    }

    final res = await _client.multipart(
      '/api/v1/premium-orders',
      fields: <String, String>{
        'plan_code': normalizedPlan,
        'payment_method': paymentMethod.apiValue,
      },
      files: <MultipartFilePayload>[
        MultipartFilePayload(
          field: 'payment_proof',
          fileName: proofFileName.trim(),
          bytes: proofBytes,
          contentType: _inferMime(proofFileName),
        ),
      ],
    );

    final data = res.data;
    if (data is Map<String, dynamic>) {
      final created = PremiumOrderModel.fromJson(data);
      _orders.insert(0, created);
      _errorMessage = null;
      _safeNotify();
      return created;
    }

    throw const ApiException(
      statusCode: 0,
      message: 'Respons server tidak valid saat membuat pesanan.',
    );
  }

  @override
  Future<Uint8List?> fetchProofBytes(String orderId) async {
    final trimmedId = orderId.trim();
    if (trimmedId.isEmpty) return null;
    return _client.downloadBytes(
      '/api/v1/premium-orders/$trimmedId/proof',
      authenticated: true,
    );
  }

  @override
  void clearSessionCache() {
    _membership = const MembershipStatusModel.free();
    _orders.clear();
    _hasLoadedMembership = false;
    _isMembershipLoading = false;
    _errorMessage = null;
    _isLoading = false;
    _safeNotify();
  }

  String? _validateProof(Uint8List bytes, String fileName) {
    if (bytes.isEmpty) {
      return 'File bukti pembayaran kosong.';
    }
    if (bytes.length > kMaxPaymentProofBytes) {
      return 'Ukuran file bukti pembayaran maksimal 5 MB.';
    }
    final ext = _fileExtension(fileName);
    if (!kAllowedPaymentProofExtensions.contains(ext)) {
      return 'Format bukti pembayaran harus JPG, JPEG, atau PNG.';
    }
    return null;
  }

  static String _fileExtension(String fileName) {
    final trimmed = fileName.trim().toLowerCase();
    final dotIdx = trimmed.lastIndexOf('.');
    if (dotIdx == -1 || dotIdx == trimmed.length - 1) return '';
    return trimmed.substring(dotIdx + 1);
  }

  static String _inferMime(String fileName) {
    final ext = _fileExtension(fileName);
    if (ext == 'png') return 'image/png';
    return 'image/jpeg';
  }
}
