import 'dart:ui';

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../widgets/animated_press_button.dart';

class _DiseaseGuideData {
  const _DiseaseGuideData({
    required this.title,
    required this.pathogen,
    required this.symptoms,
    required this.action,
    required this.severity,
    required this.severityColor,
    required this.treatmentSteps,
    required this.prevention,
  });

  final String title;
  final String pathogen;
  final String symptoms;
  final String action;
  final String severity;
  final Color severityColor;
  final List<String> treatmentSteps;
  final String prevention;
}

const _diseaseGuides = <_DiseaseGuideData>[
  _DiseaseGuideData(
    title: 'Kanker Batang (Stem Canker)',
    pathogen: 'Neoscytalidium dimidiatum',
    symptoms:
        'Bercak melingkar berwarna oranye kemerahan yang berkembang menjadi cekung abu-abu dan rapuh.',
    action:
        'Pangkas cabang yang terinfeksi berat dan semprotkan fungisida tembaga secara berkala.',
    severity: 'Tinggi',
    severityColor: DcColors.primary,
    treatmentSteps: [
      'Potong dan musnahkan bagian batang atau cabang yang terinfeksi berat (jangan dibiarkan di sekitar kebun).',
      'Oleskan pasta fungisida atau kapur tembaga pada bekas luka pangkasan.',
      'Semprotkan fungisida berbahan aktif tembaga atau mankozeb secara berkala sesuai dosis anjuran.',
    ],
    prevention:
        'Jaga kebersihan kebun, hindari genangan air, dan lakukan pemangkasan rutin agar sirkulasi udara tetap lancar.',
  ),
  _DiseaseGuideData(
    title: 'Busuk Lunak Bakteri (Soft Rot)',
    pathogen: 'Dickeya / Pectobacterium',
    symptoms:
        'Jaringan batang menjadi lunak berair, berlendir kekuningan, dan mengeluarkan bau tidak sedap.',
    action:
        'Sterilkan pisau pangkas, buang bagian membusuk, dan kurangi kelembapan kebun.',
    severity: 'Sedang',
    severityColor: Color(0xFFD97706),
    treatmentSteps: [
      'Kerok atau potong jaringan yang membusuk hingga batas jaringan sehat.',
      'Selalu sterilkan pisau/gunting pangkas dengan alkohol 70% sebelum berpindah ke tanaman lain.',
      'Kurangi frekuensi penyiraman sementara dan perbaiki drainase di sekitar pangkal tanaman.',
    ],
    prevention:
        'Hindari melukai batang saat perawatan dan kendalikan hama serangga yang dapat menjadi vektor bakteri.',
  ),
  _DiseaseGuideData(
    title: 'Antraknosa (Anthracnose)',
    pathogen: 'Colletotrichum gloeosporioides',
    symptoms:
        'Bercak cokelat kehitaman konsentris pada kulit buah atau tepi sirip cabang.',
    action:
        'Tingkatkan sirkulasi udara, hindari luka mekanis, gunakan fungisida protektif.',
    severity: 'Ringan',
    severityColor: Color(0xFF2563EB),
    treatmentSteps: [
      'Buang buah atau bagian tepi cabang yang menunjukkan bercak cokelat kehitaman.',
      'Aplikasikan fungisida protektif (misalnya berbahan aktif azoksistrobin atau klorotalonil) terutama saat musim hujan.',
      'Lakukan penjarangan cabang yang terlalu rimbun agar cahaya matahari masuk merata.',
    ],
    prevention:
        'Hindari benturan atau luka mekanis saat panen dan jaga jarak tanam agar kelembapan tajuk tidak berlebihan.',
  ),
];

class GuideScreen extends StatelessWidget {
  const GuideScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
      children: [
        Text('Panduan & Edukasi 📚', style: dc(24, weight: FontWeight.w800)),
        const SizedBox(height: 4),
        Text(
          'Pedoman lengkap pemeliharaan dan penanganan hama buah naga.',
          style: dc(14, color: DcColors.textSecondary),
        ),
        const SizedBox(height: 20),

        MouseRegion(
          cursor: SystemMouseCursors.click,
          child: AnimatedPress(
            scaleAmount: 0.98,
            onTap: () => _showGuidePopup(context, const _PhotoTipsDialog()),
            child: Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF2B3A67), Color(0xFF1B2440)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(22),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF1B2440).withValues(alpha: 0.25),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.camera_enhance_rounded,
                          color: Colors.white,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Tips Pengambilan Foto Akurat',
                          style: dc(
                            16,
                            weight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      Icon(
                        Icons.open_in_new_rounded,
                        size: 18,
                        color: Colors.white.withValues(alpha: 0.7),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    '• Pastikan pencahayaan terang (siang hari atau cahaya langsung).\n'
                    '• Dekatkan kamera sekitar 15-25 cm pada bercak/gejala.\n'
                    '• Hindari foto buram (blur) atau backlight.',
                    style: dc(
                      13,
                      color: Colors.white.withValues(alpha: 0.88),
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 24),

        Text('Penyakit Umum Buah Naga', style: dc(18, weight: FontWeight.w800)),
        const SizedBox(height: 12),

        for (var i = 0; i < _diseaseGuides.length; i++) ...[
          _DiseaseGuideCard(
            data: _diseaseGuides[i],
            onTap: () => _showGuidePopup(
              context,
              _DiseaseDetailDialog(data: _diseaseGuides[i]),
            ),
          ),
          if (i < _diseaseGuides.length - 1) const SizedBox(height: 14),
        ],
      ],
    );
  }
}

Future<void> _showGuidePopup(BuildContext context, Widget child) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Tutup',
    barrierColor: const Color(0x66141B2C),
    transitionDuration: const Duration(milliseconds: 220),
    pageBuilder: (ctx, a1, a2) => child,
    transitionBuilder: (ctx, anim, secondary, child) {
      return FadeTransition(
        opacity: anim,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.94, end: 1).animate(
              CurvedAnimation(parent: anim, curve: Curves.easeOutCubic),
            ),
            child: child,
          ),
        ),
      );
    },
  );
}

class _DiseaseGuideCard extends StatelessWidget {
  const _DiseaseGuideCard({required this.data, required this.onTap});

  final _DiseaseGuideData data;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: AnimatedPress(
        scaleAmount: 0.98,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: DcColors.surface,
            borderRadius: BorderRadius.circular(20),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0F141B2C),
                blurRadius: 14,
                offset: Offset(0, 4),
              ),
            ],
            border: Border.all(
              color: Colors.black.withValues(alpha: 0.04),
              width: 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      data.title,
                      style: dc(15.5, weight: FontWeight.w800),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: data.severityColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      data.severity,
                      style: dc(
                        11,
                        weight: FontWeight.w800,
                        color: data.severityColor,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                data.pathogen,
                style: dc(12, weight: FontWeight.w600, color: DcColors.textMuted),
              ),
              const SizedBox(height: 10),
              Text(
                'Gejala: ${data.symptoms}',
                style: dc(13, color: DcColors.textSecondary, height: 1.35),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: DcColors.container,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.healing_rounded,
                      size: 16,
                      color: DcColors.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        data.action,
                        style: dc(
                          12,
                          weight: FontWeight.w600,
                          color: DcColors.textPrimary,
                          height: 1.3,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PopupShell extends StatelessWidget {
  const _PopupShell({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 460, maxHeight: 620),
          margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          padding: const EdgeInsets.fromLTRB(22, 20, 22, 18),
          decoration: BoxDecoration(
            color: DcColors.surface,
            borderRadius: BorderRadius.circular(28),
            boxShadow: const [
              BoxShadow(
                color: Color(0x29141B2C),
                blurRadius: 32,
                offset: Offset(0, 12),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Flexible(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: children,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                style: FilledButton.styleFrom(
                  backgroundColor: DcColors.primary,
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Text(
                  'Tutup',
                  style: dc(15, weight: FontWeight.w700, color: Colors.white),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PhotoTipsDialog extends StatelessWidget {
  const _PhotoTipsDialog();

  static const _tips = [
    (
      icon: Icons.wb_sunny_rounded,
      title: 'Pencahayaan Terang & Merata',
      desc:
          'Ambil foto pada siang hari atau di bawah cahaya langsung agar warna bercak dan tekstur batang terlihat jelas.',
    ),
    (
      icon: Icons.straighten_rounded,
      title: 'Jarak Ideal 15–25 cm',
      desc:
          'Dekatkan kamera pada area gejala sekitar 15–25 cm sehingga detail lesi memenuhi frame tanpa terpotong.',
    ),
    (
      icon: Icons.center_focus_strong_rounded,
      title: 'Fokus Tajam (Anti-Blur)',
      desc:
          'Ketuk layar untuk mengunci fokus pada bercak penyakit dan tahan tangan agar foto tidak buram.',
    ),
    (
      icon: Icons.highlight_off_rounded,
      title: 'Hindari Backlight',
      desc:
          'Jangan memotret membelakangi matahari karena objek tanaman akan tampak gelap dan sulit dianalisis.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return _PopupShell(
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFF1B2440),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(
                Icons.camera_enhance_rounded,
                color: Colors.white,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Tips Pengambilan Foto Akurat',
                    style: dc(17, weight: FontWeight.w800),
                  ),
                  Text(
                    'Panduan agar hasil deteksi lebih presisi',
                    style: dc(12.5, color: DcColors.textMuted),
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.close_rounded),
              color: DcColors.textMuted,
              tooltip: 'Tutup',
            ),
          ],
        ),
        const SizedBox(height: 16),
        for (var i = 0; i < _tips.length; i++) ...[
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: DcColors.container,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(_tips[i].icon, size: 20, color: const Color(0xFF2B3A67)),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _tips[i].title,
                        style: dc(13.5, weight: FontWeight.w700),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _tips[i].desc,
                        style: dc(
                          12.5,
                          color: DcColors.textSecondary,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (i < _tips.length - 1) const SizedBox(height: 10),
        ],
      ],
    );
  }
}

class _DiseaseDetailDialog extends StatelessWidget {
  const _DiseaseDetailDialog({required this.data});

  final _DiseaseGuideData data;

  @override
  Widget build(BuildContext context) {
    return _PopupShell(
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: data.severityColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                'Tingkat Keparahan: ${data.severity}',
                style: dc(
                  11.5,
                  weight: FontWeight.w800,
                  color: data.severityColor,
                ),
              ),
            ),
            const Spacer(),
            IconButton(
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.close_rounded),
              color: DcColors.textMuted,
              tooltip: 'Tutup',
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(data.title, style: dc(19, weight: FontWeight.w800)),
        const SizedBox(height: 2),
        Text(
          'Patogen: ${data.pathogen}',
          style: dc(13, weight: FontWeight.w600, color: DcColors.textMuted),
        ),
        const SizedBox(height: 16),
        Text('Gejala Utama', style: dc(14, weight: FontWeight.w800)),
        const SizedBox(height: 6),
        Text(
          data.symptoms,
          style: dc(13.5, color: DcColors.textSecondary, height: 1.45),
        ),
        const SizedBox(height: 14),
        Text('Langkah Penanganan', style: dc(14, weight: FontWeight.w800)),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: DcColors.container,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < data.treatmentSteps.length; i++) ...[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${i + 1}.',
                      style: dc(
                        13,
                        weight: FontWeight.w800,
                        color: DcColors.primary,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        data.treatmentSteps[i],
                        style: dc(
                          13,
                          color: DcColors.textPrimary,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
                if (i < data.treatmentSteps.length - 1)
                  const SizedBox(height: 8),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: DcColors.greenContainer.withValues(alpha: 0.45),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.shield_outlined,
                size: 18,
                color: DcColors.onGreen,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Pencegahan',
                      style: dc(
                        13,
                        weight: FontWeight.w800,
                        color: DcColors.onGreen,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      data.prevention,
                      style: dc(12.5, color: DcColors.onGreen, height: 1.4),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
