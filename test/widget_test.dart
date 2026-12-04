import 'package:dragoncare/utils/format.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('format tanggal dan jam sesuai tampilan aplikasi', () {
    final date = DateTime(2026, 10, 21, 14, 30);

    expect(formatTanggal(date), '21 Okt 2026');
    expect(formatJam(date), '14:30');
    expect(formatTanggalJamWib(date), '21 Okt 2026 • 14:30 WIB');
  });
}
