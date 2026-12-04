import 'package:dragoncare/screens/onboarding_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> pumpAt(WidgetTester tester, Size size) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const MaterialApp(home: OnboardingScreen()));
    await tester.pump();
  }

  testWidgets('onboarding tampil tanpa overflow di layar kecil', (
    tester,
  ) async {
    await pumpAt(tester, const Size(360, 640));

    expect(find.text('Deteksi Penyakit'), findsOneWidget);
    expect(find.text('Tips Perawatan'), findsOneWidget);
    expect(find.text('Edukasi Penyakit'), findsOneWidget);
    expect(find.text('Mulai Sekarang'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('onboarding tampil tanpa overflow di layar besar', (
    tester,
  ) async {
    await pumpAt(tester, const Size(430, 932));

    expect(find.text('Mulai Sekarang'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tombol Mulai Sekarang membuka halaman utama', (tester) async {
    await pumpAt(tester, const Size(430, 932));

    await tester.tap(find.text('Mulai Sekarang'));
    // Halaman utama punya animasi berulang, jadi tidak memakai pumpAndSettle.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Mulai Sekarang'), findsNothing);
  });
}
