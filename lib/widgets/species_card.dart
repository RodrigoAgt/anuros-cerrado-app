import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Cartão de espécie usado na tela de Resultado: nome científico, código,
/// probabilidade, barra e selo Detectada/Não detectada (limiar 0,5).
class SpeciesCard extends StatelessWidget {
  final String code;
  final String scientificName;
  final double probability;
  final bool detected;

  const SpeciesCard({
    super.key,
    required this.code,
    required this.scientificName,
    required this.probability,
    required this.detected,
  });

  @override
  Widget build(BuildContext context) {
    final pct = (probability * 100).toStringAsFixed(1);
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card),
        side: BorderSide(
          color: detected ? AppColors.accent : AppColors.border,
          width: detected ? 2 : 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  code,
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(color: AppColors.textPrimary),
                ),
                if (detected)
                  const Chip(
                    label: Text('Detectada'),
                    backgroundColor: AppColors.accent,
                    labelStyle: TextStyle(
                      color: AppColors.onAccent,
                      fontWeight: FontWeight.w600,
                    ),
                    side: BorderSide.none,
                    padding: EdgeInsets.symmetric(horizontal: 4),
                  )
                else
                  const Chip(
                    label: Text('Não detectada'),
                    side: BorderSide.none,
                  ),
              ],
            ),
            Text(scientificName, style: scientificNameStyle),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: probability.clamp(0.0, 1.0),
                      minHeight: 8,
                      backgroundColor: AppColors.trackInactive,
                      color: detected ? AppColors.accent : AppColors.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  width: 52,
                  child: Text(
                    '$pct%',
                    textAlign: TextAlign.right,
                    style: Theme.of(context).textTheme.labelLarge,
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
