import 'package:sqflite_common/sqlite_api.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

/// Factory SQLite untuk Flutter Web.
///
/// `sqflite` tidak mendukung browser, jadi web memakai SQLite yang
/// dikompilasi ke WebAssembly (`sqflite_common_ffi_web`). Datanya tetap
/// berupa database SQLite sungguhan dengan tabel dan query yang sama;
/// berkas database disimpan browser di IndexedDB.
///
/// Berkas `web/sqlite3.wasm` dan `web/sqflite_sw.js` dihasilkan sekali
/// dengan `dart run sqflite_common_ffi_web:setup`.
DatabaseFactory get platformDatabaseFactory => databaseFactoryFfiWeb;
