import 'dart:convert';
import 'dart:typed_data';

import 'package:dragoncare/services/api_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  final imageBytes = Uint8List.fromList([1, 2, 3, 4]);

  test('membentuk multipart request dan memparse respons sukses', () async {
    late http.BaseRequest captured;

    final client = MockClient.streaming((request, bodyStream) async {
      captured = request;
      final body = await bodyStream.bytesToString();
      expect(body, contains('name="organ"'));
      expect(body, contains('batang'));
      expect(body, contains('name="image"'));
      expect(body, contains('filename="foto.jpg"'));

      return http.StreamedResponse(
        Stream.value(
          utf8.encode(
            jsonEncode({
              'success': true,
              'prediction': {
                'organ': 'batang',
                'class_name': 'Batang - Sehat',
                'class_index': 4,
                'confidence': 0.75,
                'probabilities': [
                  {'class_name': 'Batang - Sehat', 'probability': 0.75},
                  {'class_name': 'Batang - Kudis', 'probability': 0.25},
                ],
              },
              'message': 'Prediction completed',
            }),
          ),
        ),
        200,
        headers: {'content-type': 'application/json'},
      );
    });

    final service = ApiService(client: client);
    final result = await service.predict(
      imageBytes: imageBytes,
      filename: 'foto.jpg',
      organ: 'batang',
    );

    expect(captured.method, 'POST');
    expect(captured.url.path, '/api/predict');
    expect(captured.headers['content-type'], contains('multipart/form-data'));
    expect(result.className, 'Batang - Sehat');
    expect(result.confidence, 0.75);
    expect(result.probabilities.length, 2);
  });

  test('mengubah respons error backend menjadi ApiException', () async {
    final client = MockClient((request) async {
      return http.Response(
        jsonEncode({
          'success': false,
          'error': {
            'code': 'INVALID_IMAGE',
            'message': 'Uploaded file is not a valid image',
          },
        }),
        400,
        headers: {'content-type': 'application/json'},
      );
    });

    final service = ApiService(client: client);
    await expectLater(
      service.predict(
        imageBytes: imageBytes,
        filename: 'rusak.jpg',
        organ: 'buah',
      ),
      throwsA(
        isA<ApiException>()
            .having((e) => e.code, 'code', 'INVALID_IMAGE')
            .having((e) => e.statusCode, 'statusCode', 400),
      ),
    );
  });

  test('menggunakan nama file fallback bila nama file dari kamera web kosong', () async {
    late http.BaseRequest captured;

    final client = MockClient.streaming((request, bodyStream) async {
      captured = request;
      final body = await bodyStream.bytesToString();
      expect(body, contains('filename="capture.jpg"'));

      return http.StreamedResponse(
        Stream.value(
          utf8.encode(
            jsonEncode({
              'success': true,
              'prediction': {
                'organ': 'buah',
                'class_name': 'Buah - Sehat',
                'class_index': 2,
                'confidence': 0.91,
                'probabilities': const [],
              },
              'message': 'Prediction completed',
            }),
          ),
        ),
        200,
        headers: {'content-type': 'application/json'},
      );
    });

    final service = ApiService(client: client);
    final result = await service.predict(
      imageBytes: imageBytes,
      filename: '   ',
      organ: 'buah',
    );
    expect(captured.method, 'POST');
    expect(result.className, 'Buah - Sehat');
  });

  test('memetakan respons gatekeeper NOT_DRAGON_FRUIT menjadi ApiException 422', () async {
    final client = MockClient((request) async {
      return http.Response(
        jsonEncode({
          'success': false,
          'error': {
            'code': 'NOT_DRAGON_FRUIT',
            'message': 'Gambar tidak terdeteksi sebagai batang atau buah naga.',
          },
        }),
        422,
        headers: {'content-type': 'application/json'},
      );
    });

    final service = ApiService(client: client);
    await expectLater(
      service.predict(
        imageBytes: imageBytes,
        filename: 'random.jpg',
        organ: 'batang',
      ),
      throwsA(
        isA<ApiException>()
            .having((e) => e.code, 'code', 'NOT_DRAGON_FRUIT')
            .having((e) => e.statusCode, 'statusCode', 422),
      ),
    );
  });

  test('menangani respons yang bukan JSON', () async {
    final client = MockClient((request) async {
      return http.Response('<html>error</html>', 502);
    });

    final service = ApiService(client: client);
    await expectLater(
      service.predict(
        imageBytes: imageBytes,
        filename: 'foto.jpg',
        organ: 'batang',
      ),
      throwsA(
        isA<ApiException>().having((e) => e.code, 'code', 'INVALID_RESPONSE'),
      ),
    );
  });
}
