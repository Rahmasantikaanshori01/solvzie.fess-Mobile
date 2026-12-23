import 'package:flutter/material.dart';
import 'package:mobile/core/constants/colors.dart';
import 'package:mobile/core/constants/typography.dart';

/// "Tentang Aplikasi" screen from DesignMobileNew/src/App.tsx (AboutScreen).
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  static const List<(String, String)> _goals = [
    (
      'Menyediakan Media Komunikasi Anonim',
      'Memberikan ruang bagi pengguna untuk menerima pesan, pertanyaan, maupun ungkapan dari orang lain tanpa harus mengetahui identitas pengirim.',
    ),
    (
      'Mempermudah Interaksi Digital',
      'Menghadirkan sarana komunikasi yang praktis melalui halaman NGL pribadi dan tautan yang mudah dibagikan.',
    ),
    (
      'Mendorong Kebebasan Berekspresi',
      'Memberikan kesempatan kepada pengguna untuk menyampaikan pendapat, cerita, dan perasaan secara lebih terbuka.',
    ),
    (
      'Mengembangkan Pemanfaatan Teknologi',
      'Menerapkan teknologi pengembangan aplikasi mobile, backend, database, dan layanan notifikasi dalam sebuah produk digital yang terintegrasi.',
    ),
    (
      'Menghasilkan Aplikasi yang Mudah Digunakan',
      'Menghadirkan aplikasi dengan antarmuka yang modern, nyaman, dan mudah dipahami oleh berbagai kalangan pengguna.',
    ),
  ];

  static const List<(String, String)> _team = [
    ('JIHAN FAUZIAH', 'UI/UX DESIGNER'),
    ('JIBRIL IBNI JUBAIR', 'FRONTEND DEVELOPER'),
    ('RAHMA SANTIKA AL ANSHORI', 'BACKEND DEVELOPER'),
  ];

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final compositionWidth = screenWidth > 430.0 ? 430.0 : screenWidth;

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
                  child: CustomPaint(painter: _AboutGridPainter()),
                ),
                SafeArea(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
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
                                color: SplashColors.white,
                                width: 2,
                              ),
                            ),
                            child: const Icon(
                              Icons.arrow_back_rounded,
                              color: SplashColors.white,
                              size: 22,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Transform.rotate(
                          angle: -0.05,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF8C24A0),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: SplashColors.white,
                                width: 1.2,
                              ),
                            ),
                            child: const Text(
                              'TENTANG APLIKASI',
                              style: TextStyle(
                                fontFamily: SplashTypography.fontSpaceMono,
                                fontFamilyFallback:
                                    SplashTypography.fontFallbackMono,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: SplashColors.white,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'TENTANG\nSOLVZIE.FESS',
                          style: TextStyle(
                            fontFamily: SplashTypography.fontFredoka,
                            fontFamilyFallback:
                                SplashTypography.fontFallbackSans,
                            fontSize: 34,
                            height: 1.0,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF8DF0BC),
                            shadows: [
                              Shadow(
                                offset: Offset(0, 3),
                                color: Color(0xFF21765F),
                              ),
                              Shadow(
                                offset: Offset(0, 5),
                                color: Color(0xFF154454),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 22),
                        _AboutCard(
                          title: '1. Tentang Aplikasi',
                          children: const [
                            Text(
                              'Solvzie.fess merupakan aplikasi pesan anonim yang dirancang untuk memberikan ruang bagi pengguna dalam menyampaikan pesan, cerita, pertanyaan, maupun ungkapan kepada orang lain secara lebih bebas dan nyaman.',
                              style: _bodyStyle,
                            ),
                            SizedBox(height: 10),
                            Text(
                              'Melalui Solvzie.fess, pengguna dapat membuat halaman NGL pribadi dan membagikan tautannya kepada teman atau orang lain. Siapa pun yang memiliki tautan tersebut dapat mengirimkan pesan tanpa harus mencantumkan identitasnya.',
                              style: _bodyStyle,
                            ),
                            SizedBox(height: 10),
                            Text(
                              'Solvzie.fess hadir dengan tampilan yang modern, sederhana, dan mudah digunakan untuk memberikan pengalaman berkirim pesan anonim yang praktis dan menyenangkan.',
                              style: _bodyStyle,
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        _AboutCard(
                          title: '2. Tujuan Pengembangan',
                          children: [
                            const Text(
                              'Solvzie.fess dikembangkan sebagai bentuk pemanfaatan teknologi informasi untuk menghadirkan media komunikasi digital yang memberikan kebebasan kepada pengguna dalam menyampaikan pesan dan mengekspresikan diri.',
                              style: _bodyStyle,
                            ),
                            const SizedBox(height: 10),
                            const Text(
                              'Adapun tujuan pengembangan aplikasi ini adalah:',
                              style: _bodyStyle,
                            ),
                            const SizedBox(height: 12),
                            for (int i = 0; i < _goals.length; i++) ...[
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${i + 1}.',
                                    style: const TextStyle(
                                      fontFamily: SplashTypography.fontFredoka,
                                      fontFamilyFallback:
                                          SplashTypography.fontFallbackSans,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF6433B0),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          _goals[i].$1,
                                          style: const TextStyle(
                                            fontFamily:
                                                SplashTypography.fontFredoka,
                                            fontFamilyFallback: SplashTypography
                                                .fontFallbackSans,
                                            fontSize: 16,
                                            fontWeight: FontWeight.w600,
                                            color: SplashColors.ink,
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        Text(_goals[i].$2, style: _bodyStyle),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              if (i < _goals.length - 1)
                                const SizedBox(height: 12),
                            ],
                          ],
                        ),
                        const SizedBox(height: 16),
                        _AboutCard(
                          title: '3. Tim Pengembang',
                          children: [
                            const Text(
                              'Siswa SMKN 1 Cianjur\nJurusan Pengembangan Perangkat Lunak dan Gim (PPLG)\nKelas XII PPLG-RPL 2',
                              style: _bodyStyle,
                            ),
                            const SizedBox(height: 12),
                            for (final member in _team) ...[
                              Container(
                                width: double.infinity,
                                margin: const EdgeInsets.only(bottom: 8),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF5EDFF),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      member.$1,
                                      style: const TextStyle(
                                        fontFamily:
                                            SplashTypography.fontFredoka,
                                        fontFamilyFallback:
                                            SplashTypography.fontFallbackSans,
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        color: SplashColors.ink,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      member.$2,
                                      style: const TextStyle(
                                        fontFamily:
                                            SplashTypography.fontSpaceMono,
                                        fontFamilyFallback:
                                            SplashTypography.fontFallbackMono,
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFF5426A1),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 22),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.only(top: 16),
                          decoration: BoxDecoration(
                            border: Border(
                              top: BorderSide(
                                color:
                                    SplashColors.white.withValues(alpha: 0.55),
                              ),
                            ),
                          ),
                          child: const Text(
                            'Solvzie.fess — Express Yourself, Anonymously.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: SplashTypography.fontFredoka,
                              fontFamilyFallback:
                                  SplashTypography.fontFallbackSans,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: SplashColors.white,
                            ),
                          ),
                        ),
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

const TextStyle _bodyStyle = TextStyle(
  fontFamily: SplashTypography.fontInter,
  fontFamilyFallback: SplashTypography.fontFallbackSans,
  fontSize: 13.5,
  height: 1.5,
  color: Color(0xFF423456),
);

class _AboutCard extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const _AboutCard({
    required this.title,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: SplashColors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: SplashColors.magenta, width: 3),
        boxShadow: const [
          BoxShadow(
            color: Color(0xFF123F57),
            offset: Offset(0, 5),
            blurRadius: 0,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontFamily: SplashTypography.fontFredoka,
              fontFamilyFallback: SplashTypography.fontFallbackSans,
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: SplashColors.ink,
            ),
          ),
          const SizedBox(height: 10),
          ...children,
        ],
      ),
    );
  }
}

class _AboutGridPainter extends CustomPainter {
  const _AboutGridPainter();

  @override
  void paint(Canvas canvas, Size size) {
    const double cellSize = 24.0;
    final paint = Paint()
      ..color = const Color(0xFF2A7A94).withValues(alpha: 0.4)
      ..strokeWidth = 1.0;

    for (double x = 0; x <= size.width; x += cellSize) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y <= size.height; y += cellSize) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _AboutGridPainter oldDelegate) => false;
}
