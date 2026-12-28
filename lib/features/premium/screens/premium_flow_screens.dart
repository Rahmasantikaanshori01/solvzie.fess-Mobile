import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile/core/constants/colors.dart';
import 'package:mobile/core/constants/typography.dart';
import 'package:mobile/core/network/api_client.dart';
import 'package:mobile/features/premium/models/membership_models.dart';
import 'package:mobile/features/premium/repository/membership_repository.dart';
import 'package:mobile/features/premium/screens/premium_screen.dart';
import 'package:mobile/features/premium/widgets/premium_artwork.dart';

/// Shared scaffold for Premium checkout, success, status, and active screens.
class _PremiumFlowScaffold extends StatelessWidget {
  final String? title;
  final Widget child;

  const _PremiumFlowScaffold({this.title, required this.child});

  static const Color _bgTeal = Color(0xFF1B5F78);
  static const Color _outerTeal = Color(0xFF0E4659);

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final compositionWidth = screenWidth > 430.0 ? 430.0 : screenWidth;
    final double titleFontSize = (compositionWidth * 0.108).clamp(34.0, 44.0);

    return Scaffold(
      backgroundColor: _outerTeal,
      body: Center(
        child: SizedBox(
          width: compositionWidth,
          height: double.infinity,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: _bgTeal,
              boxShadow: screenWidth > 430.0
                  ? const [BoxShadow(color: Color(0xFF082D3D), blurRadius: 60)]
                  : null,
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                const Positioned.fill(
                  child: CustomPaint(painter: PremiumGridPainter()),
                ),
                SafeArea(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(12, 16, 12, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (title != null) ...[
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Material(
                                color: const Color(0xFF144C60),
                                shape: const CircleBorder(),
                                child: InkWell(
                                  onTap: () => Navigator.of(context).pop(),
                                  customBorder: const CircleBorder(),
                                  child: Container(
                                    width: 44,
                                    height: 44,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: Colors.white.withValues(
                                          alpha: 0.65,
                                        ),
                                      ),
                                      boxShadow: const [
                                        BoxShadow(
                                          color: Color(0xFF103C50),
                                          offset: Offset(0, 3),
                                          blurRadius: 0,
                                        ),
                                      ],
                                    ),
                                    child: const Icon(
                                      Icons.chevron_left_rounded,
                                      color: Colors.white,
                                      size: 28,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Transform.rotate(
                                  angle: -2.0 * 3.14159265 / 180,
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      title!.toUpperCase(),
                                      maxLines: 2,
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontFamily:
                                            SplashTypography.fontFredoka,
                                        fontFamilyFallback:
                                            SplashTypography.fontFallbackSans,
                                        fontSize: titleFontSize,
                                        height: 0.94,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: -titleFontSize * 0.045,
                                        color: const Color(0xFF8DF0BC),
                                        shadows: const [
                                          Shadow(
                                            offset: Offset(0, 1),
                                            color: Color(0xFF4CC38A),
                                          ),
                                          Shadow(
                                            offset: Offset(0, 2),
                                            color: Color(0xFF4CC38A),
                                          ),
                                          Shadow(
                                            offset: Offset(0, 4),
                                            color: Color(0xFF21765F),
                                          ),
                                          Shadow(
                                            offset: Offset(0, 6),
                                            color: Color(0xFF154454),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 44),
                            ],
                          ),
                          const SizedBox(height: 12),
                        ],
                        child,
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class PremiumCheckoutScreen extends StatefulWidget {
  final MembershipRepository repository;
  final MembershipPlanModel plan;

  const PremiumCheckoutScreen({
    super.key,
    required this.repository,
    required this.plan,
  });

  @override
  State<PremiumCheckoutScreen> createState() => _PremiumCheckoutScreenState();
}

class _PremiumCheckoutScreenState extends State<PremiumCheckoutScreen> {
  OrderPaymentMethod _method = OrderPaymentMethod.bank;
  Uint8List? _proofBytes;
  String? _proofName;
  String? _error;
  bool _isSubmitting = false;

  Future<void> _pickProof() async {
    if (_isSubmitting) return;
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(source: ImageSource.gallery);
      if (picked == null) return;

      final ext = _fileExtension(picked.name);
      if (!kAllowedPaymentProofExtensions.contains(ext)) {
        setState(() {
          _proofBytes = null;
          _proofName = null;
          _error = 'Format bukti pembayaran harus JPG, JPEG, atau PNG.';
        });
        return;
      }

      final bytes = await picked.readAsBytes();
      if (!mounted) return;

      if (bytes.isEmpty || bytes.length > kMaxPaymentProofBytes) {
        setState(() {
          _proofBytes = null;
          _proofName = null;
          _error = 'Pilih gambar PNG atau JPG berukuran maksimal 5 MB.';
        });
        return;
      }

      setState(() {
        _proofBytes = bytes;
        _proofName = picked.name;
        _error = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Gagal membuka galeri. Coba lagi.';
      });
    }
  }

  static String _fileExtension(String fileName) {
    final lower = fileName.trim().toLowerCase();
    final dot = lower.lastIndexOf('.');
    if (dot == -1 || dot == lower.length - 1) return '';
    return lower.substring(dot + 1);
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    if (_proofBytes == null || _proofName == null || _proofName!.isEmpty) {
      setState(() {
        _error = 'Pilih gambar bukti pembayaran terlebih dahulu.';
      });
      return;
    }

    setState(() {
      _isSubmitting = true;
      _error = null;
    });

    try {
      final created = await widget.repository.createOrder(
        planCode: widget.plan.code,
        paymentMethod: _method,
        proofBytes: _proofBytes!,
        proofFileName: _proofName!,
      );
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => PremiumSuccessScreen(
            repository: widget.repository,
            order: created,
          ),
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _error = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _error = 'Gagal mengirim pesanan. Periksa koneksimu dan coba lagi.';
      });
    }
  }

  String get _availabilityNote => _method == OrderPaymentMethod.bank
      ? 'Nomor rekening belum tersedia.'
      : 'Kode QR pembayaran belum tersedia.';

  String get _simulationInstruction => _method == OrderPaymentMethod.bank
      ? 'Transfer sesuai nominal paket, lalu unggah bukti pembayaran di bawah.'
      : 'Pindai QRIS sesuai nominal paket, lalu unggah bukti pembayaran di bawah.';

  @override
  Widget build(BuildContext context) {
    final plan = widget.plan;
    final bool isMonth = plan.code.toUpperCase() == 'MONTH';

    return _PremiumFlowScaffold(
      title: 'Order\nPremium',
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFFFFFFFF),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0xFFD946EF), width: 2),
          boxShadow: const [
            BoxShadow(
              color: Color(0xFF123F57),
              offset: Offset(0, 5),
              blurRadius: 0,
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Summary box with exact Figma 3D crown illustration
            Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  constraints: const BoxConstraints(minHeight: 88),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF2E9FF),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFFCF9FF7)),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0xFFE1CBFB),
                        offset: Offset(0, 3),
                        blurRadius: 0,
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Transform.rotate(
                        angle: -8.0 * 3.14159265 / 180,
                        child: const PremiumCrown(width: 70),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              'Paket ${plan.code}${plan.durationDays > 0 ? ' (${plan.durationDays} hari)' : ''}',
                              style: const TextStyle(
                                fontFamily: SplashTypography.fontFredoka,
                                fontFamilyFallback:
                                    SplashTypography.fontFallbackSans,
                                fontSize: 18,
                                height: 1.15,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF281940),
                              ),
                            ),
                            Text(
                              plan.formattedPrice,
                              style: const TextStyle(
                                fontFamily: SplashTypography.fontFredoka,
                                fontFamilyFallback:
                                    SplashTypography.fontFallbackSans,
                                fontSize: 28,
                                height: 1.1,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF281940),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                if (isMonth)
                  Positioned(
                    top: -6,
                    right: 8,
                    child: Transform.rotate(
                      angle: -3.0 * 3.14159265 / 180,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF8C24A0),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: Colors.white),
                        ),
                        child: const Text(
                          'PALING HEMAT',
                          style: TextStyle(
                            fontFamily: SplashTypography.fontFredoka,
                            fontFamilyFallback:
                                SplashTypography.fontFallbackSans,
                            fontSize: 11,
                            height: 1.0,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 14),

            const Text(
              'Metode Pembayaran',
              style: TextStyle(
                fontFamily: SplashTypography.fontFredoka,
                fontFamilyFallback: SplashTypography.fontFallbackSans,
                fontSize: 20,
                height: 1.15,
                fontWeight: FontWeight.w600,
                color: Color(0xFF281940),
              ),
            ),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                color: const Color(0xFFEFF3FC),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFDEDCF3)),
              ),
              child: Column(
                children: [
                  for (final m in OrderPaymentMethod.values) ...[
                    Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: _isSubmitting
                            ? null
                            : () => setState(() {
                                _method = m;
                                _error = null;
                              }),
                        borderRadius: BorderRadius.circular(17),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.only(top: 2),
                                    child: Container(
                                      width: 18,
                                      height: 18,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: Colors.white,
                                        border: Border.all(
                                          color: _method == m
                                              ? const Color(0xFF6433BD)
                                              : const Color(0xFF7D7491),
                                          width: 1.5,
                                        ),
                                      ),
                                      alignment: Alignment.center,
                                      child: _method == m
                                          ? Container(
                                              width: 10,
                                              height: 10,
                                              decoration: const BoxDecoration(
                                                shape: BoxShape.circle,
                                                color: Color(0xFF6433BD),
                                              ),
                                            )
                                          : null,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          m.label,
                                          style: const TextStyle(
                                            fontFamily:
                                                SplashTypography.fontInter,
                                            fontFamilyFallback: SplashTypography
                                                .fontFallbackSans,
                                            fontSize: 14,
                                            height: 1.25,
                                            fontWeight: FontWeight.w700,
                                            color: Color(0xFF281940),
                                          ),
                                        ),
                                        Text(
                                          m == OrderPaymentMethod.bank
                                              ? 'Transfer melalui rekening bank.'
                                              : 'Pindai kode QR untuk pembayaran.',
                                          style: const TextStyle(
                                            fontFamily:
                                                SplashTypography.fontInter,
                                            fontFamilyFallback: SplashTypography
                                                .fontFallbackSans,
                                            fontSize: 13.5,
                                            height: 1.3,
                                            color: Color(0xFF4E4367),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              if (_method == m)
                                Container(
                                  width: double.infinity,
                                  margin: const EdgeInsets.only(
                                    top: 10,
                                    left: 28,
                                    bottom: 2,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: const Color(0xFFE5DAF8),
                                    ),
                                  ),
                                  child: Text(
                                    _availabilityNote,
                                    style: const TextStyle(
                                      fontFamily: SplashTypography.fontInter,
                                      fontFamilyFallback:
                                          SplashTypography.fontFallbackSans,
                                      fontSize: 13.5,
                                      height: 1.3,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF4E4367),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    if (m == OrderPaymentMethod.bank)
                      const Divider(height: 1, color: Color(0xFFDCD9F3)),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Simulation note with exact Figma sparkle glyph
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFEFE5FC),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 2),
                    child: PremiumFeatureGlyph(
                      glyph: PremiumGlyph.sparkle,
                      color: Color(0xFF6734AE),
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Instruksi Pembayaran',
                          style: TextStyle(
                            fontFamily: SplashTypography.fontInter,
                            fontFamilyFallback:
                                SplashTypography.fontFallbackSans,
                            fontSize: 14,
                            height: 1.25,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF281940),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _simulationInstruction,
                          style: const TextStyle(
                            fontFamily: SplashTypography.fontInter,
                            fontFamilyFallback:
                                SplashTypography.fontFallbackSans,
                            fontSize: 13.5,
                            height: 1.3,
                            color: Color(0xFF4E4367),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Upload proof button with exact dashed purple border
            DashedRRectBox(
              color: const Color(0xFFA785D8),
              backgroundColor: const Color(0xFFFAF7FF),
              strokeWidth: 2,
              radius: 18,
              child: Material(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(18),
                child: InkWell(
                  onTap: _pickProof,
                  borderRadius: BorderRadius.circular(18),
                  child: Container(
                    width: double.infinity,
                    constraints: const BoxConstraints(minHeight: 84),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const PremiumUploadIcon(
                          color: Color(0xFF523593),
                          size: 22,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _proofName ?? 'Upload Bukti Pembayaran',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: SplashTypography.fontInter,
                            fontFamilyFallback:
                                SplashTypography.fontFallbackSans,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF523593),
                          ),
                        ),
                        Text(
                          _proofName != null
                              ? 'Ketuk untuk mengganti gambar'
                              : 'PNG atau JPG, maks. 5 MB',
                          style: const TextStyle(
                            fontFamily: SplashTypography.fontInter,
                            fontFamilyFallback:
                                SplashTypography.fontFallbackSans,
                            fontSize: 13,
                            height: 1.3,
                            color: Color(0xFF523593),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 6),
              Text(
                _error!,
                style: const TextStyle(
                  fontFamily: SplashTypography.fontInter,
                  fontFamilyFallback: SplashTypography.fontFallbackSans,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF9F2456),
                ),
              ),
            ],
            const SizedBox(height: 14),
            PremiumPrimaryButton(
              label: _isSubmitting ? 'Mengirim...' : 'Kirim Pesanan',
              onPressed: _isSubmitting ? null : _submit,
            ),
          ],
        ),
      ),
    );
  }
}

class PremiumSuccessScreen extends StatelessWidget {
  final MembershipRepository repository;
  final PremiumOrderModel order;

  const PremiumSuccessScreen({
    super.key,
    required this.repository,
    required this.order,
  });

  @override
  Widget build(BuildContext context) {
    return _PremiumFlowScaffold(
      child: Container(
        margin: const EdgeInsets.only(top: 32),
        padding: const EdgeInsets.fromLTRB(20, 32, 20, 28),
        decoration: BoxDecoration(
          color: SplashColors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: SplashColors.magenta, width: 2.5),
          boxShadow: const [
            BoxShadow(
              color: Color(0xFF123F57),
              offset: Offset(0, 5),
              blurRadius: 0,
            ),
          ],
        ),
        child: Column(
          children: [
            Container(
              width: 140,
              height: 140,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFFFFF0BD).withValues(alpha: 0.7),
              ),
              child: const Icon(
                Icons.star_rounded,
                size: 100,
                color: Color(0xFFFFB44E),
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'PESANAN BERHASIL!',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: SplashTypography.fontFredoka,
                fontFamilyFallback: SplashTypography.fontFallbackSans,
                fontSize: 32,
                height: 1.05,
                fontWeight: FontWeight.w700,
                color: Color(0xFF281940),
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Pesanan Premium berhasil dikirim dan sedang menunggu persetujuan Admin.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: SplashTypography.fontInter,
                fontFamilyFallback: SplashTypography.fontFallbackSans,
                fontSize: 13.5,
                height: 1.45,
                color: Color(0xFF4E4367),
              ),
            ),
            const SizedBox(height: 24),
            PremiumPrimaryButton(
              label: 'Lihat Status Pesanan',
              onPressed: () {
                Navigator.of(context).pushReplacement(
                  MaterialPageRoute<void>(
                    builder: (_) => PremiumStatusScreen(
                      repository: repository,
                      orderId: order.id,
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: () {
                Navigator.of(context).popUntil((route) => route.isFirst);
              },
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF47267C),
                side: const BorderSide(color: Color(0xFFDED0F7)),
                minimumSize: const Size.fromHeight(46),
                shape: const StadiumBorder(),
              ),
              child: const Text(
                'Kembali ke Profil',
                style: TextStyle(
                  fontFamily: SplashTypography.fontInter,
                  fontFamilyFallback: SplashTypography.fontFallbackSans,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class PremiumStatusScreen extends StatefulWidget {
  final MembershipRepository repository;
  final String? orderId;

  const PremiumStatusScreen({
    super.key,
    required this.repository,
    this.orderId,
  });

  @override
  State<PremiumStatusScreen> createState() => _PremiumStatusScreenState();
}

class _PremiumStatusScreenState extends State<PremiumStatusScreen> {
  bool _refreshing = false;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    if (_refreshing) return;
    setState(() => _refreshing = true);
    try {
      final id = widget.orderId;
      if (id != null && id.isNotEmpty) {
        await widget.repository.fetchOrderDetail(id);
      } else {
        await widget.repository.fetchOrders();
      }
      await widget.repository.refreshMembership();
    } catch (_) {
    } finally {
      if (mounted) {
        setState(() => _refreshing = false);
      }
    }
  }

  PremiumOrderModel? _resolveOrder() {
    final orders = widget.repository.orders;
    if (orders.isEmpty) return null;
    final id = widget.orderId;
    if (id != null && id.isNotEmpty) {
      for (final o in orders) {
        if (o.id == id) return o;
      }
    }
    return orders.first;
  }

  static String _formatRupiah(int amount) {
    if (amount <= 0) return 'Rp 0';
    final digits = amount.toString();
    final buffer = StringBuffer();
    for (int i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) {
        buffer.write('.');
      }
      buffer.write(digits[i]);
    }
    return 'Rp $buffer';
  }

  static String _formatDate(DateTime? dt) {
    if (dt == null) return '-';
    return '${dt.day.toString().padLeft(2, '0')}/'
        '${dt.month.toString().padLeft(2, '0')}/${dt.year}';
  }

  @override
  Widget build(BuildContext context) {
    return _PremiumFlowScaffold(
      title: 'Status Pesanan',
      child: ListenableBuilder(
        listenable: widget.repository,
        builder: (context, _) {
          final order = _resolveOrder();
          if (order == null) {
            return Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: SplashColors.white,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: SplashColors.magenta, width: 2.5),
              ),
              child: Column(
                children: [
                  if (_refreshing)
                    const CircularProgressIndicator()
                  else
                    const Text(
                      'Belum ada pesanan Premium.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: SplashTypography.fontInter,
                        fontSize: 14,
                        color: Color(0xFF4E4367),
                      ),
                    ),
                ],
              ),
            );
          }

          final bool approved = order.isApproved;
          final bool rejected = order.isRejected;
          final String dateStr = _formatDate(order.createdAt);

          final IconData statusIcon = approved
              ? Icons.check_rounded
              : (rejected ? Icons.close_rounded : Icons.schedule_rounded);
          final Color statusAccent = rejected
              ? const Color(0xFFB42318)
              : const Color(0xFF6237BE);
          final List<Color> statusCardGrad = rejected
              ? const [Color(0xFFFEE4E2), Color(0xFFFECDCA)]
              : const [Color(0xFFF5EFFF), Color(0xFFE7DBFB)];
          final String statusTitle = approved
              ? 'Pesanan Disetujui'
              : (rejected ? 'Pesanan Ditolak' : 'Menunggu Persetujuan');
          final String statusBody = approved
              ? 'Admin telah menyetujui pesananmu. Membership Premium kamu sudah aktif.'
              : (rejected
                    ? (order.rejectionReason != null &&
                              order.rejectionReason!.isNotEmpty
                          ? 'Alasan penolakan: ${order.rejectionReason}'
                          : 'Pesanan ditolak oleh Admin. Silakan buat pesanan baru dengan bukti pembayaran yang valid.')
                    : 'Pesananmu sedang diperiksa Admin. Premium belum aktif sampai pesanan disetujui.');

          return Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: SplashColors.white,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: SplashColors.magenta, width: 2.5),
              boxShadow: const [
                BoxShadow(
                  color: Color(0xFF123F57),
                  offset: Offset(0, 5),
                  blurRadius: 0,
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 20,
                  ),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: statusCardGrad,
                    ),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: rejected
                          ? const Color(0xFFFDA29B)
                          : const Color(0xFFE4D5FB),
                    ),
                  ),
                  child: Column(
                    children: [
                      Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          color: SplashColors.white,
                          shape: BoxShape.circle,
                          border: Border.all(color: statusAccent, width: 4),
                          boxShadow: [
                            BoxShadow(
                              color: rejected
                                  ? const Color(0xFFFDA29B)
                                  : const Color(0xFFC1A3EF),
                              offset: const Offset(0, 4),
                              blurRadius: 0,
                            ),
                          ],
                        ),
                        child: Icon(statusIcon, size: 36, color: statusAccent),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        statusTitle,
                        style: const TextStyle(
                          fontFamily: SplashTypography.fontFredoka,
                          fontFamilyFallback: SplashTypography.fontFallbackSans,
                          fontSize: 22,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF281940),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        statusBody,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontFamily: SplashTypography.fontInter,
                          fontFamilyFallback: SplashTypography.fontFallbackSans,
                          fontSize: 13,
                          height: 1.4,
                          color: Color(0xFF4E4367),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Expanded(
                      child: Text(
                        'Detail Pesanan',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: SplashTypography.fontFredoka,
                          fontFamilyFallback: SplashTypography.fontFallbackSans,
                          fontSize: 19,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF281940),
                        ),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: _refreshing ? null : _refresh,
                      icon: _refreshing
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.refresh_rounded, size: 17),
                      label: const Text('Perbarui'),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                _DetailRow(
                  label: 'Paket',
                  value:
                      '${order.planCode}${order.durationDays > 0 ? ' (${order.durationDays} hari)' : ''}',
                ),
                const Divider(height: 1, color: Color(0xFFEFE5F5)),
                _DetailRow(label: 'Tanggal Pesanan', value: dateStr),
                const Divider(height: 1, color: Color(0xFFEFE5F5)),
                _DetailRow(
                  label: 'Metode Pembayaran',
                  value: order.paymentMethod.label,
                ),
                const Divider(height: 1, color: Color(0xFFEFE5F5)),
                _DetailRow(label: 'Harga', value: _formatRupiah(order.amount)),
                const SizedBox(height: 20),
                OutlinedButton(
                  onPressed: () => _showDetailDialog(context, order, dateStr),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: const Color(0xFFF1EAFB),
                    foregroundColor: const Color(0xFF47267C),
                    side: const BorderSide(color: Color(0xFFDED0F7)),
                    minimumSize: const Size.fromHeight(46),
                    shape: const StadiumBorder(),
                  ),
                  child: const Text(
                    'Lihat Detail',
                    style: TextStyle(
                      fontFamily: SplashTypography.fontInter,
                      fontFamilyFallback: SplashTypography.fontFallbackSans,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (approved) ...[
                  const SizedBox(height: 12),
                  PremiumPrimaryButton(
                    label: 'Lihat Premium Aktif',
                    onPressed: () {
                      Navigator.of(context).pushReplacement(
                        MaterialPageRoute<void>(
                          builder: (_) => PremiumActiveScreen(
                            repository: widget.repository,
                          ),
                        ),
                      );
                    },
                  ),
                ],
                if (rejected) ...[
                  const SizedBox(height: 12),
                  PremiumPrimaryButton(
                    label: 'Buat Pesanan Baru',
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  void _showDetailDialog(
    BuildContext context,
    PremiumOrderModel order,
    String dateStr,
  ) {
    showDialog<void>(
      context: context,
      barrierColor: const Color(0xBF10122C),
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: SplashColors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: SplashColors.magenta, width: 2.5),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Detail Pesanan',
                style: TextStyle(
                  fontFamily: SplashTypography.fontFredoka,
                  fontFamilyFallback: SplashTypography.fontFallbackSans,
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF281940),
                ),
              ),
              const SizedBox(height: 12),
              if (order.orderCode.isNotEmpty)
                _DetailRow(label: 'Kode Pesanan', value: order.orderCode),
              _DetailRow(label: 'Paket', value: order.planCode),
              _DetailRow(label: 'Tanggal Pesanan', value: dateStr),
              _DetailRow(
                label: 'Metode Pembayaran',
                value: order.paymentMethod.label,
              ),
              _DetailRow(label: 'Harga', value: _formatRupiah(order.amount)),
              _DetailRow(label: 'Status', value: order.status.label),
              if (order.isRejected &&
                  order.rejectionReason != null &&
                  order.rejectionReason!.isNotEmpty)
                _DetailRow(
                  label: 'Alasan Penolakan',
                  value: order.rejectionReason!,
                ),
              const SizedBox(height: 14),
              OutlinedButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF47267C),
                  side: const BorderSide(color: Color(0xFFDED0F7)),
                  minimumSize: const Size.fromHeight(44),
                  shape: const StadiumBorder(),
                ),
                child: const Text('Tutup Detail'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _DetailRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontFamily: SplashTypography.fontInter,
                fontFamilyFallback: SplashTypography.fontFallbackSans,
                fontSize: 13.5,
                color: Color(0xFF4E4367),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontFamily: SplashTypography.fontInter,
                fontFamilyFallback: SplashTypography.fontFallbackSans,
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: Color(0xFF281940),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class PremiumActiveScreen extends StatelessWidget {
  final MembershipRepository repository;

  const PremiumActiveScreen({super.key, required this.repository});

  static const List<String> _benefits = [
    'Truth or Dare',
    'Template Eksklusif',
    'Bubble Story Eksklusif',
    'Request Lagu di NGL Public',
  ];

  static String _formatDate(DateTime? dt) {
    if (dt == null) return '-';
    return '${dt.day.toString().padLeft(2, '0')}/'
        '${dt.month.toString().padLeft(2, '0')}/${dt.year}';
  }

  @override
  Widget build(BuildContext context) {
    return _PremiumFlowScaffold(
      child: ListenableBuilder(
        listenable: repository,
        builder: (context, _) {
          final status = repository.membership;
          return Column(
            children: [
              SizedBox(
                height: 200,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: 180,
                      height: 180,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            const Color(0xFF77FFD8).withValues(alpha: 0.7),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                    Transform.rotate(
                      angle: -0.1,
                      child: const Icon(
                        Icons.workspace_premium_rounded,
                        size: 130,
                        color: Color(0xFFFFDA59),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
                decoration: BoxDecoration(
                  color: SplashColors.white,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: SplashColors.magenta, width: 2.5),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0xFF123F57),
                      offset: Offset(0, 5),
                      blurRadius: 0,
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    const Text(
                      'SELAMAT!',
                      style: TextStyle(
                        fontFamily: SplashTypography.fontFredoka,
                        fontFamilyFallback: SplashTypography.fontFallbackSans,
                        fontSize: 36,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF281940),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text.rich(
                      TextSpan(
                        text: 'Kamu sekarang adalah\n',
                        children: [
                          TextSpan(
                            text: 'Premium Member (${status.planName})!',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF281940),
                            ),
                          ),
                        ],
                      ),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontFamily: SplashTypography.fontInter,
                        fontFamilyFallback: SplashTypography.fontFallbackSans,
                        fontSize: 15,
                        color: Color(0xFF4E4367),
                      ),
                    ),
                    if (status.expiresAt != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Aktif hingga ${_formatDate(status.expiresAt)}'
                        '${status.remainingDays > 0 ? ' (${status.remainingDays} hari tersisa)' : ''}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontFamily: SplashTypography.fontInter,
                          fontFamilyFallback: SplashTypography.fontFallbackSans,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF6433B0),
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),
                    for (final benefit in _benefits)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 5),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 24,
                              height: 24,
                              decoration: const BoxDecoration(
                                color: Color(0xFF087D60),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.check_rounded,
                                size: 15,
                                color: SplashColors.white,
                              ),
                            ),
                            const SizedBox(width: 10),
                            SizedBox(
                              width: 200,
                              child: Text(
                                benefit,
                                style: const TextStyle(
                                  fontFamily: SplashTypography.fontInter,
                                  fontFamilyFallback:
                                      SplashTypography.fontFallbackSans,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF281940),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 24),
                    PremiumPrimaryButton(
                      label: 'Oke',
                      onPressed: () {
                        Navigator.of(context)
                            .popUntil((route) => route.isFirst);
                      },
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
