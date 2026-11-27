import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import '../models/detection.dart';
import '../services/history_service.dart';
import '../services/inference_service.dart';
import '../services/location_service.dart';
import '../theme/app_theme.dart';
import '../widgets/species_card.dart';
import 'capture_screen.dart';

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

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  final _history = HistoryService();
  final _location = LocationService();

  bool _saving = false;
  bool _saved = false;

  int get _detectedCount => widget.result.detected.where((d) => d).length;

  String _shareText() {
    final r = widget.result;
    final when = widget.timestamp;
    final dateStr =
        '${when.day.toString().padLeft(2, '0')}/${when.month.toString().padLeft(2, '0')}/${when.year} '
        '${when.hour.toString().padLeft(2, '0')}:${when.minute.toString().padLeft(2, '0')}';

    final lines = <String>['Detecção Anuros do Cerrado — $dateStr'];
    if (_detectedCount == 0) {
      lines.add('Nenhuma espécie detectada.');
    } else {
      for (int i = 0; i < r.species.length; i++) {
        if (r.detected[i]) {
          final name = speciesScientificNames[r.species[i]] ?? r.species[i];
          final pct = (r.probabilities[i] * 100).toStringAsFixed(1);
          lines.add('${r.species[i]} ($name): $pct%');
        }
      }
    }
    return lines.join('\n');
  }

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
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          position == null
              ? 'Salvo no histórico sem coordenada (localização indisponível).'
              : 'Salvo no histórico.',
        ),
      ),
    );
  }

  void _share() {
    SharePlus.instance.share(ShareParams(text: _shareText()));
  }

  void _repeat() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => CaptureScreen(inferenceService: widget.inferenceService),
      ),
    );
  }

  void _backToMap() {
    Navigator.popUntil(context, (route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final result = widget.result;
    return Scaffold(
      appBar: AppBar(title: const Text('Resultado')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _SummaryCard(detectedCount: _detectedCount),
          const SizedBox(height: 16),
          ...List.generate(result.species.length, (i) {
            final code = result.species[i];
            return SpeciesCard(
              code: code,
              scientificName: speciesScientificNames[code] ?? code,
              probability: result.probabilities[i],
              detected: result.detected[i],
            );
          }),
          const SizedBox(height: 8),
          FilledButton.icon(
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
          ),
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
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final int detectedCount;
  const _SummaryCard({required this.detectedCount});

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
              child: Text(
                detected
                    ? '$detectedCount espécie${detectedCount > 1 ? 's' : ''} detectada${detectedCount > 1 ? 's' : ''}'
                    : 'Nenhuma espécie detectada',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
