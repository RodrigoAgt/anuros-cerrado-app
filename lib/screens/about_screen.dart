import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Dados estáticos das 5 espécies para a tela "Sobre". O campo [site] (sítio
/// principal de registro no dataset AnuraSet) está como placeholder — não há
/// essa informação confirmada no contexto do projeto; confirme antes de usar
/// no texto final do PDF.
class _SpeciesInfo {
  final String code;
  final String name;
  final String site;
  const _SpeciesInfo(this.code, this.name, this.site);
}

const _speciesInfo = [
  _SpeciesInfo('LEPPOD', 'Leptodactylus podicipinus', '(confirmar sítio principal)'),
  _SpeciesInfo('DENMIN', 'Dendropsophus minutus', '(confirmar sítio principal)'),
  _SpeciesInfo('PHYALB', 'Physalaemus albonotatus', '(confirmar sítio principal)'),
  _SpeciesInfo('PITAZU', 'Pithecopus azureus', '(confirmar sítio principal)'),
  _SpeciesInfo('PHYCUV', 'Physalaemus cuvieri', '(confirmar sítio principal)'),
];

// ── Textos da tela ───────────────────────────────────────────────────────────
const _kIntro =
    'App complementar ao TCC de classificação automática de vocalizações '
    'de anuros do Cerrado a partir de monitoramento acústico passivo (PAM). '
    'Grava 3 segundos de áudio e roda, localmente e offline, um modelo de '
    'deep learning treinado para estimar a probabilidade de presença de '
    '5 espécies-alvo na gravação.';

const _kModel =
    'EfficientNet-B0 + BCEWithLogitsLoss, selecionado em um ablation study '
    'completo (Macro F1 = 0,9396). Pré-processamento: mel-espectrograma '
    '(128 bandas, 22.050 Hz) reproduzido em Dart; inferência via ONNX Runtime, '
    'limiar de decisão 0,5.';

const _kData =
    'Treinado com o dataset AnuraSet (Cañas et al., 2023, Scientific Data '
    '10:771) de monitoramento acústico passivo do Cerrado brasileiro.';

const _kPrototype =
    'A gravação, o mel-espectrograma e a inferência são reais e rodam '
    'offline no aparelho. O login é apenas uma simulação de interface, sem '
    'servidor — qualquer e-mail e senha preenchidos entram no app. O mapa '
    'usa tiles do OpenStreetMap, que exigem internet (a detecção em si '
    'continua offline).';

/// Tela "Sobre": apresenta o app, as 5 espécies-alvo, o modelo, os dados e
/// o que é real e o que é simulado neste protótipo. Só leitura, sem estado.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  /// Título do app e parágrafo de apresentação.
  List<Widget> _buildIntro(TextTheme t) {
    return [
      Text('Anuros do Cerrado', style: t.headlineSmall),
      const SizedBox(height: 8),
      const Text(_kIntro, style: TextStyle(color: AppColors.textSecondary)),
    ];
  }

  /// Cartão de uma espécie: código, nome científico e sítio principal.
  Widget _buildSpeciesCard(TextTheme t, _SpeciesInfo s) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(s.code, style: t.titleMedium),
            Text(s.name, style: scientificNameStyle),
            const SizedBox(height: 4),
            Text(
              'Sítio principal: ${s.site}',
              style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }

  /// Seção "Espécies-alvo", com um cartão por espécie.
  List<Widget> _buildSpeciesSection(TextTheme t) {
    return [
      const SizedBox(height: 24),
      Text('Espécies-alvo', style: t.titleLarge),
      const SizedBox(height: 8),
      for (final s in _speciesInfo) _buildSpeciesCard(t, s),
    ];
  }

  /// Seção de texto corrido: espaço, título e parágrafo em cor secundária.
  List<Widget> _buildSection(TextTheme t, String title, String body) {
    return [
      const SizedBox(height: 16),
      Text(title, style: t.titleLarge),
      const SizedBox(height: 8),
      Text(body, style: const TextStyle(color: AppColors.textSecondary)),
    ];
  }

  /// Monta a tela como uma lista rolável: apresentação, espécies, modelo,
  /// dados e nota sobre o protótipo.
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Sobre')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ..._buildIntro(t),
          ..._buildSpeciesSection(t),
          ..._buildSection(t, 'Modelo', _kModel),
          ..._buildSection(t, 'Dados', _kData),
          ..._buildSection(t, 'Protótipo', _kPrototype),
        ],
      ),
    );
  }
}
