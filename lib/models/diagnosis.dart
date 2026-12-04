import 'dart:typed_data';

import 'plant_organ.dart';
import 'prediction_result.dart';

/// Hasil diagnosis AI untuk satu foto tanaman.
class Diagnosis {
  const Diagnosis({
    required this.name,
    required this.confidence,
    required this.symptom,
    required this.cause,
    required this.recommendation,
    required this.imagePath,
    required this.time,
    this.organ,
    this.imageBytes,
  });

  final String name;
  final double confidence; // persen, mis. 94.5
  final String symptom;
  final String cause;
  final String recommendation;
  final String imagePath;

  /// Organ yang dipindai. Null bila tidak diketahui (mis. data contoh).
  final PlantOrgan? organ;

  /// Byte foto asli dari kamera/galeri. Dipakai agar gambar tetap tampil
  /// tanpa bergantung pada path sementara image_picker.
  final Uint8List? imageBytes;
  final DateTime time;

  String get confidenceLabel => '${confidence.toStringAsFixed(1)}%';

  /// Data contoh sesuai desain. Hanya dipakai sebagai placeholder desain;
  /// alur scan yang sebenarnya memakai [Diagnosis.fromPrediction].
  factory Diagnosis.sample() => Diagnosis(
        name: 'Busuk Batang',
        confidence: 94.5,
        symptom: 'Bercak lunak meluas pada batang.',
        cause: 'Kelembapan tinggi & infeksi jamur.',
        recommendation: 'Potong bagian busuk dan kurangi intensitas air.',
        imagePath: 'assets/images/batang_sakit.jpg',
        time: DateTime.now(),
      );

  /// Bentuk [Diagnosis] dari keluaran model yang sesungguhnya.
  ///
  /// [PredictionResult.confidence] bernilai 0..1 dan dikonversi menjadi
  /// persen agar sesuai tampilan UI.
  factory Diagnosis.fromPrediction(
    PredictionResult result, {
    required Uint8List imageBytes,
    required String imagePath,
    DateTime? time,
  }) {
    final guidance = _guidance[result.className];
    return Diagnosis(
      name: result.className,
      confidence: result.confidence * 100,
      symptom:
          guidance?.symptom ??
          'Model mendeteksi kelas ${result.className} pada gambar.',
      cause:
          guidance?.cause ??
          'Penyebab spesifik tidak tersedia pada metadata model.',
      recommendation:
          guidance?.recommendation ??
          'Lakukan pemeriksaan lanjutan oleh ahli atau penyuluh pertanian.',
      organ: _organFromApi(result.organ),
      imagePath: imagePath,
      imageBytes: imageBytes,
      time: time ?? DateTime.now(),
    );
  }
}

/// Mengubah `organ` dari API ("batang"/"buah") menjadi [PlantOrgan].
///
/// Mengembalikan null bila nilainya tidak dikenal, agar hasil prediksi tetap
/// bisa ditampilkan meski backend mengirim nilai baru.
PlantOrgan? _organFromApi(String value) {
  for (final organ in PlantOrgan.values) {
    if (organ.name == value) return organ;
  }
  return null;
}

/// Panduan umum per kelas untuk melengkapi tampilan hasil.
///
/// Teks ini bukan keluaran model dan bukan diagnosis medis; kelas dan
/// confidence tetap berasal dari respons API.
class _ClassGuidance {
  const _ClassGuidance({
    required this.symptom,
    required this.cause,
    required this.recommendation,
  });

  final String symptom;
  final String cause;
  final String recommendation;
}

const Map<String, _ClassGuidance> _guidance = {
  'Batang - Kanker Batang': _ClassGuidance(
    symptom: 'Lesi/bercak pada batang yang dapat meluas.',
    cause: 'Infeksi patogen pada jaringan batang.',
    recommendation:
        'Pangkas bagian terinfeksi, jaga sanitasi alat, dan konsultasikan penanganan lanjutan.',
  ),
  'Batang - Karat': _ClassGuidance(
    symptom: 'Bercak kecoklatan seperti karat pada permukaan batang.',
    cause: 'Infeksi jamur yang berkembang pada kondisi lembap.',
    recommendation:
        'Kurangi kelembapan berlebih dan lakukan pengendalian sesuai anjuran penyuluh.',
  ),
  'Batang - Kudis': _ClassGuidance(
    symptom: 'Permukaan batang kasar atau berkudis.',
    cause: 'Infeksi pada luka jaringan batang.',
    recommendation:
        'Bersihkan area kudis dan hindari pelukaan batang lebih lanjut.',
  ),
  'Batang - Luka Bakar': _ClassGuidance(
    symptom: 'Jaringan batang tampak seperti terbakar atau mengering.',
    cause: 'Paparan sinar matahari berlebih atau luka fisik.',
    recommendation:
        'Berikan naungan secukupnya dan hindari pemangkasan yang terlalu terbuka.',
  ),
  'Batang - Sehat': _ClassGuidance(
    symptom: 'Tidak terdeteksi gejala penyakit pada batang.',
    cause: 'Tidak ada indikasi penyakit dari model.',
    recommendation:
        'Lanjutkan perawatan rutin: penyiraman seimbang, pemupukan, dan pemantauan berkala.',
  ),
  'Buah - Busuk Hitam': _ClassGuidance(
    symptom: 'Buah menunjukkan gejala busuk kehitaman.',
    cause: 'Infeksi patogen pada buah.',
    recommendation:
        'Pisahkan buah terinfeksi agar tidak menular dan perbaiki sanitasi kebun.',
  ),
  'Buah - Jamur': _ClassGuidance(
    symptom: 'Terdapat indikasi pertumbuhan jamur pada buah.',
    cause: 'Kondisi lembap yang mendukung pertumbuhan jamur.',
    recommendation:
        'Kurangi kelembapan, perbaiki sirkulasi udara, dan lakukan pengendalian jamur.',
  ),
  'Buah - Sehat': _ClassGuidance(
    symptom: 'Tidak terdeteksi gejala penyakit pada buah.',
    cause: 'Tidak ada indikasi penyakit dari model.',
    recommendation:
        'Lanjutkan perawatan rutin dan panen pada waktu yang tepat.',
  ),
};
