import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter/services.dart';
import 'package:onnxruntime/onnxruntime.dart';

/// Resultado de uma inferência: o código de cada espécie, a probabilidade
/// estimada e se ela passou do limiar de decisão (true = detectada).
/// As três listas têm o mesmo tamanho e a mesma ordem.
class InferenceResult {
  final List<String> species;
  final List<double> probabilities;
  final List<bool> detected;

  const InferenceResult({
    required this.species,
    required this.probabilities,
    required this.detected,
  });
}

/// Carrega o modelo ONNX e classifica as 5 espécies no próprio aparelho,
/// sem internet. Ao trocar o modelo por uma versão nova, mantenha o nome do
/// arquivo e o formato: entrada [1, 3, 128, 2363] e saída com 5 logits.
class InferenceService {
  static const _modelAsset = 'assets/models/efficientnet_b0_bce_best.onnx';
  static const _threshold = 0.5;
  static const _species = ['LEPPOD', 'DENMIN', 'PHYALB', 'PITAZU', 'PHYCUV'];

  OrtSession? _session;

  /// Inicia o ONNX Runtime e abre o modelo guardado nos assets do app.
  /// Deve ser chamada uma vez, antes do primeiro uso de [run].
  Future<void> init() async {
    OrtEnv.instance.init();
    final bytes = await rootBundle.load(_modelAsset);
    final modelBytes = bytes.buffer.asUint8List();
    final opts = OrtSessionOptions();
    _session = OrtSession.fromBuffer(modelBytes, opts);
  }

  /// Roda inferência a partir do tensor Float32 (3 × 128 × 2363) em ordem
  /// CHW e devolve as probabilidades por espécie. Libera da memória os
  /// tensores de entrada e de saída ao terminar.
  Future<InferenceResult> run(Float32List tensor) async {
    assert(_session != null, 'Chamar init() antes de run()');

    final inputTensor = _createInput(tensor);
    final inputs = {'input': inputTensor};
    final outputs = await _session!.runAsync(OrtRunOptions(), inputs);

    inputTensor.release();

    // Saída: logits shape [1, 5]
    final logits = (outputs?[0]?.value as List<List<double>>)[0];
    final result = _toResult(logits);

    for (final out in outputs ?? []) {
      out?.release();
    }
    return result;
  }

  /// Empacota o tensor no formato que o modelo espera: [batch, C, H, W],
  /// aqui com um único exemplo (batch = 1).
  OrtValueTensor _createInput(Float32List tensor) {
    return OrtValueTensor.createTensorWithDataList(
      tensor,
      [1, 3, 128, 2363],
    );
  }

  /// Converte os logits do modelo em probabilidades (sigmoide) e marca como
  /// detectada cada espécie com probabilidade igual ou acima do limiar.
  InferenceResult _toResult(List<double> logits) {
    final probs = logits.map(_sigmoid).toList();
    final detected = probs.map((p) => p >= _threshold).toList();
    return InferenceResult(
      species: _species,
      probabilities: probs,
      detected: detected,
    );
  }

  /// Função sigmoide: transforma um logit qualquer em probabilidade de 0 a 1.
  double _sigmoid(double x) => 1.0 / (1.0 + math.exp(-x));

  /// Libera a sessão do modelo e o ambiente do ONNX Runtime.
  void dispose() {
    _session?.release();
    OrtEnv.instance.release();
  }
}
