import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import '../models/detection.dart';
import '../services/history_service.dart';
import '../services/inference_service.dart';
import '../services/location_service.dart';
import '../theme/app_theme.dart';
import '../utils/helpers.dart';
import '../widgets/species_card.dart';
import 'capture_screen.dart';

/// Tela "Resultado": resume quantas espécies foram detectadas, mostra a
/// probabilidade de cada uma e oferece salvar no histórico, compartilhar,
/// repetir a captura ou voltar ao mapa.
class ResultScreen extends StatefulWidget {
  final InferenceResult result;
  final DateTime timestamp;
  final InferenceService inferenceService;

  const ResultScreen({
    super.key,
    required this.result,
    required this.timestamp,
    required this.inferenceService,
  });

  /// Cria o estado da tela.
  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  // ── Serviços e estado ──────────────────────────────────────────────────────
  final _history = HistoryService();
  final _location = LocationService();

  bool _saving = false;
  bool _saved = false;

  /// Quantas espécies passaram do limiar de decisão nesta captura.
  int get _detectedCount => widget.result.detected.where((d) => d).length;

  // ── Ações ──────────────────────────────────────────────────────────────────

  /// Pega a posição atual (se houver), grava o registro no histórico e
  /// avisa o usuário. Só pode ser feito uma vez por resultado.
  Future<void> _save() async {
    setState(() => _saving = true);
    final position = await _location.getCurrentPosition();
    final detection = Detection.fromResult(
      widget.result,
      timestamp: widget.timestamp,
      latitude: position?.latitude,
      longitude: position?.longitude,
    );
    await _history.save(detection);
    if (!mounted) return;
    setState(() {
      _saving = false;
      _saved = true;
    });
    _showSavedSnackBar(withLocation: position != null);
  }

  /// Avisa que o registro foi salvo, dizendo se ficou sem coordenada.
  void _showSavedSnackBar({required bool withLocation}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          withLocation
              ? 'Salvo no histórico.'
              : 'Salvo no histórico sem coordenada (localização indisponível).',
        ),
      ),
    );
  }

  /// Compartilha o resultado desta captura como texto.
  void _share() {
    SharePlus.instance.share(
      ShareParams(text: buildResultShareText(widget.result, widget.timestamp)),
    );
  }

  /// Troca esta tela por uma nova captura.
  void _repeat() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => CaptureScreen(inferenceService: widget.inferenceService),
      ),
    );
  }

  /// Volta para a primeira tela da pilha (o Mapa).
  void _backToMap() {
    Navigator.popUntil(context, (route) => route.isFirst);
  }

  // ── Interface ──────────────────────────────────────────────────────────────

  /// Um cartão por espécie, com nome científico, probabilidade e se foi
  /// detectada.
  List<Widget> _buildSpeciesCards() {
    final r = widget.result;
    return List.generate(r.species.length, (i) {
      final code = r.species[i];
      return SpeciesCard(
        scientificName: speciesScientificNames[code] ?? code,
        probability: r.probabilities[i],
        detected: r.detected[i],
      );
    });
  }

  /// Botão de salvar: desabilitado durante o salvamento e depois de salvo.
  Widget _buildSaveButton() {
    return FilledButton.icon(
      onPressed: _saving || _saved ? null : _save,
      icon: _saving
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.onAccent,
              ),
            )
          : Icon(_saved ? Icons.check : Icons.save_outlined),
      label: Text(_saved ? 'Salvo no histórico' : 'Salvar no histórico'),
    );
  }

  /// Botões de ação, de cima para baixo: salvar, compartilhar, repetir
  /// a detecção e voltar à tela principal.
  List<Widget> _buildActions() {
    return [
      _buildSaveButton(),
      const SizedBox(height: 10),
      OutlinedButton.icon(
        onPressed: _share,
        icon: const Icon(Icons.share_outlined),
        label: const Text('Compartilhar'),
      ),
      const SizedBox(height: 10),
      OutlinedButton.icon(
        onPressed: _repeat,
        icon: const Icon(Icons.replay),
        label: const Text('Repetir detecção'),
      ),
      const SizedBox(height: 10),
      TextButton.icon(
        onPressed: _backToMap,
        icon: const Icon(Icons.map_outlined),
        label: const Text('Voltar à tela principal'),
      ),
    ];
  }

  /// Monta a tela: resumo no topo, cartões das espécies e os botões.
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Resultado')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _SummaryCard(detectedCount: _detectedCount),
          const SizedBox(height: 16),
          ..._buildSpeciesCards(),
          const SizedBox(height: 8),
          ..._buildActions(),
        ],
      ),
    );
  }
}

/// Cartão de resumo do topo: ícone e frase com o número de espécies
/// detectadas (ou "nenhuma").
class _SummaryCard extends StatelessWidget {
  final int detectedCount;
  const _SummaryCard({required this.detectedCount});

  /// Frase do resumo, com singular e plural corretos.
  String get _label {
    if (detectedCount == 0) return 'Nenhuma espécie detectada';
    final plural = detectedCount > 1;
    return '$detectedCount espécie${plural ? 's' : ''} '
        'detectada${plural ? 's' : ''}';
  }

  /// Desenha o ícone (destaque se houve detecção) e a frase.
  @override
  Widget build(BuildContext context) {
    final detected = detectedCount > 0;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(
              detected ? Icons.check_circle : Icons.do_not_disturb_on_outlined,
              color: detected ? AppColors.accent : AppColors.textSecondary,
              size: 32,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(_label, style: Theme.of(context).textTheme.titleMedium),
            ),
          ],
        ),
      ),
    );
  }
}
