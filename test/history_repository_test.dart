import 'dart:io';
import 'dart:typed_data';

import 'package:dragoncare/data/app_database.dart';
import 'package:dragoncare/data/history_repository.dart';
import 'package:dragoncare/models/history_entry.dart';
import 'package:dragoncare/models/plant_organ.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  late Directory tempDir;
  late String dbPath;
  late AppDatabase database;

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('dragoncare_db_test');
    dbPath = p.join(tempDir.path, 'test.db');
    database = AppDatabase(factory: databaseFactoryFfi, path: dbPath);
  });

  tearDown(() async {
    await database.close();
    if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
  });

  HistoryEntry entry({
    String title = 'Sehat',
    HistoryStatus status = HistoryStatus.healthy,
    DateTime? createdAt,
    String location = 'Plot B-14',
    PlantOrgan? organ,
    String? symptom,
    String? cause,
    String? recommendation,
    double? confidence,
    List<int>? imageBytes,
  }) {
    return HistoryEntry(
      title: title,
      status: status,
      createdAt: createdAt ?? DateTime(2026, 10, 21, 14, 30),
      location: location,
      organ: organ,
      symptom: symptom,
      cause: cause,
      recommendation: recommendation,
      confidence: confidence,
      imagePath: '/tmp/foto.jpg',
      imageBytes: imageBytes == null ? null : Uint8List.fromList(imageBytes),
    );
  }

  test('menyimpan dan membaca kembali entri dari SQLite', () async {
    final repository = HistoryRepository(database);

    final saved = await repository.insert(
      entry(organ: PlantOrgan.batang, imageBytes: [1, 2, 3, 4]),
    );

    expect(saved.id, isNotNull);

    final rows = await repository.findAll();
    expect(rows, hasLength(1));

    final row = rows.single;
    expect(row.id, saved.id);
    expect(row.title, 'Sehat');
    expect(row.status, HistoryStatus.healthy);
    expect(row.location, 'Plot B-14');
    expect(row.createdAt, DateTime(2026, 10, 21, 14, 30));
    expect(row.organ, PlantOrgan.batang);
    expect(row.imagePath, '/tmp/foto.jpg');
    expect(row.imageBytes, Uint8List.fromList([1, 2, 3, 4]));
  });

  test('organ batang dan buah dibedakan dengan benar', () async {
    final repository = HistoryRepository(database);
    await repository.insert(entry(title: 'Sehat', organ: PlantOrgan.batang));
    await repository.insert(entry(title: 'Sehat', organ: PlantOrgan.buah));

    final rows = await repository.findAll();
    final organs = rows.map((e) => e.organ).toList();
    expect(organs, containsAll([PlantOrgan.batang, PlantOrgan.buah]));

    final buah = rows.firstWhere((e) => e.organ == PlantOrgan.buah);
    expect(buah.title, 'Sehat');
  });

  test('organ null tetap tersimpan sebagai null', () async {
    final repository = HistoryRepository(database);
    await repository.insert(entry());

    expect((await repository.findAll()).single.organ, isNull);
  });

  test('detail diagnosis ikut tersimpan dan terbaca kembali', () async {
    final repository = HistoryRepository(database);
    await repository.insert(
      entry(
        title: 'Karat',
        status: HistoryStatus.needsTreatment,
        symptom: 'Bercak kecoklatan seperti karat.',
        cause: 'Infeksi jamur pada kondisi lembap.',
        recommendation: 'Kurangi kelembapan berlebih.',
        confidence: 92.75,
      ),
    );

    final row = (await repository.findAll()).single;
    expect(row.symptom, 'Bercak kecoklatan seperti karat.');
    expect(row.cause, 'Infeksi jamur pada kondisi lembap.');
    expect(row.recommendation, 'Kurangi kelembapan berlebih.');
    expect(row.confidence, closeTo(92.75, 0.001));
    expect(row.hasDiagnosisDetail, isTrue);
  });

  test('entri tanpa detail diagnosis ditandai lewat hasDiagnosisDetail',
      () async {
    final repository = HistoryRepository(database);
    await repository.insert(entry());

    final row = (await repository.findAll()).single;
    expect(row.symptom, isNull);
    expect(row.confidence, isNull);
    expect(row.hasDiagnosisDetail, isFalse);
  });

  test('data tetap ada setelah koneksi database ditutup dan dibuka ulang',
      () async {
    final first = HistoryRepository(database);
    await first.insert(entry(title: 'Busuk Batang', organ: PlantOrgan.buah));
    await database.close();

    // Koneksi baru ke berkas yang sama, meniru aplikasi dibuka kembali.
    final reopened = AppDatabase(factory: databaseFactoryFfi, path: dbPath);
    addTearDown(reopened.close);

    final rows = await HistoryRepository(reopened).findAll();
    expect(rows, hasLength(1));
    expect(rows.single.title, 'Busuk Batang');
    expect(rows.single.organ, PlantOrgan.buah);
  });

  test('database versi 1 dimigrasi ke versi terbaru tanpa kehilangan data',
      () async {
    // Buat database berskema v1 secara manual, seperti milik pengguna yang
    // sudah memakai aplikasi sebelum kolom organ ada.
    final legacy = await databaseFactoryFfi.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, _) async {
          await db.execute('''
            CREATE TABLE history_entries (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              title TEXT NOT NULL,
              status TEXT NOT NULL,
              created_at INTEGER NOT NULL,
              location TEXT NOT NULL,
              image_path TEXT,
              image_bytes BLOB
            )
          ''');
        },
      ),
    );
    await legacy.insert('history_entries', {
      'title': 'Karat',
      'status': 'needsTreatment',
      'created_at': DateTime(2026, 9, 1).millisecondsSinceEpoch,
      'location': 'Plot B-14',
    });
    await legacy.close();

    // Membuka lewat AppDatabase harus menjalankan migrasi v1 -> v2.
    final rows = await HistoryRepository(database).findAll();
    expect(rows, hasLength(1));
    expect(rows.single.title, 'Karat');

    // Data lama tidak punya organ, jadi nilainya null (tidak ditebak).
    expect(rows.single.organ, isNull);

    final db = await database.database;
    final version = await db.getVersion();
    expect(version, AppDatabase.schemaVersion);

    // Kolom baru bisa dipakai untuk data berikutnya.
    await HistoryRepository(database)
        .insert(entry(title: 'Sehat', organ: PlantOrgan.batang));
    final after = await HistoryRepository(database).findAll();
    expect(after.first.organ, PlantOrgan.batang);
  });

  test('database versi 2 mendapat kolom detail diagnosis saat dimigrasi',
      () async {
    // Skema v2: sudah punya `organ`, belum punya detail diagnosis.
    final legacy = await databaseFactoryFfi.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: 2,
        onCreate: (db, _) async {
          await db.execute('''
            CREATE TABLE history_entries (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              title TEXT NOT NULL,
              status TEXT NOT NULL,
              created_at INTEGER NOT NULL,
              location TEXT NOT NULL,
              organ TEXT,
              image_path TEXT,
              image_bytes BLOB
            )
          ''');
        },
      ),
    );
    await legacy.insert('history_entries', {
      'title': 'Sehat',
      'status': 'healthy',
      'created_at': DateTime(2026, 10, 1).millisecondsSinceEpoch,
      'location': 'Plot B-14',
      'organ': 'batang',
    });
    await legacy.close();

    final rows = await HistoryRepository(database).findAll();
    expect(rows.single.title, 'Sehat');
    expect(rows.single.organ, PlantOrgan.batang);

    // Detail diagnosis tidak pernah disimpan di v2, jadi null — bukan ditebak.
    expect(rows.single.symptom, isNull);
    expect(rows.single.recommendation, isNull);
    expect(rows.single.confidence, isNull);
    expect(rows.single.hasDiagnosisDetail, isFalse);

    // Entri baru setelah migrasi menyimpan detail lengkap.
    await HistoryRepository(database).insert(
      entry(
        title: 'Karat',
        symptom: 'Bercak karat.',
        cause: 'Jamur.',
        recommendation: 'Kurangi lembap.',
        confidence: 88.0,
      ),
    );
    final detail = (await HistoryRepository(database).findAll())
        .firstWhere((e) => e.title == 'Karat');
    expect(detail.symptom, 'Bercak karat.');
    expect(detail.confidence, closeTo(88.0, 0.001));
  });

  test('daftar diurutkan dari yang terbaru', () async {
    final repository = HistoryRepository(database);
    await repository.insert(entry(title: 'Lama', createdAt: DateTime(2026, 1, 1)));
    await repository.insert(entry(title: 'Baru', createdAt: DateTime(2026, 5, 1)));
    await repository.insert(entry(title: 'Tengah', createdAt: DateTime(2026, 3, 1)));

    final titles = (await repository.findAll()).map((e) => e.title).toList();
    expect(titles, ['Baru', 'Tengah', 'Lama']);
  });

  test('menghapus entri berdasarkan id', () async {
    final repository = HistoryRepository(database);
    final saved = await repository.insert(entry());
    await repository.insert(entry(title: 'Karat'));

    await repository.deleteById(saved.id!);

    final rows = await repository.findAll();
    expect(rows, hasLength(1));
    expect(rows.single.title, 'Karat');
  });

  test('deleteAll mengosongkan tabel', () async {
    final repository = HistoryRepository(database);
    await repository.insert(entry());
    await repository.insert(entry(title: 'Karat'));

    await repository.deleteAll();

    expect(await repository.findAll(), isEmpty);
  });
}
