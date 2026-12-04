import 'dart:typed_data';

import 'package:dragoncare/models/diagnosis.dart';
import 'package:dragoncare/models/plant_organ.dart';
import 'package:dragoncare/models/prediction_result.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  /// Contoh respons nyata dari `POST /api/predict`.
  PredictionResult result({String organ = 'batang', String name = 'Batang - Sehat'}) {
    return PredictionResult.fromJson({
      'organ': organ,
      'class_name': name,
      'class_index': 4,
      'confidence': 0.9944,
      'probabilities': [
        {'class_name': name, 'probability': 0.9944},
      ],
    });
  }

  Diagnosis build(PredictionResult r) => Diagnosis.fromPrediction(
        r,
        imageBytes: Uint8List.fromList([1, 2, 3]),
        imagePath: '/tmp/foto.jpg',
      );

  test('organ batang dari API dipetakan ke PlantOrgan.batang', () {
    expect(build(result(organ: 'batang')).organ, PlantOrgan.batang);
  });

  test('organ buah dari API dipetakan ke PlantOrgan.buah', () {
    expect(
      build(result(organ: 'buah', name: 'Buah - Busuk Hitam')).organ,
      PlantOrgan.buah,
    );
  });

  test('organ tak dikenal tidak membuat diagnosis gagal dibuat', () {
    final diagnosis = build(result(organ: 'daun', name: 'Batang - Sehat'));

    expect(diagnosis.organ, isNull);
    expect(diagnosis.name, 'Batang - Sehat');
  });

  test('confidence API 0..1 dikonversi menjadi persen', () {
    expect(build(result()).confidence, closeTo(99.44, 0.001));
  });
}
