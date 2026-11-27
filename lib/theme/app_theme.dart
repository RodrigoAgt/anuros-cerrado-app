import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Tokens de identidade visual do app — tema escuro verde com destaque lima.
/// Ver briefing de telas: fundo/superfícies/texto/destaque em hexadecimal fixo
/// (não usamos ColorScheme gerado por seed, pois os valores são exatos).
class AppColors {
  AppColors._();

  static const background = Color(0xFF0D1A14);
  static const surface = Color(0xFF15261D);
  static const surface2 = Color(0xFF1C3227);
  static const border = Color(0xFF27412F);
  static const textPrimary = Color(0xFFEDF4EE);
  static const textSecondary = Color(0xFF9DB3A5);
  static const accent = Color(0xFFC8F060);
  static const trackInactive = Color(0xFF5E7A69);

  /// Texto escuro sobre o destaque lima (contraste exigido pelo briefing).
  static const onAccent = background;
}

class AppRadius {
  AppRadius._();

  static const card = 16.0; // dentro da faixa 14–18 px pedida
  static const button = 16.0;
}

/// Altura mínima de toque exigida para botões e áreas tocáveis (>= 44 px).
const double kMinTapHeight = 44.0;

class AppTheme {
  AppTheme._();

  static ThemeData get dark {
    final base = ThemeData(
      brightness: Brightness.dark,
      useMaterial3: true,
      scaffoldBackgroundColor: AppColors.background,
      colorScheme: const ColorScheme.dark(
        surface: AppColors.surface,
        primary: AppColors.accent,
        onPrimary: AppColors.onAccent,
        secondary: AppColors.surface2,
        onSurface: AppColors.textPrimary,
        error: Color(0xFFE2735B),
      ),
    );

    // Corpo em Inter, títulos/números/botões em Space Grotesk.
    // Construído campo a campo (em vez de usar os helpers *TextTheme() do
    // google_fonts / TextTheme.copyWith) porque este SDK do Flutter está em
    // transição de package:flutter/material.dart para package:material_ui,
    // e combinar TextTheme vindo de bases diferentes dá erro de tipo.
    final base_ = base.textTheme;
    final textTheme = TextTheme(
      displayLarge: GoogleFonts.spaceGrotesk(textStyle: base_.displayLarge, color: AppColors.textPrimary),
      displayMedium: GoogleFonts.spaceGrotesk(textStyle: base_.displayMedium, color: AppColors.textPrimary),
      displaySmall: GoogleFonts.spaceGrotesk(textStyle: base_.displaySmall, color: AppColors.textPrimary),
      headlineLarge: GoogleFonts.spaceGrotesk(textStyle: base_.headlineLarge, color: AppColors.textPrimary),
      headlineMedium: GoogleFonts.spaceGrotesk(textStyle: base_.headlineMedium, color: AppColors.textPrimary),
      headlineSmall: GoogleFonts.spaceGrotesk(textStyle: base_.headlineSmall, color: AppColors.textPrimary),
      titleLarge: GoogleFonts.spaceGrotesk(textStyle: base_.titleLarge, color: AppColors.textPrimary, fontWeight: FontWeight.w600),
      titleMedium: GoogleFonts.spaceGrotesk(textStyle: base_.titleMedium, color: AppColors.textPrimary, fontWeight: FontWeight.w600),
      titleSmall: GoogleFonts.inter(textStyle: base_.titleSmall, color: AppColors.textPrimary),
      bodyLarge: GoogleFonts.inter(textStyle: base_.bodyLarge, color: AppColors.textPrimary),
      bodyMedium: GoogleFonts.inter(textStyle: base_.bodyMedium, color: AppColors.textPrimary),
      bodySmall: GoogleFonts.inter(textStyle: base_.bodySmall, color: AppColors.textSecondary),
      labelLarge: GoogleFonts.spaceGrotesk(textStyle: base_.labelLarge, color: AppColors.textPrimary, fontWeight: FontWeight.w600),
      labelMedium: GoogleFonts.inter(textStyle: base_.labelMedium, color: AppColors.textPrimary),
      labelSmall: GoogleFonts.inter(textStyle: base_.labelSmall, color: AppColors.textSecondary),
    );

    return base.copyWith(
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.textPrimary,
        centerTitle: true,
        elevation: 0,
        titleTextStyle: GoogleFonts.spaceGrotesk(
          color: AppColors.textPrimary,
          fontSize: 20,
          fontWeight: FontWeight.w600,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
          side: const BorderSide(color: AppColors.border),
        ),
      ),
      dividerTheme: const DividerThemeData(color: AppColors.border, thickness: 1),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.accent,
          foregroundColor: AppColors.onAccent,
          minimumSize: const Size.fromHeight(kMinTapHeight),
          textStyle: GoogleFonts.spaceGrotesk(fontWeight: FontWeight.w600, fontSize: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.button),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.textPrimary,
          side: const BorderSide(color: AppColors.border),
          minimumSize: const Size.fromHeight(kMinTapHeight),
          textStyle: GoogleFonts.spaceGrotesk(fontWeight: FontWeight.w600, fontSize: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.button),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.accent,
          minimumSize: const Size.fromHeight(kMinTapHeight),
        ),
      ),
      iconTheme: const IconThemeData(color: AppColors.textPrimary),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface2,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        labelStyle: const TextStyle(color: AppColors.textSecondary),
        hintStyle: const TextStyle(color: AppColors.textSecondary),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.button),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.button),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.button),
          borderSide: const BorderSide(color: AppColors.accent, width: 2),
        ),
      ),
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: AppColors.surface2,
        contentTextStyle: TextStyle(color: AppColors.textPrimary),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.accent,
        linearTrackColor: AppColors.trackInactive,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.surface2,
        labelStyle: const TextStyle(color: AppColors.textPrimary),
        side: const BorderSide(color: AppColors.border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      listTileTheme: const ListTileThemeData(
        textColor: AppColors.textPrimary,
        iconColor: AppColors.textPrimary,
      ),
    );
  }
}

/// Estilo padrão para nomes científicos — itálico, conforme identidade visual.
const TextStyle scientificNameStyle = TextStyle(
  fontStyle: FontStyle.italic,
  color: AppColors.textSecondary,
);
