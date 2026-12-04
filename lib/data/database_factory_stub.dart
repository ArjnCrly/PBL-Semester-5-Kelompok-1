import 'package:sqflite_common/sqlite_api.dart';

/// Dipakai pada platform yang tidak punya implementasi SQLite.
///
/// Dalam praktiknya berkas ini tidak pernah dipakai karena Android/iOS
/// memakai `sqflite`, desktop memakai FFI, dan web memakai SQLite WASM.
/// Berkas ini hanya menjaga agar proyek tetap bisa dikompilasi jika suatu
/// saat ada target platform baru.
DatabaseFactory get platformDatabaseFactory {
  throw UnsupportedError(
    'Platform ini belum memiliki implementasi SQLite. '
    'Tambahkan factory sqflite yang sesuai.',
  );
}
