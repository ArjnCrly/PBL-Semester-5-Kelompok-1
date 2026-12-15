import 'package:dragoncare/screens/scan_flow.dart';
import 'package:dragoncare/services/api_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('friendlyApiErrorMessage', () {
    test('CONNECTION_ERROR di Web mengingatkan CORS dan status server', () {
      final msg = friendlyApiErrorMessage(
        ApiException('ClientException', code: 'CONNECTION_ERROR'),
        isWeb: true,
      );
      expect(msg, contains('CORS'));
      expect(msg, contains('server berjalan'));
    });

    test('CONNECTION_ERROR di mobile memberi pesan alamat backend', () {
      final msg = friendlyApiErrorMessage(
        ApiException('SocketException', code: 'CONNECTION_ERROR'),
        isWeb: false,
      );
      expect(msg, contains('Backend tidak aktif'));
      expect(msg, isNot(contains('Flask')));
    });

    test('NOT_DRAGON_FRUIT memberi pesan penolakan yang jelas', () {
      final msg = friendlyApiErrorMessage(
        ApiException('Raw backend error', code: 'NOT_DRAGON_FRUIT'),
        isWeb: false,
      );
      expect(msg, contains('bukan batang atau buah naga'));
    });
  });
}
