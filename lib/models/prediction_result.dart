/// Model data untuk respons `POST /api/predict`.
class ClassProbability {
  const ClassProbability({required this.className, required this.probability});

  final String className;
  final double probability;

  factory ClassProbability.fromJson(Map<String, dynamic> json) {
    return ClassProbability(
      className: json['class_name'] as String,
      probability: (json['probability'] as num).toDouble(),
    );
  }
}

class PredictionResult {
  const PredictionResult({
    required this.organ,
    required this.className,
    required this.classIndex,
    required this.confidence,
    required this.probabilities,
  });

  /// `batang` atau `buah`.
  final String organ;
  final String className;
  final int classIndex;

  /// Nilai 0..1 dari model.
  final double confidence;
  final List<ClassProbability> probabilities;

  factory PredictionResult.fromJson(Map<String, dynamic> json) {
    final rawProbabilities = json['probabilities'];
    return PredictionResult(
      organ: json['organ'] as String,
      className: json['class_name'] as String,
      classIndex: (json['class_index'] as num).toInt(),
      confidence: (json['confidence'] as num).toDouble(),
      probabilities: rawProbabilities is List
          ? rawProbabilities
                .whereType<Map<String, dynamic>>()
                .map(ClassProbability.fromJson)
                .toList(growable: false)
          : const [],
    );
  }
}
