import 'package:dragoncare/models/diagnosis.dart';
import 'package:dragoncare/models/plant_organ.dart';
import 'package:dragoncare/screens/history_screen.dart';
import 'package:dragoncare/state/history_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUp(() async {
    // Setiap test mulai dari state bersih tanpa database.
    await HistoryStore.instance.detachForTest();
  });

  Future<void> pumpHistory(WidgetTester tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: HistoryScreen())),
    );
    await tester.pump();
  }

  Diagnosis sampleDiagnosis() => Diagnosis(
        name: 'Batang - Busuk Batang',
        confidence: 94.5,
        symptom: 'Bercak lunak meluas pada batang.',
        cause: 'Kelembapan tinggi & infeksi jamur.',
        recommendation: 'Potong bagian busuk dan kurangi intensitas air.',
        imagePath: 'assets/images/batang_sakit.jpg',
        time: DateTime(2026, 10, 21, 14, 30),
      );

  testWidgets('riwayat kosong menampilkan empty state, bukan data contoh', (
    tester,
  ) async {
    await pumpHistory(tester);

    expect(find.text('Belum ada riwayat scan'), findsOneWidget);
    expect(
      find.text('Hasil scan batang atau buah naga akan muncul di sini.'),
      findsOneWidget,
    );

    // Tidak boleh ada kartu riwayat palsu.
    expect(find.text('Optimal'), findsNothing);
    expect(find.text('Baris Utama 04'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('hasil scan yang tersimpan muncul di daftar riwayat', (
    tester,
  ) async {
    await HistoryStore.instance.addFromDiagnosis(sampleDiagnosis());
    await pumpHistory(tester);

    expect(find.text('Belum ada riwayat scan'), findsNothing);
    expect(find.text('Busuk Batang'), findsOneWidget);
    expect(find.text('21 Okt 2026 • Plot B-14'), findsOneWidget);
    // "Perlu Ditangani" muncul dua kali: sebagai chip filter dan badge kartu.
    expect(find.text('Perlu Ditangani'), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('filter tanpa hasil menampilkan pesan khusus', (tester) async {
    await HistoryStore.instance.addFromDiagnosis(sampleDiagnosis());
    await pumpHistory(tester);

    // Data sudah ada, tetapi tidak ada yang berstatus sehat.
    await tester.tap(find.byKey(const ValueKey('filter-healthy')));
    await tester.pump();

    expect(find.text('Tidak ada catatan pada filter ini'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('filter Perlu Ditangani hanya menampilkan catatan sakit', (
    tester,
  ) async {
    await HistoryStore.instance.addFromDiagnosis(
      Diagnosis(
        name: 'Batang - Sehat',
        confidence: 99.0,
        symptom: '-',
        cause: '-',
        recommendation: '-',
        imagePath: 'assets/images/batang_sakit.jpg',
        time: DateTime(2026, 10, 22, 9, 0),
      ),
    );
    await HistoryStore.instance.addFromDiagnosis(sampleDiagnosis());
    await pumpHistory(tester);

    await tester.tap(find.byKey(const ValueKey('filter-needs-treatment')));
    await tester.pump();

    expect(find.text('Busuk Batang'), findsOneWidget);
    // Kartu "Sehat" tersaring, hanya chip filternya yang tersisa.
    expect(find.text('Optimal'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('filter Sehat menyisakan hanya catatan sehat', (tester) async {
    await HistoryStore.instance.addFromDiagnosis(
      Diagnosis(
        name: 'Batang - Sehat',
        confidence: 99.0,
        symptom: '-',
        cause: '-',
        recommendation: '-',
        imagePath: 'assets/images/batang_sakit.jpg',
        time: DateTime(2026, 10, 22, 9, 0),
      ),
    );
    await HistoryStore.instance.addFromDiagnosis(sampleDiagnosis());
    await pumpHistory(tester);

    await tester.tap(find.byKey(const ValueKey('filter-healthy')));
    await tester.pump();

    expect(find.text('Optimal'), findsOneWidget);
    expect(find.text('Busuk Batang'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('filter organ hanya menampilkan catatan organ tersebut', (
    tester,
  ) async {
    await HistoryStore.instance.addFromDiagnosis(
      Diagnosis(
        name: 'Batang - Karat',
        confidence: 90.0,
        symptom: '-',
        cause: '-',
        recommendation: '-',
        organ: PlantOrgan.batang,
        imagePath: 'assets/images/batang_sakit.jpg',
        time: DateTime(2026, 10, 22, 9, 0),
      ),
    );
    await HistoryStore.instance.addFromDiagnosis(
      Diagnosis(
        name: 'Buah - Busuk Hitam',
        confidence: 91.0,
        symptom: '-',
        cause: '-',
        recommendation: '-',
        organ: PlantOrgan.buah,
        imagePath: 'assets/images/batang_sakit.jpg',
        time: DateTime(2026, 10, 23, 9, 0),
      ),
    );
    await pumpHistory(tester);

    await tester.tap(find.byKey(const ValueKey('organ-buah')));
    await tester.pump();

    expect(find.text('Busuk Hitam'), findsOneWidget);
    expect(find.text('Karat'), findsNothing);
    expect(tester.takeException(), isNull);

    // Kembali ke semua organ.
    await tester.tap(find.byKey(const ValueKey('organ-all')));
    await tester.pump();

    expect(find.text('Karat'), findsOneWidget);
    expect(find.text('Busuk Hitam'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('filter organ kosong menampilkan pesan khusus', (tester) async {
    // Entri lama tanpa organ tidak boleh muncul saat filter organ dipilih.
    await HistoryStore.instance.addFromDiagnosis(sampleDiagnosis());
    await pumpHistory(tester);

    await tester.tap(find.byKey(const ValueKey('organ-batang')));
    await tester.pump();

    expect(find.text('Tidak ada catatan pada filter ini'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tombol hapus semua meminta konfirmasi sebelum menghapus', (
    tester,
  ) async {
    await HistoryStore.instance.addFromDiagnosis(sampleDiagnosis());
    await pumpHistory(tester);

    await tester.tap(find.byKey(const ValueKey('clear-all-history')));
    await tester.pumpAndSettle();

    expect(find.text('Hapus semua riwayat?'), findsOneWidget);
    // Belum terhapus selama dialog masih terbuka.
    expect(HistoryStore.instance.entries, hasLength(1));

    await tester.tap(find.byKey(const ValueKey('confirm-clear-all')));
    await tester.pumpAndSettle();

    expect(HistoryStore.instance.entries, isEmpty);
    expect(find.text('Belum ada riwayat scan'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Batal pada hapus semua tidak menghapus apa pun', (tester) async {
    await HistoryStore.instance.addFromDiagnosis(sampleDiagnosis());
    await pumpHistory(tester);

    await tester.tap(find.byKey(const ValueKey('clear-all-history')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();

    expect(HistoryStore.instance.entries, hasLength(1));
    expect(find.text('Busuk Batang'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
