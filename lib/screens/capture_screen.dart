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
import '../utils/helpers.dart';
import 'result_screen.dart';

/// Roda a conversão para mel-espectrograma em outro isolate (compute), para
/// não travar a animação da tela. Usada em [_CaptureScreenState._analyze].
Future<Float32List> _computeMel(Uint8List pcm) {
  return compute(_melFromPcm, pcm);
}

/// Cria o serviço de mel e processa os bytes PCM; executada dentro do
/// isolate aberto por [_computeMel].
Float32List _melFromPcm(Uint8List pcm) => MelSpectrogramService().process(pcm);

/// Tela "Capturar": cronômetro 0:00–0:03, forma de onda em tempo real,
/// barra de progresso. A gravação começa automaticamente ao abrir a tela.
/// Ao final dos 3s o usuário escolhe Cancelar (volta ao Mapa) ou Analisar
/// gravação (roda mel + ONNX e vai para o Resultado).
class CaptureScreen extends StatefulWidget {
  final InferenceService inferenceService;
  const CaptureScreen({super.key, required this.inferenceService});

  /// Cria o estado da tela.
  @override
  State<CaptureScreen> createState() => _CaptureScreenState();
}

enum _CaptureState { recording, done, analyzing, error }

class _CaptureScreenState extends State<CaptureScreen> {
  // ── Constantes e estado ────────────────────────────────────────────────────
  static const _totalMs = 3000;
  static const _tickMs = 80;

  final _audio = AudioService();
  Timer? _ticker;
  int _elapsedMs = 0;
  final List<double> _amplitudes = [];
  String? _recordedPath;
  _CaptureState _state = _CaptureState.recording;
  String _error = '';

  // ── Ciclo de vida ──────────────────────────────────────────────────────────

  /// Ao abrir a tela, já começa a gravar.
  @override
  void initState() {
    super.initState();
    _start();
  }

  /// Ao sair da tela, para o cronômetro e libera o gravador.
  @override
  void dispose() {
    _ticker?.cancel();
    _audio.dispose();
    super.dispose();
  }

  // ── Gravação ───────────────────────────────────────────────────────────────

  /// Pede permissão, grava 3 s e deixa a tela em "concluída". Em paralelo,
  /// um cronômetro só anima a interface. Sem permissão, mostra o erro.
  Future<void> _start() async {
    if (!await _audio.requestPermission()) {
      _fail('Permissão de microfone negada.');
      return;
    }

    setState(() {
      _state = _CaptureState.recording;
      _elapsedMs = 0;
      _amplitudes.clear();
    });

    final recordingFuture = _audio.record3Seconds();
    _startTicker();

    _recordedPath = await recordingFuture;
    _ticker?.cancel();
    if (!mounted) return;
    setState(() {
      _elapsedMs = _totalMs;
      _state = _CaptureState.done;
    });
  }

  /// Inicia o cronômetro que, a cada 80 ms, atualiza tempo, onda e barra.
  void _startTicker() {
    _ticker = Timer.periodic(const Duration(milliseconds: _tickMs), (_) => _onTick());
  }

  /// Um passo da animação: avança o tempo e acrescenta o nível de som atual
  /// (normalizado de 0 a 1) à forma de onda, mantendo só as últimas 40 barras.
  Future<void> _onTick() async {
    final db = await _audio.currentAmplitudeDb();
    if (!mounted) return;
    setState(() {
      _elapsedMs = (_elapsedMs + _tickMs).clamp(0, _totalMs);
      // dBFS costuma variar entre ~-45 (silêncio) e 0 (pico); normaliza p/ 0..1.
      final level = ((db + 45) / 45).clamp(0.0, 1.0);
      _amplitudes.add(level);
      if (_amplitudes.length > 40) _amplitudes.removeAt(0);
    });
  }

  /// Coloca a tela em estado de erro com a mensagem [message].
  void _fail(String message) {
    if (!mounted) return;
    setState(() {
      _state = _CaptureState.error;
      _error = message;
    });
  }

  // ── Análise e navegação ────────────────────────────────────────────────────

  /// Lê o WAV gravado, calcula o mel, roda o modelo e abre a tela de
  /// resultado. Qualquer falha vira uma mensagem de erro na tela.
  Future<void> _analyze() async {
    if (_recordedPath == null) return;
    setState(() => _state = _CaptureState.analyzing);
    try {
      final bytes = await File(_recordedPath!).readAsBytes();
      final pcm = stripWavHeader(bytes);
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
      _fail('Falha ao processar a gravação: $e');
    }
  }

  /// Cancela e volta para a tela anterior (o Mapa).
  void _cancel() => Navigator.pop(context);

  // ── Interface ──────────────────────────────────────────────────────────────

  /// Tempo decorrido no formato 0:00 a 0:03.
  String get _timerLabel {
    final seconds = (_elapsedMs / 1000).clamp(0, 3).round();
    return '0:${seconds.toString().padLeft(2, '0')}';
  }

  /// Texto de estado mostrado abaixo da barra de progresso.
  String get _statusLabel => switch (_state) {
        _CaptureState.recording => 'Gravando...',
        _CaptureState.done => 'Gravação concluída.',
        _CaptureState.analyzing => 'Analisando...',
        _CaptureState.error => 'Algo deu errado.',
      };

  /// Cronômetro grande ou, em caso de erro, o ícone de erro.
  Widget _buildTimerOrError(BuildContext context) {
    if (_state == _CaptureState.error) {
      return Icon(Icons.error_outline, size: 64, color: Theme.of(context).colorScheme.error);
    }
    return Text(
      _timerLabel,
      style: Theme.of(context).textTheme.displayLarge?.copyWith(
            color: AppColors.accent,
            fontWeight: FontWeight.bold,
          ),
    );
  }

  /// Área da forma de onda; em caso de erro mostra a mensagem no lugar dela.
  Widget _buildWaveformArea(BuildContext context) {
    return SizedBox(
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
    );
  }

  /// Barra de progresso dos 3 segundos de gravação.
  Widget _buildProgressBar() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: LinearProgressIndicator(
        value: _elapsedMs / _totalMs,
        minHeight: 10,
        backgroundColor: AppColors.trackInactive,
        color: AppColors.accent,
      ),
    );
  }

  /// Texto de estado em cor secundária.
  Widget _buildStatusText(BuildContext context) {
    return Text(
      _statusLabel,
      style: Theme.of(context)
          .textTheme
          .bodyMedium
          ?.copyWith(color: AppColors.textSecondary),
    );
  }

  /// Botões "Cancelar" (fica desabilitado durante a análise) e "Analisar" (só
  /// habilitado quando a gravação termina), cada um com metade da largura.
  Widget _buildActions() {
    return Row(
      children: [
        Expanded(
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
          child: FilledButton.icon(
            onPressed: (_state == _CaptureState.done) ? _analyze : null,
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
            label: const Text('Analisar'),
          ),
        ),
      ],
    );
  }

  /// Monta a tela: cronômetro, onda, progresso e estado no centro, e os
  /// botões de ação embaixo.
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Capturar')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const Spacer(),
            _buildTimerOrError(context),
            const SizedBox(height: 32),
            _buildWaveformArea(context),
            const SizedBox(height: 24),
            _buildProgressBar(),
            const SizedBox(height: 12),
            _buildStatusText(context),
            const Spacer(),
            _buildActions(),
          ],
        ),
      ),
    );
  }
}

/// Forma de onda em tempo real, desenhada a partir dos níveis de som.
class _Waveform extends StatelessWidget {
  final List<double> amplitudes;
  const _Waveform({required this.amplitudes});

  /// Entrega a área de desenho ao [_WaveformPainter].
  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: const Size(double.infinity, 72),
      painter: _WaveformPainter(amplitudes),
    );
  }
}

/// Desenha uma barra vertical por nível de som, centralizada na altura.
class _WaveformPainter extends CustomPainter {
  final List<double> amplitudes;
  _WaveformPainter(this.amplitudes);

  /// Traça as barras lado a lado, com altura mínima de 4 pixels.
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

  /// Sempre redesenha, porque a lista de níveis muda a cada passo.
  @override
  bool shouldRepaint(covariant _WaveformPainter oldDelegate) => true;
}
