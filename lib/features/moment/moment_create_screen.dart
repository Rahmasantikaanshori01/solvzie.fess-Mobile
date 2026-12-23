import 'package:flutter/material.dart';
import 'package:mobile/core/constants/colors.dart';
import 'package:mobile/core/constants/typography.dart';
import 'package:mobile/features/premium/screens/premium_screen.dart';

class MomentOccasion {
  final String name;
  final String defaultTitle;
  final String detail;
  final Color colorA;
  final Color colorB;
  final IconData icon;

  const MomentOccasion({
    required this.name,
    required this.defaultTitle,
    required this.detail,
    required this.colorA,
    required this.colorB,
    required this.icon,
  });
}

/// "KARTU MOMEN" creator & live 9:16 preview screen from DesignMobileNew/src/MomentCard.tsx.
class MomentCreateScreen extends StatefulWidget {
  const MomentCreateScreen({super.key});

  @override
  State<MomentCreateScreen> createState() => _MomentCreateScreenState();
}

class _MomentCreateScreenState extends State<MomentCreateScreen> {
  static const List<MomentOccasion> _occasions = [
    MomentOccasion(
      name: 'Ulang tahun',
      defaultTitle: 'Selamat ulang tahun!',
      detail: 'Tiup lilin dan kumpulkan doa baik.',
      colorA: Color(0xFFFFD166),
      colorB: Color(0xFFF9A8C4),
      icon: Icons.cake_rounded,
    ),
    MomentOccasion(
      name: 'Kelulusan',
      defaultTitle: 'Selamat lulus!',
      detail: 'Rayakan langkah besar berikutnya.',
      colorA: Color(0xFF9DDBFA),
      colorB: Color(0xFFFFD166),
      icon: Icons.school_rounded,
    ),
    MomentOccasion(
      name: 'Semangat ujian',
      defaultTitle: 'Semangat ujiannya!',
      detail: 'Kirim dorongan sebelum hari ujian.',
      colorA: Color(0xFFFFB57D),
      colorB: Color(0xFF91E8BE),
      icon: Icons.menu_book_rounded,
    ),
    MomentOccasion(
      name: 'Anniversary',
      defaultTitle: 'Selamat anniversary!',
      detail: 'Kenang hari istimewa bersama.',
      colorA: Color(0xFFF9A8C4),
      colorB: Color(0xFFCCB6FF),
      icon: Icons.favorite_rounded,
    ),
    MomentOccasion(
      name: 'Lebaran',
      defaultTitle: 'Selamat Lebaran!',
      detail: 'Sambut hari raya dengan ucapan hangat.',
      colorA: Color(0xFF91E8BE),
      colorB: Color(0xFFFFD166),
      icon: Icons.nightlight_round,
    ),
  ];

  int _selected = 0;
  final TextEditingController _recipientCtrl = TextEditingController();
  final TextEditingController _titleCtrl = TextEditingController();
  bool _reverseGradient = false;

  @override
  void dispose() {
    _recipientCtrl.dispose();
    _titleCtrl.dispose();
    super.dispose();
  }

  MomentOccasion get _occasion => _occasions[_selected];

  String get _displayTitle {
    final custom = _titleCtrl.text.trim();
    if (custom.isNotEmpty) return custom;
    final recipient = _recipientCtrl.text.trim();
    if (recipient.isNotEmpty) {
      final base = _occasion.defaultTitle;
      return '${base.substring(0, base.length - 1)}, $recipient!';
    }
    return _occasion.defaultTitle;
  }

  void _save() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: SplashColors.tealDark,
        content: Text(
          'Kartu Momen "${_occasion.name}" berhasil disiapkan (simulasi).',
          style: const TextStyle(color: SplashColors.white),
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final compositionWidth = screenWidth > 430.0 ? 430.0 : screenWidth;
    final gradColors = _reverseGradient
        ? [_occasion.colorB, _occasion.colorA]
        : [_occasion.colorA, _occasion.colorB];

    return Scaffold(
      backgroundColor: SplashColors.tealDeep,
      body: Center(
        child: SizedBox(
          width: compositionWidth,
          child: DecoratedBox(
            decoration: const BoxDecoration(color: SplashColors.teal),
            child: Stack(
              children: [
                const Positioned.fill(
                  child: CustomPaint(painter: PremiumGridPainter()),
                ),
                SafeArea(
                  child: Column(
                    children: [
                      Expanded(
                        child: SingleChildScrollView(
                          physics: const BouncingScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // Header
                              Row(
                                children: [
                                  InkWell(
                                    onTap: () => Navigator.of(context).pop(),
                                    borderRadius: BorderRadius.circular(999),
                                    child: Container(
                                      width: 44,
                                      height: 44,
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF154F65),
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: SplashColors.white
                                              .withValues(alpha: 0.8),
                                          width: 2,
                                        ),
                                      ),
                                      child: const Icon(
                                        Icons.arrow_back_rounded,
                                        color: SplashColors.white,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text.rich(
                                        TextSpan(
                                          children: [
                                            TextSpan(text: 'K'),
                                            TextSpan(
                                              text: 'A',
                                              style: TextStyle(
                                                color: Color(0xFFF9A8C4),
                                              ),
                                            ),
                                            TextSpan(text: 'RTU M'),
                                            TextSpan(
                                              text: 'O',
                                              style: TextStyle(
                                                color: Color(0xFFF9A8C4),
                                              ),
                                            ),
                                            TextSpan(text: 'MEN'),
                                          ],
                                        ),
                                        style: TextStyle(
                                          fontFamily:
                                              SplashTypography.fontFredoka,
                                          fontSize: 30,
                                          fontWeight: FontWeight.w700,
                                          color: Color(0xFF8DF0BC),
                                          shadows: [
                                            Shadow(
                                              offset: Offset(0, 2),
                                              color: Color(0xFF4CC38A),
                                            ),
                                            Shadow(
                                              offset: Offset(0, 4),
                                              color: Color(0xFF21765F),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Transform.rotate(
                                        angle: -0.05,
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFF8C24A0),
                                            borderRadius:
                                                BorderRadius.circular(999),
                                            border: Border.all(
                                              color: SplashColors.white,
                                            ),
                                          ),
                                          child: const Text(
                                            'PREMIUM',
                                            style: TextStyle(
                                              fontFamily: SplashTypography
                                                  .fontSpaceMono,
                                              fontSize: 10,
                                              fontWeight: FontWeight.w700,
                                              color: SplashColors.white,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              const SizedBox(height: 18),

                              // Occasion selector
                              SizedBox(
                                height: 42,
                                child: ListView.separated(
                                  scrollDirection: Axis.horizontal,
                                  itemCount: _occasions.length,
                                  separatorBuilder: (_, _) =>
                                      const SizedBox(width: 8),
                                  itemBuilder: (_, i) {
                                    final o = _occasions[i];
                                    final active = i == _selected;
                                    return ChoiceChip(
                                      label: Text(o.name),
                                      selected: active,
                                      onSelected: (_) =>
                                          setState(() => _selected = i),
                                      selectedColor: o.colorA,
                                      backgroundColor: SplashColors.white,
                                      labelStyle: const TextStyle(
                                        fontFamily:
                                            SplashTypography.fontFredoka,
                                        fontWeight: FontWeight.w600,
                                        color: SplashColors.ink,
                                      ),
                                    );
                                  },
                                ),
                              ),
                              const SizedBox(height: 16),

                              // Live 9:16 card preview with watermark
                              Center(
                                child: Container(
                                  width: 240,
                                  height: 360,
                                  padding: const EdgeInsets.fromLTRB(
                                    16,
                                    32,
                                    16,
                                    18,
                                  ),
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: gradColors,
                                    ),
                                    borderRadius: BorderRadius.circular(28),
                                    border: Border.all(
                                      color: SplashColors.white,
                                      width: 4,
                                    ),
                                    boxShadow: const [
                                      BoxShadow(
                                        color: Color(0xFF123F57),
                                        offset: Offset(0, 8),
                                        blurRadius: 0,
                                      ),
                                    ],
                                  ),
                                  child: Column(
                                    children: [
                                      Icon(
                                        _occasion.icon,
                                        size: 38,
                                        color: const Color(0xFF422457),
                                      ),
                                      const SizedBox(height: 10),
                                      Container(
                                        width: double.infinity,
                                        padding: const EdgeInsets.all(10),
                                        decoration: BoxDecoration(
                                          color: SplashColors.white
                                              .withValues(alpha: 0.9),
                                          borderRadius:
                                              BorderRadius.circular(16),
                                        ),
                                        child: Text(
                                          _displayTitle,
                                          textAlign: TextAlign.center,
                                          style: const TextStyle(
                                            fontFamily:
                                                SplashTypography.fontFredoka,
                                            fontSize: 20,
                                            fontWeight: FontWeight.w700,
                                            color: SplashColors.ink,
                                          ),
                                        ),
                                      ),
                                      const Spacer(),
                                      Container(
                                        width: double.infinity,
                                        padding: const EdgeInsets.all(12),
                                        decoration: BoxDecoration(
                                          color: _occasion.colorB
                                              .withValues(alpha: 0.94),
                                          borderRadius:
                                              BorderRadius.circular(16),
                                          border: Border.all(
                                            color: SplashColors.white,
                                          ),
                                        ),
                                        child: const Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'Dari: Anonim',
                                              style: TextStyle(
                                                fontFamily: SplashTypography
                                                    .fontSpaceMono,
                                                fontSize: 12,
                                                fontWeight: FontWeight.w700,
                                                color: SplashColors.ink,
                                              ),
                                            ),
                                            SizedBox(height: 4),
                                            Text(
                                              'Semoga semua mimpimu tercapai tahun ini!',
                                              style: TextStyle(
                                                fontFamily:
                                                    SplashTypography.fontInter,
                                                fontSize: 12.5,
                                                color: SplashColors.ink,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const Spacer(),
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          ClipOval(
                                            child: Image.asset(
                                              'assets/Solvzie.fess.jpeg',
                                              width: 24,
                                              height: 24,
                                              fit: BoxFit.cover,
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          const Text(
                                            'solvzie.fess',
                                            style: TextStyle(
                                              fontFamily:
                                                  SplashTypography.fontFredoka,
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w700,
                                              color: SplashColors.white,
                                              shadows: [
                                                Shadow(
                                                  offset: Offset(0, 1),
                                                  blurRadius: 3,
                                                  color: Color(0xFF281940),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),

                              // Form card
                              Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: SplashColors.white,
                                  borderRadius: BorderRadius.circular(24),
                                  border: Border.all(
                                    color: SplashColors.magenta,
                                    width: 3,
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    TextField(
                                      controller: _recipientCtrl,
                                      onChanged: (_) => setState(() {}),
                                      decoration: InputDecoration(
                                        labelText: 'Nama penerima',
                                        hintText: 'contoh: Rahma',
                                        filled: true,
                                        fillColor: const Color(0xFFFBF8FF),
                                        border: OutlineInputBorder(
                                          borderRadius:
                                              BorderRadius.circular(16),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    TextField(
                                      controller: _titleCtrl,
                                      onChanged: (_) => setState(() {}),
                                      decoration: InputDecoration(
                                        labelText: 'Judul kartu (opsional)',
                                        hintText: _occasion.defaultTitle,
                                        filled: true,
                                        fillColor: const Color(0xFFFBF8FF),
                                        border: OutlineInputBorder(
                                          borderRadius:
                                              BorderRadius.circular(16),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    SwitchListTile(
                                      contentPadding: EdgeInsets.zero,
                                      title: const Text(
                                        'Balik arah gradasi',
                                        style: TextStyle(
                                          fontFamily:
                                              SplashTypography.fontFredoka,
                                          fontSize: 15,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      value: _reverseGradient,
                                      onChanged: (v) =>
                                          setState(() => _reverseGradient = v),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                        decoration: const BoxDecoration(
                          color: Color(0xFF154F65),
                          border: Border(
                            top: BorderSide(color: Color(0xFF63A0B3)),
                          ),
                        ),
                        child: PremiumPrimaryButton(
                          label: 'Simpan Kartu Momen',
                          onPressed: _save,
                        ),
                      ),
                    ],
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
