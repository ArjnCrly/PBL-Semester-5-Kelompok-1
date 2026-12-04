import 'package:flutter/material.dart';

import '../models/history_entry.dart';
import '../models/plant_organ.dart';
import '../state/history_store.dart';
import '../theme/app_theme.dart';
import 'history_detail_screen.dart';

enum _Filter { all, healthy, needsTreatment }

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  _Filter _filter = _Filter.all;

  /// Organ yang dipilih. Null berarti semua organ.
  PlantOrgan? _organ;

  List<HistoryEntry> _apply(List<HistoryEntry> all) {
    final byStatus = switch (_filter) {
      _Filter.all => all,
      _Filter.healthy =>
        all.where((e) => e.status == HistoryStatus.healthy).toList(),
      _Filter.needsTreatment =>
        all.where((e) => e.status == HistoryStatus.needsTreatment).toList(),
    };

    if (_organ == null) return byStatus;
    return byStatus.where((e) => e.organ == _organ).toList();
  }

  Future<void> _confirmClear() async {
    final total = HistoryStore.instance.entries.length;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus semua riwayat?'),
        content: Text(
          'Seluruh $total catatan akan dihapus permanen dari perangkat dan '
          'tidak bisa dikembalikan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            key: const ValueKey('confirm-clear-all'),
            style: FilledButton.styleFrom(backgroundColor: DcColors.primary),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Hapus Semua'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    await HistoryStore.instance.clear();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: HistoryStore.instance,
      builder: (context, _) {
        final all = HistoryStore.instance.entries;
        final items = _apply(all);
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Riwayat Pemantauan',
                          style: dc(26, weight: FontWeight.w800)),
                      const SizedBox(height: 2),
                      Text('Catatan inspeksi kebun',
                          style: dc(15, color: DcColors.textSecondary)),
                    ],
                  ),
                ),
                if (all.isNotEmpty)
                  TextButton.icon(
                    key: const ValueKey('clear-all-history'),
                    onPressed: _confirmClear,
                    icon: const Icon(Icons.delete_sweep_outlined, size: 18),
                    label: Text('Hapus semua',
                        style: dc(13, weight: FontWeight.w700)),
                    style: TextButton.styleFrom(
                      foregroundColor: DcColors.primary,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _FilterChip(key: const ValueKey('filter-all'), label: 'Semua', active: _filter == _Filter.all, onTap: () => setState(() => _filter = _Filter.all)),
                  const SizedBox(width: 10),
                  _FilterChip(key: const ValueKey('filter-healthy'), label: 'Sehat', active: _filter == _Filter.healthy, onTap: () => setState(() => _filter = _Filter.healthy)),
                  const SizedBox(width: 10),
                  _FilterChip(key: const ValueKey('filter-needs-treatment'), label: 'Perlu Ditangani', active: _filter == _Filter.needsTreatment, onTap: () => setState(() => _filter = _Filter.needsTreatment)),
                ],
              ),
            ),
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _FilterChip(
                    key: const ValueKey('organ-all'),
                    label: 'Semua organ',
                    active: _organ == null,
                    onTap: () => setState(() => _organ = null),
                  ),
                  const SizedBox(width: 10),
                  for (final organ in PlantOrgan.values) ...[
                    _FilterChip(
                      key: ValueKey('organ-${organ.name}'),
                      label: organ.label,
                      active: _organ == organ,
                      onTap: () => setState(() => _organ = organ),
                    ),
                    const SizedBox(width: 10),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 18),
            if (items.isEmpty)
              _EmptyHistory(hasAnyEntry: all.isNotEmpty)
            else
              for (final e in items) ...[
                _HistoryCard(entry: e),
                const SizedBox(height: 14),
              ],
            const SizedBox(height: 6),
            _StorageNote(
              isPersistent: HistoryStore.instance.isPersistent,
              error: HistoryStore.instance.storageError,
            ),
          ],
        );
      },
    );
  }
}

/// Tampilan saat daftar riwayat kosong.
///
/// Dua kondisi dibedakan agar pengguna tahu apakah riwayatnya memang belum
/// ada, atau hanya tersaring oleh filter yang sedang aktif.
class _EmptyHistory extends StatelessWidget {
  const _EmptyHistory({required this.hasAnyEntry});

  final bool hasAnyEntry;

  @override
  Widget build(BuildContext context) {
    final title = hasAnyEntry
        ? 'Tidak ada catatan pada filter ini'
        : 'Belum ada riwayat scan';
    final description = hasAnyEntry
        ? 'Coba pilih filter "Semua" untuk melihat seluruh catatan.'
        : 'Hasil scan batang atau buah naga akan muncul di sini.';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 36),
      decoration: BoxDecoration(
        color: DcColors.container,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.black.withValues(alpha: 0.03), width: 1),
      ),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: DcColors.blueContainer,
            ),
            child: const Icon(
              Icons.history_rounded,
              size: 30,
              color: Color(0xFF2B3A67),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            textAlign: TextAlign.center,
            style: dc(16, weight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Text(
            description,
            textAlign: TextAlign.center,
            style: dc(13.5, color: DcColors.textSecondary, height: 1.4),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    super.key,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 9),
        decoration: BoxDecoration(
          color: active ? DcColors.primary : DcColors.container,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: dc(14, weight: FontWeight.w700, color: active ? Colors.white : DcColors.textPrimary),
        ),
      ),
    );
  }
}

class _HistoryCard extends StatelessWidget {
  const _HistoryCard({required this.entry});

  final HistoryEntry entry;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: DcColors.surface,
      borderRadius: BorderRadius.circular(22),
      elevation: 0,
      shadowColor: DcColors.shadow,
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => HistoryDetailScreen(entry: entry),
          ),
        ),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            boxShadow: const [
              BoxShadow(color: DcColors.shadow, blurRadius: 16, offset: Offset(0, 4)),
            ],
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: _EntryThumbnail(entry: entry),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        Text(entry.title, style: dc(20, weight: FontWeight.w800)),
                        _StatusBadge(status: entry.status),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text('${entry.dateLabel} • ${entry.location}',
                        style: dc(13.5, color: DcColors.textSecondary)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: DcColors.textMuted),
            ],
          ),
        ),
      ),
    );
  }
}

/// Keterangan tempat penyimpanan riwayat.
///
/// Menjelaskan dengan jujur apakah data benar-benar tersimpan di database
/// atau hanya di memori (mis. bila database gagal dibuka).
class _StorageNote extends StatelessWidget {
  const _StorageNote({required this.isPersistent, this.error});

  final bool isPersistent;
  final String? error;

  @override
  Widget build(BuildContext context) {
    if (error != null) {
      return Center(
        child: Text(
          '$error Riwayat hanya tersimpan selama aplikasi berjalan.',
          textAlign: TextAlign.center,
          style: dc(13, color: DcColors.primaryDark),
        ),
      );
    }

    return Center(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isPersistent
                ? Icons.storage_rounded
                : Icons.memory_rounded,
            size: 15,
            color: DcColors.textMuted,
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              isPersistent
                  ? 'Riwayat tersimpan di perangkat'
                  : 'Riwayat hanya tersimpan selama aplikasi berjalan',
              style: dc(13, color: DcColors.textMuted),
            ),
          ),
        ],
      ),
    );
  }
}

/// Gambar kecil pada kartu riwayat.
///
/// Entri dari database menyimpan foto sebagai byte; entri lama bisa
/// memakai path aset. Bila keduanya tidak ada, tampilkan placeholder agar
/// tata letak tidak rusak.
class _EntryThumbnail extends StatelessWidget {
  const _EntryThumbnail({required this.entry});

  final HistoryEntry entry;

  static const double _size = 72;

  @override
  Widget build(BuildContext context) {
    final bytes = entry.imageBytes;
    if (bytes != null) {
      return Image.memory(
        bytes,
        width: _size,
        height: _size,
        fit: BoxFit.cover,
      );
    }

    final path = entry.imagePath;
    if (path != null && path.isNotEmpty) {
      return Image.asset(
        path,
        width: _size,
        height: _size,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => const _ThumbnailPlaceholder(),
      );
    }

    return const _ThumbnailPlaceholder();
  }
}

class _ThumbnailPlaceholder extends StatelessWidget {
  const _ThumbnailPlaceholder();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: _EntryThumbnail._size,
      height: _EntryThumbnail._size,
      color: DcColors.blueContainer,
      child: const Icon(
        Icons.image_not_supported_outlined,
        color: Color(0xFF2B3A67),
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
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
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
