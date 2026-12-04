import 'package:flutter/foundation.dart';

import '../data/app_database.dart';
import '../data/history_repository.dart';
import '../models/diagnosis.dart';
import '../models/history_entry.dart';

/// Sumber data riwayat scan untuk lapisan UI.
///
/// Daftar di memori hanya cache untuk mempercepat tampilan. Sumber
/// kebenaran datanya adalah database SQLite, sehingga isinya tetap ada
/// setelah aplikasi ditutup.
class HistoryStore extends ChangeNotifier {
  HistoryStore._();
  static final HistoryStore instance = HistoryStore._();

  /// Lokasi bawaan untuk catatan baru (dari status "Plot B-14" pada desain).
  static const defaultLocation = 'Plot B-14';

  final List<HistoryEntry> _entries = [];

  HistoryRepository? _repository;
  String? _storageError;
  bool _initialized = false;

  List<HistoryEntry> get entries => List.unmodifiable(_entries);

  /// True bila data benar-benar tersimpan di SQLite.
  bool get isPersistent => _repository != null;

  bool get isInitialized => _initialized;

  /// Pesan bila database gagal dibuka/ditulis. Null berarti normal.
  String? get storageError => _storageError;

  /// Jumlah scan pada minggu berjalan (Senin s.d. hari ini).
  ///
  /// Dihitung dari tanggal entri yang tersimpan, bukan dari penghitung
  /// terpisah, supaya angkanya tetap benar setelah aplikasi dibuka ulang.
  int get weeklyScans {
    final now = DateTime.now();
    final startOfToday = DateTime(now.year, now.month, now.day);
    final startOfWeek = startOfToday.subtract(Duration(days: now.weekday - 1));
    return _entries.where((e) => !e.createdAt.isBefore(startOfWeek)).length;
  }

  /// Memuat riwayat dari SQLite.
  ///
  /// Dipanggil sekali saat aplikasi mulai. Bila database gagal dibuka,
  /// aplikasi tetap berjalan dengan riwayat di memori dan
  /// [storageError] berisi penyebabnya.
  Future<void> init({HistoryRepository? repository}) async {
    try {
      _repository = repository ?? HistoryRepository(AppDatabase.instance);
      final saved = await _repository!.findAll();
      _entries
        ..clear()
        ..addAll(saved);
      _storageError = null;
    } catch (error, stackTrace) {
      _storageError = 'Riwayat tidak dapat dimuat dari database.';
      debugPrint('HistoryStore.init gagal: $error\n$stackTrace');
      _repository = null;
    } finally {
      _initialized = true;
      notifyListeners();
    }
  }

  /// Menyimpan hasil scan baru ke database, lalu menampilkannya di daftar.
  Future<void> addFromDiagnosis(
    Diagnosis diagnosis, {
    String location = defaultLocation,
  }) async {
    final isHealthy = diagnosis.name.toLowerCase().contains('sehat');
    // "Batang - Sehat" -> "Sehat" agar judul kartu ringkas seperti desain.
    final shortTitle = diagnosis.name.contains(' - ')
        ? diagnosis.name.split(' - ').last
        : diagnosis.name;

    var entry = HistoryEntry(
      title: shortTitle,
      status:
          isHealthy ? HistoryStatus.healthy : HistoryStatus.needsTreatment,
      createdAt: diagnosis.time,
      location: location,
      organ: diagnosis.organ,
      symptom: diagnosis.symptom,
      cause: diagnosis.cause,
      recommendation: diagnosis.recommendation,
      confidence: diagnosis.confidence,
      imagePath: diagnosis.imagePath,
      imageBytes: diagnosis.imageBytes,
    );

    final repository = _repository;
    if (repository != null) {
      try {
        entry = await repository.insert(entry);
        _storageError = null;
      } catch (error, stackTrace) {
        _storageError = 'Hasil scan gagal disimpan ke database.';
        debugPrint('HistoryStore.addFromDiagnosis gagal: $error\n$stackTrace');
        // Jangan mencoba menulis lagi pada sesi ini bila database bermasalah.
        _repository = null;
      }
    }

    _entries.insert(0, entry);
    notifyListeners();
  }

  /// Menghapus satu entri dari database dan daftar.
  Future<void> delete(HistoryEntry entry) async {
    final id = entry.id;
    if (id != null) {
      await _repository?.deleteById(id);
    }
    _entries.removeWhere((e) => identical(e, entry) || e.id == id);
    notifyListeners();
  }

  /// Menghapus seluruh riwayat.
  Future<void> clear() async {
    await _repository?.deleteAll();
    _entries.clear();
    notifyListeners();
  }

  /// Melepas koneksi database dan mengosongkan cache memori, tanpa
  /// menghapus isi database. Dipakai untuk meniru aplikasi ditutup lalu
  /// dibuka kembali. Hanya untuk pengujian.
  @visibleForTesting
  Future<void> detachForTest() async {
    _entries.clear();
    _repository = null;
    _storageError = null;
    _initialized = false;
    notifyListeners();
  }
}
