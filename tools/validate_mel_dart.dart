/// Lê o WAV gerado pelo script Python, computa o mel-espectrograma em Dart
/// e salva em tools/dart_mel.bin para comparação.
///
/// Executar de dentro de app_mobile/anura_classifier/:
///   dart run tools/validate_mel_dart.dart
library;

import 'dart:io';
import 'dart:typed_data';
import '../lib/services/melspectrogram_service.dart';

void main() async {
  final toolsDir = Directory('tools');
  final wavFile = File('${toolsDir.path}/test_audio_44100.wav');

  if (!wavFile.existsSync()) {
    print('ERRO: ${wavFile.path} não encontrado. Rode validate_mel_python.py primeiro.');
    exit(1);
  }

  final bytes = await wavFile.readAsBytes();

  // Pular cabeçalho WAV: localizar o chunk "data"
  final pcmBytes = _stripWavHeader(bytes);
  print('PCM bytes: ${pcmBytes.length}  (esperado: ${44100 * 3 * 2} = 264600)');

  final svc = MelSpectrogramService();

  // pcmBytesToFloat → downsample → fitLength → mel → dB → z-score → tensor
  final samples44k = svc.pcmBytesToFloat(pcmBytes);
  print('Amostras 44100 Hz: ${samples44k.length}');

  final samples22k = svc.downsample(samples44k);
  print('Amostras 22050 Hz após downsample: ${samples22k.length}');

  final fitted = svc.fitLength(samples22k);
  print('Amostras após pad/corte: ${fitted.length}  (esperado: 66150)');

  final tensor = svc.process(pcmBytes);
  print('Tensor shape: 3 × 128 × 2363 = ${3 * 128 * 2363}  got: ${tensor.length}');

  // Salvar como float32 flat
  final outFile = File('${toolsDir.path}/dart_mel.bin');
  final byteData = ByteData(tensor.length * 4);
  for (int i = 0; i < tensor.length; i++) {
    byteData.setFloat32(i * 4, tensor[i], Endian.little);
  }
  await outFile.writeAsBytes(byteData.buffer.asUint8List());
  print('Salvo: ${outFile.path}');

  // Estatísticas rápidas
  double sum = 0, sq = 0, mn = tensor[0], mx = tensor[0];
  for (final v in tensor) {
    sum += v;
    sq += v * v;
    if (v < mn) mn = v;
    if (v > mx) mx = v;
  }
  final mean = sum / tensor.length;
  final std = (sq / tensor.length - mean * mean);
  print('mean: ${mean.toStringAsFixed(6)}');
  print('std:  ${std.toStringAsFixed(6)}');
  print('min:  ${mn.toStringAsFixed(6)}');
  print('max:  ${mx.toStringAsFixed(6)}');
  print('primeiros 5 valores (canal 0, mel 0): ${tensor.sublist(0, 5).map((v) => v.toStringAsFixed(6)).toList()}');
}

/// Localiza o chunk "data" no arquivo WAV e retorna apenas os bytes PCM.
Uint8List _stripWavHeader(Uint8List bytes) {
  int i = 12; // pular "RIFF....WAVE"
  while (i < bytes.length - 8) {
    final tag = String.fromCharCodes(bytes.sublist(i, i + 4));
    final size = bytes[i + 4] |
        (bytes[i + 5] << 8) |
        (bytes[i + 6] << 16) |
        (bytes[i + 7] << 24);
    i += 8;
    if (tag == 'data') {
      return bytes.sublist(i, i + size);
    }
    i += size;
  }
  throw Exception('Chunk "data" não encontrado no WAV.');
}
