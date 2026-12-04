import 'dart:io';
import 'dart:typed_data';

import 'package:dragoncare/data/app_database.dart';
import 'package:dragoncare/data/history_repository.dart';
import 'package:dragoncare/models/diagnosis.dart';
import 'package:dragoncare/models/history_entry.dart';
import 'package:dragoncare/models/plant_organ.dart';
import 'package:dragoncare/models/prediction_result.dart';
import 'package:dragoncare/state/history_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  late Directory tempDir;
  late AppDatabase database;
  late HistoryRepository repository;

  setUp(() async {
    tempDir = Directory.systemTemp.createTempSync('dragoncare_store_test');
    database = AppDatabase(
      factory: databaseFactoryFfi,
      path: p.join(tempDir.path, 'store.db'),
    );
    repository = HistoryRepository(database);

    await HistoryStore.instance.detachForTest();
  });

  tearDown(() async {
    await HistoryStore.instance.detachForTest();
    await database.close();
    if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
  });

  Diagnosis sampleDiagnosis({
    String name = 'Batang - Sehat',
    PlantOrgan? organ,
  }) =>
      Diagnosis(
        name: name,
        confidence: 99.4,
        symptom: 'Tidak ada gejala.',
        cause: 'Tidak ada indikasi penyakit.',
        recommendation: 'Lanjutkan perawatan rutin.',
        organ: organ,
        imagePath: '/tmp/foto.jpg',
        time: DateTime.now(),
      );

  test('riwayat awal kosong dan penghitung mingguan nol', () async {
    await HistoryStore.instance.init(repository: repository);

    expect(HistoryStore.instance.entries, isEmpty);
    expect(HistoryStore.instance.weeklyScans, 0);
    expect(HistoryStore.instance.isPersistent, isTrue);
  });

  test('hasil scan tersimpan ke SQLite dan terbaca lagi setelah restart',
      () async {
    await HistoryStore.instance.init(repository: repository);
    await HistoryStore.instance.addFromDiagnosis(
      sampleDiagnosis(organ: PlantOrgan.batang),
    );

    expect(HistoryStore.instance.entries, hasLength(1));
    expect(HistoryStore.instance.weeklyScans, 1);

    // Simulasikan aplikasi ditutup lalu dibuka kembali: state di memori
    // dikosongkan, lalu dimuat ulang dari database yang sama.
    await HistoryStore.instance.detachForTest();
    expect(HistoryStore.instance.entries, isEmpty);

    await HistoryStore.instance.init(repository: repository);

    final entries = HistoryStore.instance.entries;
    expect(entries, hasLength(1));
    expect(entries.single.title, 'Sehat');
    expect(entries.single.status, HistoryStatus.healthy);
    expect(entries.single.location, HistoryStore.defaultLocation);
    expect(entries.single.organ, PlantOrgan.batang);
    expect(entries.single.id, isNotNull);
  });

  test('organ buah ikut tersimpan agar bisa dibedakan dari batang', () async {
    await HistoryStore.instance.init(repository: repository);
    await HistoryStore.instance.addFromDiagnosis(
      sampleDiagnosis(name: 'Buah - Sehat', organ: PlantOrgan.buah),
    );

    // Judulnya sama ("Sehat"), tapi organ membedakan keduanya.
    final saved = HistoryStore.instance.entries.single;
    expect(saved.title, 'Sehat');
    expect(saved.organ, PlantOrgan.buah);
  });

  test('alur nyata: respons API -> Diagnosis -> SQLite menyimpan organ',
      () async {
    // Bentuk respons asli dari POST /api/predict.
    final result = PredictionResult.fromJson({
      'organ': 'buah',
      'class_name': 'Buah - Busuk Hitam',
      'class_index': 0,
      'confidence': 0.9816,
      'probabilities': [
        {'class_name': 'Buah - Busuk Hitam', 'probability': 0.9816},
      ],
    });

    await HistoryStore.instance.init(repository: repository);
    await HistoryStore.instance.addFromDiagnosis(
      Diagnosis.fromPrediction(
        result,
        imageBytes: Uint8List.fromList([9, 9, 9]),
        imagePath: '/tmp/buah.jpg',
      ),
    );

    // Baca langsung dari database, bukan dari cache memori.
    final row = (await repository.findAll()).single;
    expect(row.title, 'Busuk Hitam');
    expect(row.organ, PlantOrgan.buah);
    expect(row.status, HistoryStatus.needsTreatment);
    expect(row.imageBytes, Uint8List.fromList([9, 9, 9]));

    // Detail diagnosis ikut tersimpan agar layar detail bisa menampilkannya.
    expect(row.symptom, isNotNull);
    expect(row.cause, isNotNull);
    expect(row.recommendation, isNotNull);
    expect(row.confidence, closeTo(98.16, 0.01));
  });

  test('diagnosis tanpa organ tersimpan dengan organ null', () async {
    await HistoryStore.instance.init(repository: repository);
    await HistoryStore.instance.addFromDiagnosis(sampleDiagnosis());

    expect(HistoryStore.instance.entries.single.organ, isNull);
  });

  test('status penyakit yang tidak sehat disimpan sebagai perlu penanganan',
      () async {
    await HistoryStore.instance.init(repository: repository);
    await HistoryStore.instance.addFromDiagnosis(
      sampleDiagnosis(name: 'Buah - Busuk Hitam'),
    );

    expect(HistoryStore.instance.entries.single.title, 'Busuk Hitam');
    expect(
      HistoryStore.instance.entries.single.status,
      HistoryStatus.needsTreatment,
    );
  });

  test('clear menghapus riwayat dari database', () async {
    await HistoryStore.instance.init(repository: repository);
    await HistoryStore.instance.addFromDiagnosis(sampleDiagnosis());

    await HistoryStore.instance.clear();

    expect(HistoryStore.instance.entries, isEmpty);
    expect(await repository.findAll(), isEmpty);
  });
}
