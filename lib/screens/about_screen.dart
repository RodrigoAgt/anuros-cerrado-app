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

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Sobre')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Anuros do Cerrado', style: textTheme.headlineSmall),
          const SizedBox(height: 8),
          const Text(
            'App complementar ao TCC de classificação automática de vocalizações '
            'de anuros do Cerrado a partir de monitoramento acústico passivo (PAM). '
            'Grava 3 segundos de áudio e roda, localmente e offline, um modelo de '
            'deep learning treinado para estimar a probabilidade de presença de '
            '5 espécies-alvo na gravação.',
            style: TextStyle(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 24),
          Text('Espécies-alvo', style: textTheme.titleLarge),
          const SizedBox(height: 8),
          ..._speciesInfo.map(
            (s) => Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.code, style: textTheme.titleMedium),
                    Text(s.name, style: scientificNameStyle),
                    const SizedBox(height: 4),
                    Text(
                      'Sítio principal: ${s.site}',
                      style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text('Modelo', style: textTheme.titleLarge),
          const SizedBox(height: 8),
          const Text(
            'EfficientNet-B0 + BCEWithLogitsLoss, selecionado em um ablation study '
            'completo (Macro F1 = 0,9396). Pré-processamento: mel-espectrograma '
            '(128 bandas, 22.050 Hz) reproduzido em Dart; inferência via ONNX Runtime, '
            'limiar de decisão 0,5.',
            style: TextStyle(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 16),
          Text('Dados', style: textTheme.titleLarge),
          const SizedBox(height: 8),
          const Text(
            'Treinado com o dataset AnuraSet (Cañas et al., 2023, Scientific Data '
            '10:771) de monitoramento acústico passivo do Cerrado brasileiro.',
            style: TextStyle(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 16),
          Text('Protótipo', style: textTheme.titleLarge),
          const SizedBox(height: 8),
          const Text(
            'A gravação, o mel-espectrograma e a inferência são reais e rodam '
            'offline no aparelho. O login é apenas uma simulação de interface, sem '
            'servidor — qualquer e-mail e senha preenchidos entram no app. O mapa '
            'usa tiles do OpenStreetMap, que exigem internet (a detecção em si '
            'continua offline).',
            style: TextStyle(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}
