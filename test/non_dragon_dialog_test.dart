import 'package:dragoncare/widgets/non_dragon_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('dialog penolakan non-buah-naga tampil dan bisa ditutup', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => showNonDragonDialog(
                context,
                message: 'Gambar tidak terdeteksi sebagai batang atau buah naga.',
              ),
              child: const Text('Buka'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Buka'));
    await tester.pumpAndSettle();

    expect(find.text('Objek Bukan Buah Naga'), findsOneWidget);
    expect(
      find.text('Gambar tidak terdeteksi sebagai batang atau buah naga.'),
      findsOneWidget,
    );
    expect(find.text('Foto Ulang'), findsOneWidget);

    await tester.tap(find.text('Foto Ulang'));
    await tester.pumpAndSettle();

    expect(find.text('Objek Bukan Buah Naga'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
