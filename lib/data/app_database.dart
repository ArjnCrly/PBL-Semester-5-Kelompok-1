import 'package:path/path.dart' as p;
import 'package:sqflite_common/sqlite_api.dart';

import 'database_factory_stub.dart'
    if (dart.library.io) 'database_factory_io.dart'
    if (dart.library.js_interop) 'database_factory_web.dart';

/// Pengelola koneksi database SQLite aplikasi.
///
/// Satu instance dipakai bersama seluruh aplikasi ([AppDatabase.instance]).
/// Koneksi dibuka sekali, lalu dipakai ulang agar tidak ada pembukaan
/// berkas database berulang di setiap operasi.
///
/// Konstruktor dengan parameter `factory` dan `path` disediakan untuk
/// pengujian, sehingga test dapat memakai database sementara di memori
/// tanpa menyentuh berkas milik aplikasi.
class AppDatabase {
  AppDatabase({DatabaseFactory? factory, String? path})
      : _factory = factory,
        _path = path;

  static final AppDatabase instance = AppDatabase();

  /// Nama berkas database di direktori database platform.
  static const fileName = 'dragoncare.db';

  /// Versi skema. Naikkan bila tabel/kolom berubah, lalu tambahkan langkah
  /// migrasi di [onUpgrade].
  ///
  /// Riwayat versi:
  /// - v1: tabel `history_entries`
  /// - v2: kolom `organ` untuk membedakan hasil scan batang dan buah
  /// - v3: kolom `symptom`, `cause`, `recommendation`, dan `confidence`
  ///   agar layar detail riwayat bisa menampilkan isi diagnosis lengkap
  static const schemaVersion = 3;

  final DatabaseFactory? _factory;
  final String? _path;

  Database? _db;

  /// Membuka koneksi database (atau mengembalikan yang sudah terbuka).
  Future<Database> get database async => _db ??= await _open();

  Future<Database> _open() async {
    final factory = _factory ?? platformDatabaseFactory;
    final path = _path ?? p.join(await factory.getDatabasesPath(), fileName);

    return factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: schemaVersion,
        onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
        onCreate: (db, version) async => _createSchema(db),
        onUpgrade: _upgrade,
      ),
    );
  }

  /// Menutup koneksi. Dipakai saat pengujian dan saat aplikasi dibersihkan.
  Future<void> close() async {
    await _db?.close();
    _db = null;
  }

  Future<void> _createSchema(Database db) async {
    await db.execute('''
      CREATE TABLE history_entries (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        status TEXT NOT NULL,
        created_at INTEGER NOT NULL,
        location TEXT NOT NULL,
        organ TEXT,
        symptom TEXT,
        cause TEXT,
        recommendation TEXT,
        confidence REAL,
        image_path TEXT,
        image_bytes BLOB
      )
    ''');

    await db.execute('''
      CREATE INDEX idx_history_created_at
        ON history_entries (created_at DESC)
    ''');
  }

  Future<void> _upgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      // Kolom `organ` dibiarkan NULL untuk data lama: judul entri versi 1
      // sudah dipotong ("Batang - Sehat" menjadi "Sehat"), sehingga organ
      // tidak bisa diketahui lagi tanpa menebak.
      await db.execute('ALTER TABLE history_entries ADD COLUMN organ TEXT');
    }
    if (oldVersion < 3) {
      // Kolom detail diagnosis dibiarkan NULL untuk data lama: isinya tidak
      // pernah disimpan pada versi sebelumnya, jadi tidak bisa dipulihkan.
      await db.execute('ALTER TABLE history_entries ADD COLUMN symptom TEXT');
      await db.execute('ALTER TABLE history_entries ADD COLUMN cause TEXT');
      await db.execute(
        'ALTER TABLE history_entries ADD COLUMN recommendation TEXT',
      );
      await db.execute('ALTER TABLE history_entries ADD COLUMN confidence REAL');
    }
  }
}
