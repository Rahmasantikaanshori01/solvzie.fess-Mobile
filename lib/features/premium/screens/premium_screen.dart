import 'package:flutter/material.dart';
import 'package:mobile/core/constants/typography.dart';
import 'package:mobile/features/premium/models/membership_models.dart';
import 'package:mobile/features/premium/repository/membership_repository.dart';
import 'package:mobile/features/premium/screens/premium_flow_screens.dart';
import 'package:mobile/features/premium/state/premium_controller.dart';
import 'package:mobile/features/premium/widgets/premium_artwork.dart';
import 'package:mobile/features/splash/widgets/fish_painter.dart';

/// Pixel-faithful reproduction of the Premium Pricing screen backed by
/// [MembershipRepository] (`GET /api/v1/membership/plans`, `/membership`, `/premium-orders`).
class PremiumScreen extends StatefulWidget {
  final MembershipRepository? membershipRepository;

  const PremiumScreen({super.key, this.membershipRepository});

  @override
  State<PremiumScreen> createState() => _PremiumScreenState();
}

class _PremiumScreenState extends State<PremiumScreen> {
  static const Color _bgTeal = Color(0xFF1B5F78);
  static const Color _outerTeal = Color(0xFF0E4659);
  static const Color _ink = Color(0xFF281940);
  static const Color _muted = Color(0xFF53436A);
  static const Color _magenta = Color(0xFFD946EF);
  static const Color _cardShadow = Color(0xFF123F57);

  static const List<_PremiumFeatureItem> _features = [
    _PremiumFeatureItem(
      title: 'Template Eksklusif',
      description:
          'Koleksi latar tambahan: polkadot, garis, bintang, dan lainnya.',
      glyph: PremiumGlyph.image,
      bg: Color(0xFFD3F7E6),
      fg: Color(0xFF136047),
    ),
    _PremiumFeatureItem(
      title: 'Truth or Dare',
      description: 'Tantangan jujur atau berani bareng temanmu, cukup satu HP.',
      glyph: PremiumGlyph.dice,
      bg: Color(0xFFE9DFFF),
      fg: Color(0xFF5426A1),
    ),
    _PremiumFeatureItem(
      title: 'Kartu Momen',
      description: 'Bikin kartu ulang tahun atau momen spesial, teman tinggal kirim ucapan.',
      glyph: PremiumGlyph.gift,
      bg: Color(0xFFFBE0ED),
      fg: Color(0xFF8A2C58),
    ),
    _PremiumFeatureItem(
      title: 'Tebak Kata',
      description: 'Tebak kata sambil miringkan HP, seru dimainkan bareng.',
      glyph: PremiumGlyph.bulb,
      bg: Color(0xFFFFF1C8),
      fg: Color(0xFF6E3E11),
    ),
    _PremiumFeatureItem(
      title: 'Request Lagu',
      description: 'Pengirim bisa request lagu yang terputar beberapa detik di pesannya.',
      glyph: PremiumGlyph.music,
      bg: Color(0xFFFFE5CB),
      fg: Color(0xFF873F15),
    ),
  ];

  final PremiumSelectionController _selection = PremiumSelectionController();

  MembershipRepository get _repo =>
      widget.membershipRepository ?? MockMembershipRepository.instance;

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  @override
  void dispose() {
    _selection.dispose();
    super.dispose();
  }

  Future<void> _loadInitialData() async {
    try {
      await Future.wait([
        _repo.fetchPlans().catchError((_) => _repo.plans),
        _repo.refreshMembership(),
        _repo.fetchOrders(),
      ]);
    } catch (_) {}
  }

  List<MembershipPlanModel> _orderedPlans(List<MembershipPlanModel> source) {
    final list = source.isNotEmpty ? source : kDefaultMembershipPlans;
    MembershipPlanModel findOrFallback(
      String code,
      MembershipPlanModel fallback,
    ) {
      for (final p in list) {
        if (p.code.toUpperCase() == code) return p;
      }
      return fallback;
    }

    return [
      findOrFallback('FREE', kDefaultMembershipPlans[0]),
      findOrFallback('WEEK', kDefaultMembershipPlans[1]),
      findOrFallback('MONTH', kDefaultMembershipPlans[2]),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final repo = _repo;
    final screenWidth = MediaQuery.sizeOf(context).width;
    final compositionWidth = screenWidth > 430.0 ? 430.0 : screenWidth;
    final bool isNarrow = compositionWidth < 380.0;
    final double titleFontSize = (compositionWidth * 0.118).clamp(35.0, 48.0);
    final double heroHeadingSize = (compositionWidth * 0.075).clamp(23.0, 31.0);

    return Scaffold(
      backgroundColor: _outerTeal,
      body: Center(
        child: SizedBox(
          width: compositionWidth,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: _bgTeal,
              boxShadow: screenWidth > 430.0
                  ? const [BoxShadow(color: Color(0xFF082D3D), blurRadius: 60)]
                  : null,
            ),
            child: Stack(
              children: [
                // 24x24 grid background matching DesignMobileNew (#2a7a9466)
                const Positioned.fill(
                  child: CustomPaint(painter: PremiumGridPainter()),
                ),
                // Main layout: scrollable body + sticky bottom footer
                ListenableBuilder(
                  listenable: Listenable.merge([repo, _selection]),
                  builder: (context, _) {
                    final plans = _orderedPlans(repo.plans);
                    final pendingOrder = repo.pendingOrder;
                    final latestOrder = repo.orders.isNotEmpty
                        ? repo.orders.first
                        : null;
                    final selectedPlan = _selection.resolveSelectedPlan(plans);
                    final bool isUsingFree = !repo.membership.isActivePremium;

                    return Column(
                      children: [
                        Expanded(
                          child: SafeArea(
                            bottom: false,
                            child: SingleChildScrollView(
                              physics: const BouncingScrollPhysics(),
                              padding: const EdgeInsets.fromLTRB(
                                16,
                                14,
                                16,
                                16,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  // 1. Header: Back | solvzie.fess / PREMIUM / PAKET | Close
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.center,
                                    children: [
                                      _RoundHeaderButton(
                                        icon: Icons.chevron_left_rounded,
                                        iconSize: 28,
                                        tooltip: 'Kembali',
                                        onTap: () =>
                                            Navigator.of(context).pop(),
                                      ),
                                      Expanded(
                                        child: Padding(
                                          padding: const EdgeInsets.only(
                                            bottom: 8,
                                            left: 4,
                                            right: 4,
                                          ),
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              const Text.rich(
                                                TextSpan(
                                                  children: [
                                                    TextSpan(text: 'solvzie'),
                                                    TextSpan(
                                                      text: '.',
                                                      style: TextStyle(
                                                        color: Color(
                                                          0xFFF9A8C4,
                                                        ),
                                                      ),
                                                    ),
                                                    TextSpan(text: 'fess'),
                                                  ],
                                                ),
                                                style: TextStyle(
                                                  fontFamily: SplashTypography
                                                      .fontFredoka,
                                                  fontFamilyFallback:
                                                      SplashTypography
                                                          .fontFallbackSans,
                                                  fontSize: 16,
                                                  height: 1.0,
                                                  fontWeight: FontWeight.w600,
                                                  letterSpacing: 0.4,
                                                  color: Colors.white,
                                                ),
                                              ),
                                              const SizedBox(height: 2),
                                              Transform.rotate(
                                                angle: -2.0 * 3.14159265 / 180,
                                                child: Text(
                                                  'PREMIUM',
                                                  maxLines: 1,
                                                  style: TextStyle(
                                                    fontFamily: SplashTypography
                                                        .fontFredoka,
                                                    fontFamilyFallback:
                                                        SplashTypography
                                                            .fontFallbackSans,
                                                    fontSize: titleFontSize,
                                                    height: 1.0,
                                                    fontWeight: FontWeight.w700,
                                                    letterSpacing:
                                                        -titleFontSize * 0.045,
                                                    color: const Color(
                                                      0xFF8DF0BC,
                                                    ),
                                                    shadows: const [
                                                      Shadow(
                                                        offset: Offset(0, 1),
                                                        color: Color(
                                                          0xFF4CC38A,
                                                        ),
                                                      ),
                                                      Shadow(
                                                        offset: Offset(0, 2),
                                                        color: Color(
                                                          0xFF4CC38A,
                                                        ),
                                                      ),
                                                      Shadow(
                                                        offset: Offset(0, 4),
                                                        color: Color(
                                                          0xFF21765F,
                                                        ),
                                                      ),
                                                      Shadow(
                                                        offset: Offset(0, 6),
                                                        color: Color(
                                                          0xFF154454,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                              Transform.translate(
                                                offset: const Offset(48, -2),
                                                child: Transform.rotate(
                                                  angle:
                                                      -3.0 * 3.14159265 / 180,
                                                  child: Container(
                                                    padding:
                                                        const EdgeInsets.symmetric(
                                                          horizontal: 12,
                                                          vertical: 2,
                                                        ),
                                                    decoration: BoxDecoration(
                                                      color: const Color(
                                                        0xFF8C24A0,
                                                      ),
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            999,
                                                          ),
                                                      border: Border.all(
                                                        color: Colors.white,
                                                        width: 1.5,
                                                      ),
                                                      boxShadow: const [
                                                        BoxShadow(
                                                          color: Color(
                                                            0xFF52206E,
                                                          ),
                                                          offset: Offset(0, 2),
                                                          blurRadius: 0,
                                                        ),
                                                      ],
                                                    ),
                                                    child: const Text(
                                                      'PAKET',
                                                      style: TextStyle(
                                                        fontFamily:
                                                            SplashTypography
                                                                .fontFredoka,
                                                        fontFamilyFallback:
                                                            SplashTypography
                                                                .fontFallbackSans,
                                                        fontSize: 12,
                                                        height: 1.0,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                        letterSpacing: 0.7,
                                                        color: Colors.white,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                      _RoundHeaderButton(
                                        icon: Icons.close_rounded,
                                        iconSize: 20,
                                        tooltip: 'Tutup Premium',
                                        onTap: () =>
                                            Navigator.of(context).pop(),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 16),

                                  // 2. Hero Banner ("FITUR SERU") with exact Figma 3D SVG art
                                  Container(
                                    clipBehavior: Clip.hardEdge,
                                    decoration: BoxDecoration(
                                      gradient: const LinearGradient(
                                        begin: Alignment(-0.9, -0.4),
                                        end: Alignment(0.9, 0.4),
                                        stops: [0.40, 1.0],
                                        colors: [
                                          Color(0xFFFFFFFF),
                                          Color(0xFFEEE0FF),
                                        ],
                                      ),
                                      borderRadius: BorderRadius.circular(24),
                                      border: Border.all(
                                        color: _magenta,
                                        width: 3,
                                      ),
                                      boxShadow: const [
                                        BoxShadow(
                                          color: _cardShadow,
                                          offset: Offset(0, 5),
                                          blurRadius: 0,
                                        ),
                                      ],
                                    ),
                                    child: Stack(
                                      children: [
                                        const Positioned(
                                          top: 0,
                                          bottom: 0,
                                          right: 0,
                                          width: 126,
                                          child: PremiumHeroArt(),
                                        ),
                                        Padding(
                                          padding: EdgeInsets.fromLTRB(
                                            14,
                                            14,
                                            compositionWidth * 0.35,
                                            14,
                                          ),
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Transform.rotate(
                                                angle: -3.0 * 3.14159265 / 180,
                                                child: Container(
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                        horizontal: 10,
                                                        vertical: 4,
                                                      ),
                                                  decoration: BoxDecoration(
                                                    color: const Color(
                                                      0xFF6433B0,
                                                    ),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          999,
                                                        ),
                                                    border: Border.all(
                                                      color: Colors.white,
                                                    ),
                                                    boxShadow: const [
                                                      BoxShadow(
                                                        color: Color(
                                                          0xFFC2A2ED,
                                                        ),
                                                        offset: Offset(0, 2),
                                                        blurRadius: 0,
                                                      ),
                                                    ],
                                                  ),
                                                  child: const Text(
                                                    'FITUR SERU',
                                                    style: TextStyle(
                                                      fontFamily:
                                                          SplashTypography
                                                              .fontFredoka,
                                                      fontFamilyFallback:
                                                          SplashTypography
                                                              .fontFallbackSans,
                                                      fontSize: 12,
                                                      height: 1.0,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      letterSpacing: 0.7,
                                                      color: Colors.white,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(height: 6),
                                              Text(
                                                'Buka fitur seru!',
                                                style: TextStyle(
                                                  fontFamily: SplashTypography
                                                      .fontFredoka,
                                                  fontFamilyFallback:
                                                      SplashTypography
                                                          .fontFallbackSans,
                                                  fontSize: heroHeadingSize,
                                                  height: 1.0,
                                                  fontWeight: FontWeight.w700,
                                                  letterSpacing: -0.4,
                                                  color: _ink,
                                                ),
                                              ),
                                              const SizedBox(height: 6),
                                              const Text(
                                                'Lebih dari sekadar menfess.',
                                                style: TextStyle(
                                                  fontFamily: SplashTypography
                                                      .fontInter,
                                                  fontFamilyFallback:
                                                      SplashTypography
                                                          .fontFallbackSans,
                                                  fontSize: 14,
                                                  height: 1.35,
                                                  fontWeight: FontWeight.w500,
                                                  color: _muted,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 14),

                                  // 3. Features Card (5 benefits with exact line-art glyphs)
                                  Container(
                                    padding: const EdgeInsets.fromLTRB(
                                      14,
                                      10,
                                      14,
                                      4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(24),
                                      border: Border.all(
                                        color: _magenta,
                                        width: 3,
                                      ),
                                      boxShadow: const [
                                        BoxShadow(
                                          color: _cardShadow,
                                          offset: Offset(0, 5),
                                          blurRadius: 0,
                                        ),
                                      ],
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Container(
                                              width: 24,
                                              height: 24,
                                              decoration: const BoxDecoration(
                                                color: Color(0xFFFFF1C8),
                                                shape: BoxShape.circle,
                                              ),
                                              alignment: Alignment.center,
                                              child: const PremiumFeatureGlyph(
                                                glyph: PremiumGlyph.sparkle,
                                                color: Color(0xFF6E3E11),
                                                size: 15,
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            const Expanded(
                                              child: Text(
                                                'Fitur Premium',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  fontFamily: SplashTypography
                                                      .fontFredoka,
                                                  fontFamilyFallback:
                                                      SplashTypography
                                                          .fontFallbackSans,
                                                  fontSize: 22,
                                                  height: 1.0,
                                                  fontWeight: FontWeight.w600,
                                                  color: _ink,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        for (
                                          int i = 0;
                                          i < _features.length;
                                          i++
                                        ) ...[
                                          Padding(
                                            padding: const EdgeInsets.symmetric(
                                              vertical: 6,
                                            ),
                                            child: Row(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.center,
                                              children: [
                                                Container(
                                                  width: 36,
                                                  height: 36,
                                                  decoration: BoxDecoration(
                                                    color: _features[i].bg,
                                                    shape: BoxShape.circle,
                                                    border: Border(
                                                      bottom: BorderSide(
                                                        color:
                                                            const Color(
                                                              0xFF26124F,
                                                            ).withValues(
                                                              alpha: 0.09,
                                                            ),
                                                        width: 2,
                                                      ),
                                                    ),
                                                  ),
                                                  alignment: Alignment.center,
                                                  child: PremiumFeatureGlyph(
                                                    glyph: _features[i].glyph,
                                                    color: _features[i].fg,
                                                    size: 21,
                                                  ),
                                                ),
                                                const SizedBox(width: 10),
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      Text(
                                                        _features[i].title,
                                                        style: const TextStyle(
                                                          fontFamily:
                                                              SplashTypography
                                                                  .fontFredoka,
                                                          fontFamilyFallback:
                                                              SplashTypography
                                                                  .fontFallbackSans,
                                                          fontSize: 18,
                                                          height: 1.08,
                                                          fontWeight:
                                                              FontWeight.w600,
                                                          color: _ink,
                                                        ),
                                                      ),
                                                      const SizedBox(height: 2),
                                                      Text(
                                                        _features[i]
                                                            .description,
                                                        style: TextStyle(
                                                          fontFamily:
                                                              SplashTypography
                                                                  .fontInter,
                                                          fontFamilyFallback:
                                                              SplashTypography
                                                                  .fontFallbackSans,
                                                          fontSize: isNarrow
                                                              ? 13
                                                              : 14,
                                                          height: 1.25,
                                                          color: _muted,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          if (i < _features.length - 1)
                                            const Divider(
                                              height: 1,
                                              color: Color(0xFFEDDFF5),
                                            ),
                                        ],
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 12),

                                  // 4. Plan selection heading + Fish ornament
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      const Flexible(
                                        child: Text(
                                          'Pilih paketmu',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontFamily:
                                                SplashTypography.fontFredoka,
                                            fontFamilyFallback: SplashTypography
                                                .fontFallbackSans,
                                            fontSize: 23,
                                            height: 1.0,
                                            fontWeight: FontWeight.w600,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Transform.rotate(
                                        angle: -8.0 * 3.14159265 / 180,
                                        child: Container(
                                          decoration: const BoxDecoration(
                                            boxShadow: [
                                              BoxShadow(
                                                color: Color(0x55103C50),
                                                offset: Offset(0, 2),
                                                blurRadius: 0,
                                              ),
                                            ],
                                          ),
                                          child: const SizedBox(
                                            width: 48,
                                            height: 28,
                                            child: CustomPaint(
                                              painter: FishPainter(),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 14),

                                  // 5. Three plan cards (FREE / WEEK / MONTH)
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      for (
                                        int i = 0;
                                        i < plans.length;
                                        i++
                                      ) ...[
                                        Expanded(
                                          child: _PlanCard(
                                            plan: plans[i],
                                            selected:
                                                plans[i].isPurchasable &&
                                                selectedPlan.code ==
                                                    plans[i].code,
                                            isCurrentFree:
                                                plans[i].isFree && isUsingFree,
                                            disabled:
                                                !plans[i].isPurchasable ||
                                                pendingOrder != null,
                                            onTap: () => _selection
                                                .selectPlanCode(plans[i].code),
                                          ),
                                        ),
                                        if (i < plans.length - 1)
                                          const SizedBox(width: 8),
                                      ],
                                    ],
                                  ),

                                  if (latestOrder != null &&
                                      pendingOrder == null) ...[
                                    const SizedBox(height: 12),
                                    Align(
                                      alignment: Alignment.center,
                                      child: TextButton.icon(
                                        onPressed: () {
                                          Navigator.of(context).push(
                                            MaterialPageRoute<void>(
                                              builder: (_) =>
                                                  PremiumStatusScreen(
                                                    repository: repo,
                                                    orderId: latestOrder.id,
                                                  ),
                                            ),
                                          );
                                        },
                                        icon: const Icon(
                                          Icons.receipt_long_rounded,
                                          size: 16,
                                          color: Color(0xFF8DF0BC),
                                        ),
                                        label: const Text(
                                          'Lihat Status Pesanan Terakhir',
                                          style: TextStyle(
                                            fontFamily:
                                                SplashTypography.fontInter,
                                            fontFamilyFallback: SplashTypography
                                                .fontFallbackSans,
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600,
                                            color: Color(0xFF8DF0BC),
                                            decoration:
                                                TextDecoration.underline,
                                            decorationColor: Color(0xFF8DF0BC),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ),

                        // 6. Sticky bottom footer
                        Container(
                          padding: EdgeInsets.fromLTRB(
                            16,
                            12,
                            16,
                            18 + MediaQuery.paddingOf(context).bottom,
                          ),
                          decoration: const BoxDecoration(
                            color: Color(0xFF154F65),
                            border: Border(
                              top: BorderSide(color: Color(0xFF63A0B3)),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Color(0x600E3A4B),
                                offset: Offset(0, -6),
                                blurRadius: 20,
                              ),
                            ],
                          ),
                          child: PremiumPrimaryButton(
                            label: pendingOrder != null
                                ? 'Status Pesanan'
                                : 'Lanjutkan',
                            trailingIcon: Icons.chevron_right_rounded,
                            onPressed: () {
                              if (pendingOrder != null) {
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => PremiumStatusScreen(
                                      repository: repo,
                                      orderId: pendingOrder.id,
                                    ),
                                  ),
                                );
                              } else {
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => PremiumCheckoutScreen(
                                      repository: repo,
                                      plan: selectedPlan,
                                    ),
                                  ),
                                );
                              }
                            },
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PremiumFeatureItem {
  final String title;
  final String description;
  final PremiumGlyph glyph;
  final Color bg;
  final Color fg;

  const _PremiumFeatureItem({
    required this.title,
    required this.description,
    required this.glyph,
    required this.bg,
    required this.fg,
  });
}

class _RoundHeaderButton extends StatelessWidget {
  final IconData icon;
  final double iconSize;
  final String tooltip;
  final VoidCallback onTap;

  const _RoundHeaderButton({
    required this.icon,
    required this.iconSize,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: const Color(0xFF144C60),
        shape: const CircleBorder(),
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white.withValues(alpha: 0.65)),
              boxShadow: const [
                BoxShadow(
                  color: Color(0xFF103C50),
                  offset: Offset(0, 3),
                  blurRadius: 0,
                ),
              ],
            ),
            child: Icon(icon, color: Colors.white, size: iconSize),
          ),
        ),
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  final MembershipPlanModel plan;
  final bool selected;
  final bool isCurrentFree;
  final bool disabled;
  final VoidCallback onTap;

  const _PlanCard({
    required this.plan,
    required this.selected,
    required this.isCurrentFree,
    required this.disabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bool isFree = plan.isFree;
    final bool isMonth = plan.code.toUpperCase() == 'MONTH';
    final Color cardColor = isMonth
        ? const Color(0xFFF0EAFF)
        : const Color(0xFFFFFFFF);
    final Color borderColor = isFree
        ? (isCurrentFree ? const Color(0xFF38BD83) : const Color(0xFFC4B5DF))
        : (selected ? const Color(0xFF7C5CFC) : const Color(0xFFD946EF));

    final String durationText = plan.durationDays > 0
        ? '${plan.durationDays} hari'
        : 'Gratis';

    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.topCenter,
      children: [
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: borderColor, width: 3),
            boxShadow: const [
              BoxShadow(
                color: Color(0xFF123F57),
                offset: Offset(0, 4),
                blurRadius: 0,
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(15),
            child: InkWell(
              onTap: disabled ? null : onTap,
              borderRadius: BorderRadius.circular(15),
              child: Container(
                width: double.infinity,
                constraints: const BoxConstraints(minHeight: 94),
                padding: const EdgeInsets.fromLTRB(5, 10, 5, 8),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (isFree)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: isCurrentFree
                              ? const Color(0xFFD3F7E6)
                              : const Color(0xFFF3EEFA),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          isCurrentFree ? 'Sedang Digunakan' : 'Gratis',
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: SplashTypography.fontInter,
                            fontFamilyFallback:
                                SplashTypography.fontFallbackSans,
                            fontSize: 9.5,
                            height: 1.1,
                            fontWeight: FontWeight.w700,
                            color: isCurrentFree
                                ? const Color(0xFF136047)
                                : const Color(0xFF53436A),
                          ),
                        ),
                      )
                    else
                      Container(
                        width: 17,
                        height: 17,
                        decoration: BoxDecoration(
                          color: selected
                              ? const Color(0xFF6036C3)
                              : Colors.transparent,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: selected
                                ? const Color(0xFF6036C3)
                                : const Color(0xFF917DB2),
                          ),
                        ),
                        child: selected
                            ? const Icon(
                                Icons.check_rounded,
                                size: 12,
                                color: Colors.white,
                              )
                            : null,
                      ),
                    const SizedBox(height: 4),
                    Text(
                      plan.code,
                      style: const TextStyle(
                        fontFamily: SplashTypography.fontInter,
                        fontFamilyFallback: SplashTypography.fontFallbackSans,
                        fontSize: 13.5,
                        height: 1.0,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF281940),
                      ),
                    ),
                    const SizedBox(height: 4),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        plan.formattedPrice,
                        maxLines: 1,
                        style: const TextStyle(
                          fontFamily: SplashTypography.fontFredoka,
                          fontFamilyFallback: SplashTypography.fontFallbackSans,
                          fontSize: 20,
                          height: 1.0,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF281940),
                        ),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      durationText,
                      style: const TextStyle(
                        fontFamily: SplashTypography.fontInter,
                        fontFamilyFallback: SplashTypography.fontFallbackSans,
                        fontSize: 11,
                        height: 1.1,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF53436A),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (isMonth)
          Positioned(
            top: -10,
            child: Transform.rotate(
              angle: -3.0 * 3.14159265 / 180,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 6,
                  vertical: 2.5,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF8C24A0),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: Colors.white),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0xFF52206E),
                      offset: Offset(0, 2),
                      blurRadius: 0,
                    ),
                  ],
                ),
                child: const Text(
                  'PALING HEMAT',
                  style: TextStyle(
                    fontFamily: SplashTypography.fontFredoka,
                    fontFamilyFallback: SplashTypography.fontFallbackSans,
                    fontSize: 10.5,
                    height: 1.0,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class PremiumPrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? trailingIcon;

  const PremiumPrimaryButton({
    super.key,
    required this.label,
    this.onPressed,
    this.trailingIcon,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment(-0.9, -0.35),
            end: Alignment(0.9, 0.35),
            colors: [Color(0xFF733AD2), Color(0xFF345DBD)],
          ),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: Colors.white, width: 2),
          boxShadow: const [
            BoxShadow(
              color: Color(0xFF302873),
              offset: Offset(0, 4),
              blurRadius: 0,
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onPressed,
            borderRadius: BorderRadius.circular(999),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontFamily: SplashTypography.fontFredoka,
                    fontFamilyFallback: SplashTypography.fontFallbackSans,
                    fontSize: 20,
                    height: 1.0,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                if (trailingIcon != null)
                  Positioned(
                    right: 16,
                    child: Icon(trailingIcon, color: Colors.white, size: 26),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class PremiumGridPainter extends CustomPainter {
  const PremiumGridPainter();

  @override
  void paint(Canvas canvas, Size size) {
    const double cellSize = 24.0;
    final paint = Paint()
      ..color = const Color(0x662A7A94)
      ..strokeWidth = 1.0;

    for (double x = 0; x <= size.width; x += cellSize) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y <= size.height; y += cellSize) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant PremiumGridPainter oldDelegate) => false;
}
