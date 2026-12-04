import 'dart:io';

import 'package:sqflite/sqflite.dart' as sqflite;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Factory SQLite untuk platform non-web.
///
/// - Android dan iOS memakai plugin `sqflite` resmi.
/// - Desktop (Linux/Windows/macOS) memakai `sqflite_common_ffi`, yaitu
///   implementasi SQLite yang sama lewat FFI. Dipakai agar aplikasi bisa
///   dijalankan di desktop untuk pengembangan tanpa mengubah kode database.
DatabaseFactory get platformDatabaseFactory {
  if (Platform.isAndroid || Platform.isIOS) {
    return sqflite.databaseFactory;
  }
  sqfliteFfiInit();
  return databaseFactoryFfi;
}
