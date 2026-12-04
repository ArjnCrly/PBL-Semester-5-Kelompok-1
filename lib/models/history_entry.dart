import 'dart:typed_data';

import '../utils/format.dart';
import 'plant_organ.dart';

/// Kondisi tanaman pada satu catatan riwayat.
///
/// Hanya ada dua nilai karena aplikasi belum punya alur "tandai selesai
/// ditangani". Menambahkan nilai baru tanpa alur yang menghasilkannya hanya
/// akan membuat filter yang selalu kosong.
enum HistoryStatus { healthy, needsTreatment }

/// Satu catatan pada layar Riwayat Pemantauan.
///
/// Data ini disimpan permanen di database SQLite, sehingga tetap ada
/// setelah aplikasi ditutup.
class HistoryEntry {
  const HistoryEntry({
    this.id,
    required this.title,
    required this.status,
    required this.createdAt,
    required this.location,
    this.organ,
    this.symptom,
    this.cause,
    this.recommendation,
    this.confidence,
    this.imagePath,
    this.imageBytes,
  });

  /// Kunci utama di tabel `history_entries`. Bernilai null selama entri
  /// belum disimpan ke database.
  final int? id;

  final String title; // "Sehat" atau nama diagnosis
  final HistoryStatus status;
  final DateTime createdAt;

  /// Lokasi pemantauan, mis. "Plot B-14".
  final String location;

  /// Organ yang dipindai. Bisa null untuk entri lama yang tersimpan
  /// sebelum kolom ini ada.
  final PlantOrgan? organ;

  /// Isi diagnosis saat scan. Null untuk entri lama yang tersimpan sebelum
  /// detail diagnosis ikut disimpan (skema v1/v2).
  final String? symptom;
  final String? cause;
  final String? recommendation;

  /// Keyakinan model dalam persen (0..100). Null untuk entri lama.
  final double? confidence;

  /// True bila entri punya isi diagnosis yang bisa ditampilkan di layar
  /// detail.
  bool get hasDiagnosisDetail =>
      symptom != null || cause != null || recommendation != null;

  /// Path asal gambar (dari kamera/galeri). Hanya dipakai sebagai cadangan
  /// bila [imageBytes] tidak tersedia.
  final String? imagePath;

  /// Byte foto asli. Disimpan sebagai BLOB di SQLite agar gambar tetap
  /// tampil tanpa bergantung pada berkas sementara image_picker.
  final Uint8List? imageBytes;

  /// Label tanggal siap tampil, mis. "21 Okt 2026".
  String get dateLabel => formatTanggal(createdAt);

  /// Salinan entri dengan id dari database.
  HistoryEntry withId(int id) => HistoryEntry(
        id: id,
        title: title,
        status: status,
        createdAt: createdAt,
        location: location,
        organ: organ,
        symptom: symptom,
        cause: cause,
        recommendation: recommendation,
        confidence: confidence,
        imagePath: imagePath,
        imageBytes: imageBytes,
      );
}
