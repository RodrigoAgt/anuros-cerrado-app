import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../services/audio_service.dart';
import '../services/inference_service.dart';
import '../services/melspectrogram_service.dart';
import '../theme/app_theme.dart';
import 'result_screen.dart';

/// Parâmetros empacotados para rodar mel + inferência fora da UI thread via
/// compute() — só usado se os "skipped frames" prejudicarem a animação da
/// gravação (ver briefing). A lógica de mel/inferência em si não é alterada.
Future<Float32List> _computeMel(Uint8List pcm) {
  return compute(_melFromPcm, pcm);
}

Float32List _melFromPcm(Uint8List pcm) => MelSpectrogramService().process(pcm);

/// Tela "Capturar": cronômetro 0:00–0:03, forma de onda em tempo real,
/// barra de progresso. A gravação começa automaticamente ao abrir a tela.
/// Ao final dos 3s o usuário escolhe Cancelar (volta ao Mapa) ou Analisar
/// gravação (roda mel + ONNX e vai para o Resultado).
class CaptureScreen extends StatefulWidget {
  final InferenceService inferenceService;
  const CaptureScreen({super.key, required this.inferenceService});

  @override
  State<CaptureScreen> createState() => _CaptureScreenState();
}

enum _CaptureState { recording, done, analyzing, error }

class _CaptureScreenState extends State<CaptureScreen> {
  static const _totalMs = 3000;
  static const _tickMs = 80;

  final _audio = AudioService();
  Timer? _ticker;
  int _elapsedMs = 0;
  final List<double> _amplitudes = [];
  String? _recordedPath;
  _CaptureState _state = _CaptureState.recording;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    final granted = await _audio.requestPermission();
    if (!granted) {
      setState(() {
        _state = _CaptureState.error;
        _error = 'Permissão de microfone negada.';
      });
      return;
    }

    setState(() {
      _state = _CaptureState.recording;
      _elapsedMs = 0;
      _amplitudes.clear();
    });

    // Gravação real de 3s roda em paralelo ao ticker que só anima a UI
    // (cronômetro, forma de onda, barra de progresso).
    final recordingFuture = _audio.record3Seconds();

    _ticker = Timer.periodic(const Duration(milliseconds: _tickMs), (t) async {
      final db = await _audio.currentAmplitudeDb();
      if (!mounted) return;
      setState(() {
        _elapsedMs = (_elapsedMs + _tickMs).clamp(0, _totalMs);
        // dBFS costuma variar entre ~-45 (silêncio) e 0 (pico); normaliza p/ 0..1.
        final level = ((db + 45) / 45).clamp(0.0, 1.0);
        _amplitudes.add(level);
        if (_amplitudes.length > 40) _amplitudes.removeAt(0);
      });
    });

    _recordedPath = await recordingFuture;
    _ticker?.cancel();
    if (!mounted) return;
    setState(() {
      _elapsedMs = _totalMs;
      _state = _CaptureState.done;
    });
  }

  Future<void> _analyze() async {
    if (_recordedPath == null) return;
    setState(() => _state = _CaptureState.analyzing);
    try {
      final bytes = await File(_recordedPath!).readAsBytes();
      final pcm = _stripWavHeader(bytes);
      final tensor = await _computeMel(pcm);
      final result = await widget.inferenceService.run(tensor);
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => ResultScreen(
            result: result,
            timestamp: DateTime.now(),
            inferenceService: widget.inferenceService,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _state = _CaptureState.error;
        _error = 'Falha ao processar a gravação: $e';
      });
    }
  }

  void _cancel() => Navigator.pop(context);

  Uint8List _stripWavHeader(Uint8List bytes) {
    int i = 12;
    while (i < bytes.length - 8) {
      final tag = String.fromCharCodes(bytes.sublist(i, i + 4));
      final size = bytes[i + 4] |
          (bytes[i + 5] << 8) |
          (bytes[i + 6] << 16) |
          (bytes[i + 7] << 24);
      i += 8;
      if (tag == 'data') return bytes.sublist(i, i + size);
      i += size;
    }
    throw Exception('Chunk "data" não encontrado no WAV.');
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _audio.dispose();
    super.dispose();
  }

  String get _timerLabel {
    final seconds = (_elapsedMs / 1000).clamp(0, 3).round();
    return '0:${seconds.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Capturar')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const Spacer(),
            if (_state == _CaptureState.error)
              Icon(Icons.error_outline, size: 64, color: Theme.of(context).colorScheme.error)
            else
              Text(
                _timerLabel,
                style: Theme.of(context).textTheme.displayLarge?.copyWith(
                      color: AppColors.accent,
                      fontWeight: FontWeight.bold,
                    ),
              ),
            const SizedBox(height: 32),
            SizedBox(
              height: 72,
              child: _state == _CaptureState.error
                  ? Center(
                      child: Text(
                        _error,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    )
                  : _Waveform(amplitudes: _amplitudes),
            ),
            const SizedBox(height: 24),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: _elapsedMs / _totalMs,
                minHeight: 10,
                backgroundColor: AppColors.trackInactive,
                color: AppColors.accent,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              switch (_state) {
                _CaptureState.recording => 'Gravando...',
                _CaptureState.done => 'Gravação concluída.',
                _CaptureState.analyzing => 'Analisando...',
                _CaptureState.error => 'Algo deu errado.',
              },
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(color: AppColors.textSecondary),
            ),
            const Spacer(),
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: OutlinedButton(
                    onPressed: _state == _CaptureState.analyzing ? null : _cancel,
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                    ),
                    child: const FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text('Cancelar', maxLines: 1, softWrap: false),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 3,
                  child: FilledButton.icon(
                    onPressed:
                        (_state == _CaptureState.done) ? _analyze : null,
                    icon: _state == _CaptureState.analyzing
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.onAccent,
                            ),
                          )
                        : const Icon(Icons.analytics_outlined),
                    label: const Text('Analisar gravação'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Waveform extends StatelessWidget {
  final List<double> amplitudes;
  const _Waveform({required this.amplitudes});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: const Size(double.infinity, 72),
      painter: _WaveformPainter(amplitudes),
    );
  }
}

class _WaveformPainter extends CustomPainter {
  final List<double> amplitudes;
  _WaveformPainter(this.amplitudes);

  @override
  void paint(Canvas canvas, Size size) {
    if (amplitudes.isEmpty) return;
    final paint = Paint()
      ..color = AppColors.accent
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;

    final barWidth = size.width / math.max(amplitudes.length, 1);
    for (int i = 0; i < amplitudes.length; i++) {
      final level = amplitudes[i];
      final barHeight = math.max(4.0, level * size.height);
      final x = i * barWidth + barWidth / 2;
      canvas.drawLine(
        Offset(x, size.height / 2 - barHeight / 2),
        Offset(x, size.height / 2 + barHeight / 2),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _WaveformPainter oldDelegate) => true;
}
