import 'dart:typed_data';

import '../models/history_entry.dart';
import '../models/plant_organ.dart';
import 'app_database.dart';

/// Akses data riwayat scan ke database SQLite.
///
/// Seluruh operasi database untuk riwayat berada di kelas ini, sehingga
/// lapisan UI dan state tidak perlu menulis query SQL.
class HistoryRepository {
  HistoryRepository(this._database);

  final AppDatabase _database;

  static const table = 'history_entries';

  /// Semua entri, terbaru lebih dulu.
  Future<List<HistoryEntry>> findAll() async {
    final db = await _database.database;
    final rows = await db.query(table, orderBy: 'created_at DESC, id DESC');
    return rows.map(_fromRow).toList(growable: false);
  }

  /// Menyimpan entri baru dan mengembalikannya dengan id dari database.
  Future<HistoryEntry> insert(HistoryEntry entry) async {
    final db = await _database.database;
    final id = await db.insert(table, _toRow(entry));
    return entry.withId(id);
  }

  Future<void> deleteById(int id) async {
    final db = await _database.database;
    await db.delete(table, where: 'id = ?', whereArgs: [id]);
  }

  Future<void> deleteAll() async {
    final db = await _database.database;
    await db.delete(table);
  }

  Map<String, Object?> _toRow(HistoryEntry entry) => {
        'title': entry.title,
        'status': entry.status.name,
        'created_at': entry.createdAt.millisecondsSinceEpoch,
        'location': entry.location,
        'organ': entry.organ?.name,
        'symptom': entry.symptom,
        'cause': entry.cause,
        'recommendation': entry.recommendation,
        'confidence': entry.confidence,
        'image_path': entry.imagePath,
        'image_bytes': entry.imageBytes,
      };

  HistoryEntry _fromRow(Map<String, Object?> row) => HistoryEntry(
        id: row['id'] as int?,
        title: row['title'] as String,
        status: _statusFromName(row['status'] as String),
        createdAt: DateTime.fromMillisecondsSinceEpoch(row['created_at'] as int),
        location: row['location'] as String,
        organ: _organFromName(row['organ'] as String?),
        symptom: row['symptom'] as String?,
        cause: row['cause'] as String?,
        recommendation: row['recommendation'] as String?,
        confidence: (row['confidence'] as num?)?.toDouble(),
        imagePath: row['image_path'] as String?,
        imageBytes: row['image_bytes'] as Uint8List?,
      );

  /// Nilai tak dikenal dianggap perlu penanganan agar data lama tidak
  /// membuat aplikasi gagal memuat riwayat.
  static HistoryStatus _statusFromName(String name) => HistoryStatus.values
      .firstWhere((s) => s.name == name, orElse: () => HistoryStatus.needsTreatment);

  /// Entri versi 1 belum punya kolom organ, jadi nilainya boleh null.
  static PlantOrgan? _organFromName(String? name) {
    if (name == null) return null;
    for (final organ in PlantOrgan.values) {
      if (organ.name == name) return organ;
    }
    return null;
  }
}
