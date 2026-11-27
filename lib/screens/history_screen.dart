import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import '../models/detection.dart';
import '../services/history_service.dart';
import '../theme/app_theme.dart';

/// Lista de detecções salvas localmente: data/hora, espécie(s) com percentual e
/// localização. Tocar em um registro o seleciona e habilita "Compartilhar".
/// "Ver no mapa" devolve a detecção escolhida para a tela de Mapa, que centraliza
/// nela (via Navigator.pop com resultado — o Mapa fez o push desta tela).
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final _history = HistoryService();
  late Future<List<Detection>> _future;
  List<Detection> _items = const [];
  int? _selected;

  @override
  void initState() {
    super.initState();
    _future = _history.loadAll();
  }

  String _formatDate(DateTime d) {
    return '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year} '
        '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
  }

  String _pct(double p) => '${(p * 100).toStringAsFixed(1).replaceAll('.', ',')}%';

  /// Espécies detectadas (limiar do modelo) com a probabilidade, da maior para a menor.
  List<MapEntry<String, double>> _detectedWithProb(Detection d) {
    final out = <MapEntry<String, double>>[
      for (int i = 0; i < d.species.length; i++)
        if (d.detected[i]) MapEntry(d.species[i], d.probabilities[i]),
    ];
    out.sort((a, b) => b.value.compareTo(a.value));
    return out;
  }

  String _shareText(Detection d) {
    final b = StringBuffer()
      ..writeln('Anuros do Cerrado — registro de campo')
      ..writeln()
      ..writeln('Data: ${_formatDate(d.timestamp)}');
    final det = _detectedWithProb(d);
    if (det.isEmpty) {
      b.writeln('Espécies: nenhuma detectada');
    } else {
      b.writeln('Espécies detectadas (confiança do modelo):');
      for (final e in det) {
        b.writeln('• ${speciesScientificNames[e.key] ?? e.key} (${e.key}): ${_pct(e.value)}');
      }
    }
    if (d.hasLocation) {
      final lat = d.latitude!.toStringAsFixed(6);
      final lon = d.longitude!.toStringAsFixed(6);
      b.writeln('Localização: $lat, $lon');
      b.write('https://www.openstreetmap.org/?mlat=$lat&mlon=$lon#map=17/$lat/$lon');
    } else {
      b.write('Localização: indisponível');
    }
    return b.toString();
  }

  void _share() {
    final i = _selected;
    if (i == null || i >= _items.length) return;
    SharePlus.instance.share(ShareParams(text: _shareText(_items[i])));
  }

  Widget _card(BuildContext context, Detection d, int i, ColorScheme scheme) {
    final selected = _selected == i;
    final det = _detectedWithProb(d);
    const muted = TextStyle(color: AppColors.textSecondary);
    return Card(
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: selected ? scheme.primary : Colors.transparent,
          width: 2,
        ),
      ),
      child: InkWell(
        onTap: () => setState(() => _selected = selected ? null : i),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _formatDate(d.timestamp),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  Icon(
                    selected ? Icons.check_circle : Icons.radio_button_unchecked,
                    size: 20,
                    color: selected ? scheme.primary : AppColors.textSecondary,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (det.isEmpty)
                Text('Nenhuma espécie detectada (pico ${_pct(d.topProbability)})', style: muted)
              else
                for (final e in det)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            speciesScientificNames[e.key] ?? e.key,
                            style: const TextStyle(fontStyle: FontStyle.italic),
                          ),
                        ),
                        Text(_pct(e.value),
                            style: const TextStyle(fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
              const SizedBox(height: 4),
              Row(
                children: [
                  const Icon(Icons.location_on_outlined,
                      size: 16, color: AppColors.textSecondary),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      d.hasLocation
                          ? '${d.latitude!.toStringAsFixed(5)}, ${d.longitude!.toStringAsFixed(5)}'
                          : 'Localização indisponível',
                      style: muted,
                    ),
                  ),
                  if (d.hasLocation)
                    TextButton.icon(
                      style: TextButton.styleFrom(
                        minimumSize: const Size(0, 40),
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                      ),
                      onPressed: () => Navigator.pop(context, d),
                      icon: const Icon(Icons.map_outlined, size: 18),
                      label: const Text('Ver no mapa'),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Histórico')),
      body: FutureBuilder<List<Detection>>(
        future: _future,
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          _items = snapshot.data!;
          if (_items.isEmpty) {
            return Center(
              child: Text(
                'Nenhuma detecção salva ainda.',
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(color: AppColors.textSecondary),
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: _items.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, i) => _card(context, _items[i], i, scheme),
          );
        },
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _selected == null ? null : _share,
              icon: const Icon(Icons.share_outlined),
              label: Text(_selected == null
                  ? 'Selecione um registro para compartilhar'
                  : 'Compartilhar registro'),
            ),
          ),
        ),
      ),
    );
  }
}
