import '../services/inference_service.dart';

/// Nomes científicos das 5 espécies-alvo, na mesma ordem do treino/saída do modelo.
const Map<String, String> speciesScientificNames = {
  'LEPPOD': 'Leptodactylus podicipinus',
  'DENMIN': 'Dendropsophus minutus',
  'PHYALB': 'Physalaemus albonotatus',
  'PITAZU': 'Pithecopus azureus',
  'PHYCUV': 'Physalaemus cuvieri',
};

/// Um registro de detecção salvo no histórico local: resultado da inferência
/// + quando e onde (se a localização foi concedida) a gravação foi feita.
class Detection {
  final DateTime timestamp;
  final List<String> species;
  final List<double> probabilities;
  final List<bool> detected;
  final double? latitude;
  final double? longitude;

  const Detection({
    required this.timestamp,
    required this.species,
    required this.probabilities,
    required this.detected,
    this.latitude,
    this.longitude,
  });

  /// Cria o registro a partir do resultado de uma inferência, juntando a
  /// data/hora da gravação e, se houver, as coordenadas.
  factory Detection.fromResult(
    InferenceResult result, {
    required DateTime timestamp,
    double? latitude,
    double? longitude,
  }) {
    return Detection(
      timestamp: timestamp,
      species: result.species,
      probabilities: result.probabilities,
      detected: result.detected,
      latitude: latitude,
      longitude: longitude,
    );
  }

  /// Verdadeiro quando o registro tem latitude e longitude.
  bool get hasLocation => latitude != null && longitude != null;

  /// Códigos das espécies detectadas (acima do limiar), na ordem do modelo.
  List<String> get detectedCodes => [
        for (int i = 0; i < species.length; i++)
          if (detected[i]) species[i],
      ];

  /// Código de maior probabilidade — usado em resumos (ex.: painel do mapa).
  String get topSpecies {
    int best = 0;
    for (int i = 1; i < probabilities.length; i++) {
      if (probabilities[i] > probabilities[best]) best = i;
    }
    return species[best];
  }

  /// Maior probabilidade entre as espécies (0 se a lista estiver vazia).
  double get topProbability => probabilities.isEmpty
      ? 0
      : probabilities.reduce((a, b) => a > b ? a : b);

  /// Converte o registro em um mapa JSON, para guardar no armazenamento local.
  Map<String, dynamic> toJson() => {
        'timestamp': timestamp.toIso8601String(),
        'species': species,
        'probabilities': probabilities,
        'detected': detected,
        'latitude': latitude,
        'longitude': longitude,
      };

  /// Reconstrói um registro a partir do JSON guardado. Latitude e longitude
  /// ausentes viram nulas, então registros antigos sem coordenada continuam válidos.
  factory Detection.fromJson(Map<String, dynamic> json) => Detection(
        timestamp: DateTime.parse(json['timestamp'] as String),
        species: List<String>.from(json['species'] as List),
        probabilities: (json['probabilities'] as List)
            .map((e) => (e as num).toDouble())
            .toList(),
        detected: List<bool>.from(json['detected'] as List),
        latitude: (json['latitude'] as num?)?.toDouble(),
        longitude: (json['longitude'] as num?)?.toDouble(),
      );
}
