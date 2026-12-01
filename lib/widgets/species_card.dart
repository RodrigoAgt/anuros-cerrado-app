import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../utils/helpers.dart';

/// Cores do indicador de detecção: verde quando a espécie foi detectada,
/// vermelho quando não foi.
const Color _kDetectedColor = Color(0xFF4CAF50);
const Color _kNotDetectedColor = Color(0xFFE5484D);

/// Cartão de espécie usado na tela de Resultado: nome científico com um
/// indicador verde (detectada) ou vermelho (não detectada) e, abaixo, a
/// barra de probabilidade com o percentual (limiar 0,5).
class SpeciesCard extends StatelessWidget {
  final String scientificName;
  final double probability;
  final bool detected;

  const SpeciesCard({
    super.key,
    required this.scientificName,
    required this.probability,
    required this.detected,
  });

  /// Cor do indicador: verde se a espécie foi detectada, vermelho se não.
  Color get _statusColor => detected ? _kDetectedColor : _kNotDetectedColor;

  /// Indicador de detecção: uma bolinha colorida com o texto "Detectada"
  /// ou "Não detectada" ao lado (o texto ajuda quem não distingue cores).
  Widget _buildStatus() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: _statusColor, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          detected ? 'Detectada' : 'Não detectada',
          style: TextStyle(
            color: _statusColor,
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
        ),
      ],
    );
  }

  /// Linha do topo: nome científico à esquerda e o indicador à direita.
  Widget _buildHeader() {
    return Row(
      children: [
        Expanded(child: Text(scientificName, style: scientificNameStyle)),
        const SizedBox(width: 12),
        _buildStatus(),
      ],
    );
  }

  /// Barra de probabilidade (verde se detectada) com o percentual escrito
  /// ao lado, alinhado à direita.
  Widget _buildProbabilityRow(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: probability.clamp(0.0, 1.0),
              minHeight: 8,
              backgroundColor: AppColors.trackInactive,
              color: detected ? _kDetectedColor : AppColors.textSecondary,
            ),
          ),
        ),
        const SizedBox(width: 12),
        SizedBox(
          width: 60,
          child: Text(
            formatPercent(probability),
            textAlign: TextAlign.right,
            style: Theme.of(context).textTheme.labelLarge,
          ),
        ),
      ],
    );
  }

  /// Monta o cartão: cabeçalho (nome e indicador) e, abaixo, a barra com o
  /// percentual. A borda fica verde e mais grossa quando detectada.
  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card),
        side: BorderSide(
          color: detected ? _kDetectedColor : AppColors.border,
          width: detected ? 2 : 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(),
            const SizedBox(height: 10),
            _buildProbabilityRow(context),
          ],
        ),
      ),
    );
  }
}
