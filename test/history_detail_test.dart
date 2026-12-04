import 'package:dragoncare/data/history_repository.dart';
import 'package:dragoncare/models/diagnosis.dart';
import 'package:dragoncare/models/history_entry.dart';
import 'package:dragoncare/models/plant_organ.dart';
import 'package:dragoncare/screens/history_detail_screen.dart';
import 'package:dragoncare/screens/history_screen.dart';
import 'package:dragoncare/state/history_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Repository palsu untuk pengujian UI.
///
/// `testWidgets` berjalan di zona *fake async*, sehingga I/O SQLite yang
/// sesungguhnya tidak akan pernah selesai di dalamnya. Repository ini
/// menyelesaikan semua operasi tanpa I/O nyata; SQLite yang asli tetap diuji
/// di `history_repository_test.dart`.
class FakeHistoryRepository implements HistoryRepository {
  final List<HistoryEntry> rows = [];
  int _nextId = 1;

  @override
  Future<List<HistoryEntry>> findAll() async => List.of(rows);

  @override
  Future<HistoryEntry> insert(HistoryEntry entry) async {
    final saved = entry.withId(_nextId++);
    rows.add(saved);
    return saved;
  }

  @override
  Future<void> deleteById(int id) async {
    rows.removeWhere((e) => e.id == id);
  }

  @override
  Future<void> deleteAll() async => rows.clear();
}

void main() {
  late FakeHistoryRepository repository;

  setUp(() async {
    repository = FakeHistoryRepository();
    await HistoryStore.instance.detachForTest();
  });

  tearDown(() async {
    await HistoryStore.instance.detachForTest();
  });

  Diagnosis sampleDiagnosis() => Diagnosis(
        name: 'Batang - Busuk Batang',
        confidence: 94.5,
        symptom: 'Bercak lunak meluas pada batang.',
        cause: 'Kelembapan tinggi & infeksi jamur.',
        recommendation: 'Potong bagian busuk dan kurangi intensitas air.',
        organ: PlantOrgan.batang,
        imagePath: 'assets/images/batang_sakit.jpg',
        time: DateTime(2026, 10, 21, 14, 30),
      );

  Future<void> pumpDetail(WidgetTester tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final entry = HistoryStore.instance.entries.single;
    await tester.pumpWidget(
      MaterialApp(home: HistoryDetailScreen(entry: entry)),
    );
    await tester.pump();
  }

  testWidgets('detail menampilkan isi diagnosis lengkap', (tester) async {
    await HistoryStore.instance.init(repository: repository);
    await HistoryStore.instance.addFromDiagnosis(sampleDiagnosis());
    await pumpDetail(tester);

    expect(find.text('Busuk Batang'), findsOneWidget);
    expect(find.text('Perlu Ditangani'), findsOneWidget);
    expect(find.text('Gejala Terdeteksi'), findsOneWidget);
    expect(find.text('Bercak lunak meluas pada batang.'), findsOneWidget);
    expect(find.text('Penyebab'), findsOneWidget);
    expect(find.text('Kelembapan tinggi & infeksi jamur.'), findsOneWidget);
    expect(find.text('Rekomendasi Penanganan'), findsOneWidget);
    expect(
      find.text('Potong bagian busuk dan kurangi intensitas air.'),
      findsOneWidget,
    );
    expect(find.text('94.5%'), findsOneWidget);
    expect(find.text('Plot B-14'), findsOneWidget);
    expect(find.text('Batang'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('detail entri lama menjelaskan diagnosis tidak tersimpan', (
    tester,
  ) async {
    await HistoryStore.instance.init(repository: repository);
    await repository.insert(
      HistoryEntry(
        title: 'Karat',
        status: HistoryStatus.needsTreatment,
        createdAt: DateTime(2026, 9, 1, 8, 0),
        location: 'Plot B-14',
        imagePath: 'assets/images/batang_sakit.jpg',
      ),
    );
    await HistoryStore.instance.init(repository: repository);
    await pumpDetail(tester);

    expect(
      find.textContaining('disimpan sebelum detail diagnosis'),
      findsOneWidget,
    );
    expect(find.text('Gejala Terdeteksi'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tombol hapus meminta konfirmasi lalu menghapus dari penyimpanan', (
    tester,
  ) async {
    await HistoryStore.instance.init(repository: repository);
    await HistoryStore.instance.addFromDiagnosis(sampleDiagnosis());
    expect(repository.rows, hasLength(1));

    await pumpDetail(tester);
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('delete-history')),
      300,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('delete-history')));
    await tester.pumpAndSettle();

    // Dialog konfirmasi tampil, data belum terhapus.
    expect(find.text('Hapus riwayat ini?'), findsOneWidget);
    expect(repository.rows, hasLength(1));

    await tester.tap(find.byKey(const ValueKey('confirm-delete')));
    await tester.pumpAndSettle();

    expect(repository.rows, isEmpty);
    expect(HistoryStore.instance.entries, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('menekan Batal tidak menghapus apa pun', (tester) async {
    await HistoryStore.instance.init(repository: repository);
    await HistoryStore.instance.addFromDiagnosis(sampleDiagnosis());

    await pumpDetail(tester);
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('delete-history')),
      300,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('delete-history')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();

    expect(repository.rows, hasLength(1));
    expect(HistoryStore.instance.entries, hasLength(1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('kartu riwayat membuka layar detail', (tester) async {
    await HistoryStore.instance.init(repository: repository);
    await HistoryStore.instance.addFromDiagnosis(sampleDiagnosis());

    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: HistoryScreen())),
    );
    await tester.pump();

    await tester.tap(find.text('Busuk Batang'));
    await tester.pumpAndSettle();

    expect(find.text('Detail Riwayat'), findsOneWidget);
    expect(find.text('Gejala Terdeteksi'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
