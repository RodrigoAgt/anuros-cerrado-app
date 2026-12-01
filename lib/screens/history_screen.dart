import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import '../models/detection.dart';
import '../services/history_service.dart';
import '../theme/app_theme.dart';
import '../utils/helpers.dart';

/// Lista de detecções salvas localmente: data/hora, espécie(s) com percentual e
/// localização. Tocar em um registro o seleciona e habilita "Compartilhar".
/// "Ver no mapa" devolve a detecção escolhida para a tela de Mapa, que centraliza
/// nela (via Navigator.pop com resultado — o Mapa fez o push desta tela).
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  /// Cria o estado da tela.
  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  // ── Constantes, serviços e estado ──────────────────────────────────────────
  static const _muted = TextStyle(color: AppColors.textSecondary);

  final _history = HistoryService();
  late Future<List<Detection>> _future;
  List<Detection> _items = const [];
  int? _selected;

  // ── Ciclo de vida ──────────────────────────────────────────────────────────

  /// Ao abrir a tela, inicia a leitura do histórico salvo.
  @override
  void initState() {
    super.initState();
    _future = _history.loadAll();
  }

  // ── Seleção e compartilhamento ─────────────────────────────────────────────

  /// Seleciona o registro [i] (um por vez); tocar no já selecionado desmarca.
  void _toggleSelection(int i) {
    setState(() => _selected = _selected == i ? null : i);
  }

  /// Compartilha o registro selecionado. Sem seleção válida, não faz nada.
  void _share() {
    final i = _selected;
    if (i == null || i >= _items.length) return;
    SharePlus.instance.share(ShareParams(text: buildDetectionShareText(_items[i])));
  }

  /// Pergunta se o usuário quer mesmo excluir o registro; true se confirmar.
  Future<bool> _confirmDelete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Excluir registro'),
        content: const Text(
            'Este registro será removido do histórico. Essa ação não pode ser desfeita.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Excluir')),
        ],
      ),
    );
    return ok == true;
  }

  /// Após confirmação, apaga o registro selecionado, limpa a seleção e
  /// recarrega a lista.
  Future<void> _delete() async {
    final i = _selected;
    if (i == null || i >= _items.length) return;
    if (!await _confirmDelete()) return;
    await _history.delete(_items[i]);
    if (!mounted) return;
    setState(() {
      _selected = null;
      _future = _history.loadAll();
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Registro excluído.')),
    );
  }

  // ── Interface ──────────────────────────────────────────────────────────────

  /// Linha de título do cartão: data e hora, e o ícone de selecionado.
  Widget _buildCardHeader(BuildContext context, Detection d, bool selected, ColorScheme scheme) {
    return Row(
      children: [
        Expanded(
          child: Text(
            formatDateTime(d.timestamp),
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        Icon(
          selected ? Icons.check_circle : Icons.radio_button_unchecked,
          size: 20,
          color: selected ? scheme.primary : AppColors.textSecondary,
        ),
      ],
    );
  }

  /// Espécies detectadas com o percentual de cada uma; sem detecção,
  /// mostra "Nenhuma espécie detectada" e a maior probabilidade.
  Widget _buildSpecies(Detection d) {
    final det = detectedWithProb(d);
    if (det.isEmpty) {
      return Text(
        'Nenhuma espécie detectada (pico ${formatPercent(d.topProbability)})',
        style: _muted,
      );
    }
    return Column(
      children: [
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
                Text(formatPercent(e.value),
                    style: const TextStyle(fontWeight: FontWeight.w600)),
              ],
            ),
          ),
      ],
    );
  }

  /// Coordenadas (ou "Localização indisponível") e, havendo coordenada,
  /// o botão "Ver no mapa".
  Widget _buildLocationRow(BuildContext context, Detection d) {
    return Row(
      children: [
        const Icon(Icons.location_on_outlined, size: 16, color: AppColors.textSecondary),
        const SizedBox(width: 4),
        Expanded(
          child: Text(
            d.hasLocation
                ? '${d.latitude!.toStringAsFixed(5)}, ${d.longitude!.toStringAsFixed(5)}'
                : 'Localização indisponível',
            style: _muted,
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
    );
  }

  /// Cartão de um registro; a borda colorida indica o selecionado.
  Widget _buildCard(BuildContext context, Detection d, int i) {
    final scheme = Theme.of(context).colorScheme;
    final selected = _selected == i;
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
        onTap: () => _toggleSelection(i),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildCardHeader(context, d, selected, scheme),
              const SizedBox(height: 8),
              _buildSpecies(d),
              const SizedBox(height: 4),
              _buildLocationRow(context, d),
            ],
          ),
        ),
      ),
    );
  }

  /// Lista rolável com um cartão por registro, do mais recente ao mais antigo.
  Widget _buildList(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: _items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, i) => _buildCard(context, _items[i], i),
    );
  }

  /// Mensagem exibida quando ainda não há registros salvos.
  Widget _buildEmpty(BuildContext context) {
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

  /// Barra inferior com Excluir e Compartilhar, habilitados só com um
  /// registro selecionado. Sem seleção, mostra uma dica de como selecionar.
  Widget _buildActionBar() {
    final enabled = _selected != null;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!enabled)
              const Padding(
                padding: EdgeInsets.only(bottom: 8),
                child: Text('Toque em um registro para selecioná-lo.', style: _muted),
              ),
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: OutlinedButton.icon(
                    onPressed: enabled ? _delete : null,
                    icon: const Icon(Icons.delete_outline),
                    label: const Text('Excluir'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 3,
                  child: FilledButton.icon(
                    onPressed: enabled ? _share : null,
                    icon: const Icon(Icons.share_outlined),
                    label: const Text('Compartilhar'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Monta a tela: indicador enquanto carrega, mensagem se vazio, ou a
  /// lista de registros, com a barra de compartilhar embaixo.
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Histórico')),
      body: FutureBuilder<List<Detection>>(
        future: _future,
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          _items = snapshot.data!;
          if (_items.isEmpty) return _buildEmpty(context);
          return _buildList(context);
        },
      ),
      bottomNavigationBar: _buildActionBar(),
    );
  }
}
