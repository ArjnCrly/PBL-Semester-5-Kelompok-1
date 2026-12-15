import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../models/prediction_result.dart';

/// Error terstruktur dari backend atau jaringan.
class ApiException implements Exception {
  ApiException(this.message, {this.code, this.statusCode});

  final String message;
  final String? code;
  final int? statusCode;

  @override
  String toString() => message;
}

/// Service komunikasi dengan Flask API.
class ApiService {
  ApiService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Future<PredictionResult> predict({
    required Uint8List imageBytes,
    required String filename,
    required String organ,
  }) async {
    final request = http.MultipartRequest(
      'POST',
      ApiConfig.endpoint('/api/predict'),
    );
    final safeFilename = filename.trim().isEmpty ? 'capture.jpg' : filename;
    request.fields['organ'] = organ;
    request.files.add(
      http.MultipartFile.fromBytes('image', imageBytes, filename: safeFilename),
    );

    try {
      final streamed = await _client
          .send(request)
          .timeout(ApiConfig.requestTimeout);
      final response = await http.Response.fromStream(streamed);

      final Map<String, dynamic> body;
      try {
        body = jsonDecode(response.body) as Map<String, dynamic>;
      } on FormatException {
        throw ApiException(
          'Respons backend tidak valid.',
          code: 'INVALID_RESPONSE',
          statusCode: response.statusCode,
        );
      }

      if (response.statusCode == 200 && body['success'] == true) {
        final prediction = body['prediction'];
        if (prediction is! Map<String, dynamic>) {
          throw ApiException(
            'Respons backend tidak berisi hasil prediksi.',
            code: 'INVALID_RESPONSE',
            statusCode: response.statusCode,
          );
        }
        return PredictionResult.fromJson(prediction);
      }

      final error = body['error'];
      final code = error is Map<String, dynamic>
          ? error['code'] as String?
          : null;
      final message = error is Map<String, dynamic>
          ? error['message'] as String?
          : null;
      throw ApiException(
        message ?? 'Prediksi gagal (HTTP ${response.statusCode}).',
        code: code,
        statusCode: response.statusCode,
      );
    } on TimeoutException {
      throw ApiException(
        'Permintaan melebihi batas waktu. Periksa koneksi ke backend.',
        code: 'TIMEOUT',
      );
    } on http.ClientException {
      throw ApiException(
        'Tidak dapat terhubung ke backend di ${ApiConfig.baseUrl}.',
        code: 'CONNECTION_ERROR',
      );
    }
  }

  void dispose() => _client.close();
}
