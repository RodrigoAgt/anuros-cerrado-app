import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:record/record.dart';

class AudioService {
  final AudioRecorder _recorder = AudioRecorder();

  Future<bool> requestPermission() async {
    final status = await Permission.microphone.request();
    return status.isGranted;
  }

  /// Grava exatamente 3 segundos de áudio PCM 16-bit mono a 44100 Hz.
  /// Retorna o caminho do arquivo gravado.
  Future<String> record3Seconds() async {
    final dir = await getTemporaryDirectory();
    final path = '${dir.path}/anura_capture.wav';

    final file = File(path);
    if (await file.exists()) await file.delete();

    await _recorder.start(
      RecordConfig(
        encoder: AudioEncoder.wav,
        sampleRate: 44100,
        numChannels: 1,
        bitRate: 16 * 44100,
      ),
      path: path,
    );

    await Future.delayed(const Duration(seconds: 3));
    await _recorder.stop();

    return path;
  }

  /// Amplitude atual da gravação em andamento (dBFS), usada só para desenhar
  /// a forma de onda na tela de Captura. Não interfere na gravação/pipeline.
  Future<double> currentAmplitudeDb() async {
    final amplitude = await _recorder.getAmplitude();
    return amplitude.current;
  }

  Future<void> dispose() async {
    await _recorder.dispose();
  }
}
