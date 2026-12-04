import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../widgets/animated_press_button.dart';
import 'main_shell.dart';

/// Halaman pembuka (onboarding) yang tampil setelah splash.
/// Menjelaskan tiga kemampuan utama DragonCare sebelum masuk ke aplikasi.
class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({super.key});

  static const _cream = Color(0xFFFDFAF3);

  void _start(BuildContext context) {
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 400),
        pageBuilder: (_, _, _) => const MainShell(),
        transitionsBuilder: (_, anim, _, child) =>
            FadeTransition(opacity: anim, child: child),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _cream,
      body: Stack(
        children: [
          // Hiasan gelombang buah naga menempel di dasar layar. Aset bagian
          // atas transparan sehingga menyatu dengan latar krem halaman.
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: IgnorePointer(
              child: Image.asset(
                'assets/images/onboarding_bottom.png',
                width: double.infinity,
                fit: BoxFit.fitWidth,
                alignment: Alignment.bottomCenter,
              ),
            ),
          ),
          SafeArea(
            bottom: false,
            child: LayoutBuilder(
              builder: (context, constraints) {
                // Tinggi ilustrasi mengikuti layar, dibatasi agar tidak
                // memakan seluruh ruang pada layar pendek.
                final heroHeight = (constraints.maxHeight * 0.40).clamp(
                  210.0,
                  380.0,
                );
                // Aset gelombang berasio 1400x468.
                final waveHeight =
                    constraints.maxWidth.clamp(0.0, 480.0) * 468 / 1400;

                return SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: constraints.maxHeight,
                        maxWidth: 480,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              SizedBox(
                                height: heroHeight,
                                child: Image.asset(
                                  'assets/images/onboarding_hero.png',
                                  fit: BoxFit.contain,
                                  alignment: Alignment.bottomCenter,
                                ),
                              ),

                              // Kartu fitur sedikit menumpuk ke ilustrasi seperti
                              // pada acuan desain.
                              Transform.translate(
                                offset: const Offset(0, -26),
                                child: const Padding(
                                  padding: EdgeInsets.symmetric(horizontal: 18),
                                  child: SizedBox(
                                    height: 152,
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: _FeatureCard(
                                            icon:
                                                Icons.document_scanner_outlined,
                                            title: 'Deteksi Penyakit',
                                            subtitle: 'Batang & buah naga',
                                          ),
                                        ),
                                        SizedBox(width: 10),
                                        Expanded(
                                          child: _FeatureCard(
                                            icon:
                                                Icons.lightbulb_outline_rounded,
                                            title: 'Tips Perawatan',
                                            subtitle: 'Pohon buah naga',
                                          ),
                                        ),
                                        SizedBox(width: 10),
                                        Expanded(
                                          child: _FeatureCard(
                                            icon: Icons.menu_book_rounded,
                                            title: 'Edukasi Penyakit',
                                            subtitle: 'Gejala & penyebab',
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),

                          Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  24,
                                  4,
                                  24,
                                  8,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    Text(
                                      'Kenali lebih dini',
                                      textAlign: TextAlign.center,
                                      style: dc(
                                        25,
                                        weight: FontWeight.w600,
                                        color: DcColors.primary,
                                        height: 1.25,
                                      ).copyWith(fontStyle: FontStyle.italic),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'penyakit batang & buah naga',
                                      textAlign: TextAlign.center,
                                      style: dc(
                                        25,
                                        weight: FontWeight.w800,
                                        height: 1.25,
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                      'Pindai batang atau buah dengan kamera, lihat hasil '
                                      'klasifikasi AI, lalu ikuti panduan perawatan yang '
                                      'tepat untuk kebun Anda.',
                                      textAlign: TextAlign.center,
                                      style: dc(
                                        14,
                                        color: DcColors.textSecondary,
                                        height: 1.45,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 22),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 24,
                                ),
                                child: _StartButton(
                                  onTap: () => _start(context),
                                ),
                              ),
                              const SizedBox(height: 14),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 24,
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(
                                      Icons.check_circle_outline_rounded,
                                      size: 15,
                                      color: DcColors.textMuted,
                                    ),
                                    const SizedBox(width: 6),
                                    Flexible(
                                      child: Text(
                                        'Hasil scan tersimpan otomatis di menu Riwayat',
                                        textAlign: TextAlign.center,
                                        style: dc(
                                          12.5,
                                          color: DcColors.textMuted,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              // Ruang agar konten tidak menabrak hiasan gelombang
                              // yang menempel di dasar layar.
                              SizedBox(height: waveHeight * 0.62),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _FeatureCard extends StatelessWidget {
  const _FeatureCard({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
      decoration: BoxDecoration(
        color: DcColors.surface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14141B2C),
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: Color(0xFFE9F7E1),
            ),
            child: Icon(icon, size: 23, color: DcColors.onGreen),
          ),
          const SizedBox(height: 10),
          Text(
            title,
            textAlign: TextAlign.center,
            maxLines: 2,
            style: dc(11.5, weight: FontWeight.w800, height: 1.2),
          ),
          const SizedBox(height: 3),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            maxLines: 2,
            style: dc(10.5, color: DcColors.textMuted, height: 1.2),
          ),
          const SizedBox(height: 8),
          Container(
            width: 22,
            height: 3,
            decoration: BoxDecoration(
              color: const Color(0xFFBFE3A8),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ],
      ),
    );
  }
}

class _StartButton extends StatelessWidget {
  const _StartButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AnimatedPress(
      onTap: onTap,
      child: Container(
        height: 58,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [DcColors.primary, DcColors.primaryDark],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(18),
          boxShadow: const [
            BoxShadow(
              color: Color(0x59A53149),
              blurRadius: 18,
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'Mulai Sekarang',
              style: dc(16, weight: FontWeight.w800, color: Colors.white),
            ),
            const SizedBox(width: 10),
            const Icon(
              Icons.arrow_forward_rounded,
              color: Colors.white,
              size: 22,
            ),
          ],
        ),
      ),
    );
  }
}
