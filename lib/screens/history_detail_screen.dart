import 'package:flutter/material.dart';

import '../models/history_entry.dart';
import '../models/plant_organ.dart';
import '../state/history_store.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';

/// Layar detail satu catatan riwayat.
///
/// Isi diagnosis (gejala, penyebab, rekomendasi) baru disimpan sejak skema
/// database v3. Entri lama tetap bisa dibuka, hanya bagian diagnosisnya yang
/// tidak tersedia dan diganti keterangan.
class HistoryDetailScreen extends StatelessWidget {
  const HistoryDetailScreen({super.key, required this.entry});

  final HistoryEntry entry;

  Future<void> _confirmDelete(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus riwayat ini?'),
        content: Text(
          'Catatan "${entry.title}" pada ${entry.dateLabel} akan dihapus '
          'permanen dari perangkat.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            key: const ValueKey('confirm-delete'),
            style: FilledButton.styleFrom(backgroundColor: DcColors.primary),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    await HistoryStore.instance.delete(entry);
    if (!context.mounted) return;
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: DcColors.background,
      appBar: AppBar(
        backgroundColor: DcColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          color: DcColors.textPrimary,
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: Text('Detail Riwayat', style: dc(17, weight: FontWeight.w800)),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          _Photo(entry: entry),
          const SizedBox(height: 20),
          _SummaryCard(entry: entry),
          const SizedBox(height: 14),
          _InfoCard(entry: entry),
          const SizedBox(height: 14),
          if (entry.hasDiagnosisDetail)
            _DiagnosisCard(entry: entry)
          else
            const _LegacyNote(),
          const SizedBox(height: 24),
          OutlinedButton.icon(
            key: const ValueKey('delete-history'),
            onPressed: () => _confirmDelete(context),
            icon: const Icon(Icons.delete_outline_rounded, size: 20),
            label: Text('Hapus Riwayat', style: dc(15, weight: FontWeight.w700)),
            style: OutlinedButton.styleFrom(
              foregroundColor: DcColors.primary,
              minimumSize: const Size.fromHeight(52),
              side: const BorderSide(color: DcColors.primary, width: 1.4),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Photo extends StatelessWidget {
  const _Photo({required this.entry});

  final HistoryEntry entry;

  @override
  Widget build(BuildContext context) {
    final bytes = entry.imageBytes;
    final path = entry.imagePath;

    Widget image;
    if (bytes != null) {
      image = Image.memory(bytes, fit: BoxFit.cover);
    } else if (path != null && path.isNotEmpty) {
      image = Image.asset(
        path,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => const _PhotoPlaceholder(),
      );
    } else {
      return const AspectRatio(aspectRatio: 398 / 298, child: _PhotoPlaceholder());
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: AspectRatio(aspectRatio: 398 / 298, child: image),
    );
  }
}

class _PhotoPlaceholder extends StatelessWidget {
  const _PhotoPlaceholder();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: DcColors.blueContainer,
      alignment: Alignment.center,
      child: const Icon(
        Icons.image_not_supported_outlined,
        color: Color(0xFF2B3A67),
        size: 40,
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.entry});

  final HistoryEntry entry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: DcColors.surface,
        borderRadius: BorderRadius.circular(22),
        boxShadow: const [
          BoxShadow(color: DcColors.shadow, blurRadius: 16, offset: Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'HASIL PEMINDAIAN',
            style: dc(12,
                weight: FontWeight.w600,
                color: DcColors.textSecondary,
                letterSpacing: 0.5),
          ),
          const SizedBox(height: 4),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 10,
            runSpacing: 6,
            children: [
              Text(entry.title, style: dc(24, weight: FontWeight.w800)),
              _StatusBadge(status: entry.status),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            formatTanggalJamWib(entry.createdAt),
            style: dc(14, color: DcColors.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.entry});

  final HistoryEntry entry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: DcColors.container,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          _InfoRow(
            icon: Icons.place_outlined,
            label: 'Lokasi',
            value: entry.location,
          ),
          if (entry.organ != null) ...[
            const SizedBox(height: 12),
            _InfoRow(
              icon: Icons.spa_outlined,
              label: 'Organ',
              value: entry.organ!.label,
            ),
          ],
          if (entry.confidence != null) ...[
            const SizedBox(height: 12),
            _InfoRow(
              icon: Icons.verified_outlined,
              label: 'Keyakinan model',
              value: '${entry.confidence!.toStringAsFixed(1)}%',
            ),
          ],
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: const Color(0xFF2B3A67)),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: dc(12.5, color: DcColors.textSecondary)),
              const SizedBox(height: 1),
              Text(value, style: dc(14.5, weight: FontWeight.w700)),
            ],
          ),
        ),
      ],
    );
  }
}

class _DiagnosisCard extends StatelessWidget {
  const _DiagnosisCard({required this.entry});

  final HistoryEntry entry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: DcColors.surface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(color: DcColors.shadow, blurRadius: 16, offset: Offset(0, 4)),
        ],
      ),
      child: Column(
        children: [
          if (entry.symptom != null)
            _DetailRow(
              icon: Icons.visibility_outlined,
              iconBg: DcColors.blueContainer,
              iconColor: const Color(0xFF2B3A67),
              title: 'Gejala Terdeteksi',
              body: entry.symptom!,
            ),
          if (entry.cause != null) ...[
            const SizedBox(height: 12),
            _DetailRow(
              icon: Icons.bug_report_outlined,
              iconBg: DcColors.blueContainer,
              iconColor: const Color(0xFF2B3A67),
              title: 'Penyebab',
              body: entry.cause!,
            ),
          ],
          if (entry.recommendation != null) ...[
            const SizedBox(height: 12),
            _DetailRow(
              icon: Icons.healing_rounded,
              iconBg: DcColors.greenContainer,
              iconColor: DcColors.onGreen,
              title: 'Rekomendasi Penanganan',
              titleColor: DcColors.onGreen,
              body: entry.recommendation!,
            ),
          ],
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.title,
    required this.body,
    this.titleColor = DcColors.textPrimary,
  });

  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String title;
  final String body;
  final Color titleColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 28,
          height: 28,
          decoration:
              BoxDecoration(color: iconBg, borderRadius: BorderRadius.circular(8)),
          child: Icon(icon, size: 16, color: iconColor),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: dc(13, weight: FontWeight.w700, color: titleColor)),
              const SizedBox(height: 1),
              Text(body, style: dc(14, height: 1.35)),
            ],
          ),
        ),
      ],
    );
  }
}

/// Keterangan untuk entri yang disimpan sebelum detail diagnosis tersedia.
class _LegacyNote extends StatelessWidget {
  const _LegacyNote();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: DcColors.container,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline_rounded, size: 18, color: DcColors.textMuted),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Catatan ini disimpan sebelum detail diagnosis tersedia, jadi '
              'gejala, penyebab, dan rekomendasinya tidak tercatat. Scan ulang '
              'bila Anda ingin menyimpan detailnya.',
              style: dc(13.5, color: DcColors.textSecondary, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status});

  final HistoryStatus status;

  @override
  Widget build(BuildContext context) {
    late final String label;
    late final IconData icon;
    late final Color bg;
    late final Color fg;
    switch (status) {
      case HistoryStatus.healthy:
        label = 'Optimal';
        icon = Icons.check_circle_rounded;
        bg = DcColors.greenContainer;
        fg = DcColors.onGreen;
      case HistoryStatus.needsTreatment:
        label = 'Perlu Ditangani';
        icon = Icons.error_outline_rounded;
        bg = DcColors.pinkContainer;
        fg = DcColors.primaryDark;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: fg),
          const SizedBox(width: 4),
          Text(label, style: dc(12, weight: FontWeight.w700, color: fg)),
        ],
      ),
    );
  }
}
