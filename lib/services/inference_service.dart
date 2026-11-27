import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter/services.dart';
import 'package:onnxruntime/onnxruntime.dart';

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

class InferenceService {
  static const _modelAsset = 'assets/models/efficientnet_b0_bce_best.onnx';
  static const _threshold = 0.5;
  static const _species = ['LEPPOD', 'DENMIN', 'PHYALB', 'PITAZU', 'PHYCUV'];

  OrtSession? _session;

  Future<void> init() async {
    OrtEnv.instance.init();
    final bytes = await rootBundle.load(_modelAsset);
    final modelBytes = bytes.buffer.asUint8List();
    final opts = OrtSessionOptions();
    _session = OrtSession.fromBuffer(modelBytes, opts);
  }

  /// Roda inferência a partir do tensor Float32 (3 × 128 × 2363) em ordem CHW.
  Future<InferenceResult> run(Float32List tensor) async {
    assert(_session != null, 'Chamar init() antes de run()');

    // OrtValueTensor espera shape [batch, C, H, W]
    final inputTensor = OrtValueTensor.createTensorWithDataList(
      tensor,
      [1, 3, 128, 2363],
    );

    final inputs = {'input': inputTensor};
    final outputs = await _session!.runAsync(OrtRunOptions(), inputs);

    inputTensor.release();

    // Saída: logits shape [1, 5]
    final logits = (outputs?[0]?.value as List<List<double>>)[0];

    final probs = logits.map(_sigmoid).toList();
    final detected = probs.map((p) => p >= _threshold).toList();

    for (final out in outputs ?? []) {
      out?.release();
    }

    return InferenceResult(
      species: _species,
      probabilities: probs,
      detected: detected,
    );
  }

  double _sigmoid(double x) => 1.0 / (1.0 + math.exp(-x));

  void dispose() {
    _session?.release();
    OrtEnv.instance.release();
  }
}
