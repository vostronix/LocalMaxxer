import 'package:emberaide/barrel.dart';

/// The look of the app: everything visual comes from these two themes.
abstract final class AppTheme {
  static const codeFont = 'monospace';
  static const codeFallback = ['Menlo', 'Consolas', 'DejaVu Sans Mono'];

  static const _accent = Color(0xFFFF6A14);
  static const _ink = Color(0xFF141413);
  static const _sizes = AppSizes();
  static const _spacing = AppSpacing();

  static final dark = _build(
    const ColorScheme.dark(
      primary: _accent,
      onPrimary: _ink,
      primaryContainer: Color(0xFF3D2415),
      onPrimaryContainer: Color(0xFFFFC9A6),
      secondary: Color(0xFFB9B7B1),
      onSecondary: _ink,
      secondaryContainer: Color(0xFF2D2C29),
      onSecondaryContainer: Color(0xFFECEBE8),
      error: Color(0xFFE5675F),
      onError: _ink,
      surface: _ink,
      onSurface: Color(0xFFECEBE8),
      onSurfaceVariant: Color(0xFFA3A19A),
      surfaceContainerLowest: Color(0xFF10100F),
      surfaceContainerLow: Color(0xFF181817),
      surfaceContainer: Color(0xFF1E1D1C),
      surfaceContainerHigh: Color(0xFF252422),
      surfaceContainerHighest: Color(0xFF2D2C29),
      outline: Color(0xFF3B3A36),
      outlineVariant: Color(0xFF2E2D2A),
      inverseSurface: Color(0xFFECEBE8),
      onInverseSurface: _ink,
    ),
    const AppColors(
      sidebar: Color(0xFF181817),
      codeBackground: Color(0xFF10100F),
      success: Color(0xFF5FBF8A),
      warning: Color(0xFFE3B05A),
      accentText: Color(0xFFFF8A3D),
      logo: Color(0xFF2A1B2E),
      logoTop: Color(0xFFF0492E),
      logoBottom: Color(0xFFFFB347),
      syntaxKeyword: Color(0xFFFF8A3D),
      syntaxString: Color(0xFF8CC79B),
      syntaxNumber: Color(0xFF8FB8DE),
    ),
  );

  static final light = _build(
    const ColorScheme.light(
      primary: _accent,
      onPrimary: _ink,
      primaryContainer: Color(0xFFFFE9DC),
      onPrimaryContainer: Color(0xFF6B2A05),
      secondary: Color(0xFF2E2E2E),
      onSecondary: Colors.white,
      secondaryContainer: Color(0xFFFFF1E8),
      onSecondaryContainer: Color(0xFF0F0F0F),
      error: Color(0xFFB3261E),
      surface: Colors.white,
      onSurface: Color(0xFF0F0F0F),
      onSurfaceVariant: Color(0xFF6B6B6B),
      surfaceContainerLowest: Colors.white,
      surfaceContainerLow: Color(0xFFFCFBFA),
      surfaceContainer: Color(0xFFF8F6F4),
      surfaceContainerHigh: Color(0xFFF4F1EE),
      surfaceContainerHighest: Color(0xFFEFEBE7),
      outline: Color(0xFFD6D6D6),
      outlineVariant: Color(0xFFE9E9E9),
      inverseSurface: Color(0xFF2E2E2E),
      onInverseSurface: Colors.white,
    ),
    const AppColors(
      sidebar: Color(0xFFFCFBFA),
      codeBackground: Color(0xFFF8F6F4),
      success: Color(0xFF1F7A4A),
      warning: Color(0xFF8A5A00),
      accentText: Color(0xFFC4500F),
      logo: Color(0xFF2A1B2E),
      logoTop: Color(0xFFF0492E),
      logoBottom: Color(0xFFFFB347),
      syntaxKeyword: Color(0xFFB5460A),
      syntaxString: Color(0xFF1F7A4A),
      syntaxNumber: Color(0xFF1D5F9A),
    ),
  );

  static ThemeData _build(ColorScheme scheme, AppColors colors) {
    final base = ThemeData(colorScheme: scheme, visualDensity: .compact);
    final texts = _texts(base.textTheme);
    final small = BorderRadius.circular(_sizes.radiusS);
    final medium = BorderRadius.circular(_sizes.radiusM);
    final smallShape = RoundedRectangleBorder(borderRadius: small);
    final mediumShape = RoundedRectangleBorder(
      borderRadius: medium,
      side: BorderSide(color: scheme.outlineVariant),
    );
    final button = ButtonStyle(
      shape: WidgetStatePropertyAll(smallShape),
      textStyle: WidgetStatePropertyAll(texts.labelLarge),
      padding: WidgetStatePropertyAll(
        .symmetric(horizontal: _spacing.l, vertical: _spacing.m),
      ),
    );
    OutlineInputBorder inputBorder(Color color) => OutlineInputBorder(
      borderRadius: small,
      borderSide: BorderSide(color: color),
    );

    return base.copyWith(
      scaffoldBackgroundColor: scheme.surface,
      textTheme: texts,
      extensions: [colors, _spacing, _sizes],
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: texts.titleMedium?.copyWith(color: scheme.onSurface),
        shape: Border(bottom: BorderSide(color: scheme.outlineVariant)),
      ),
      cardTheme: CardThemeData(
        color: scheme.surfaceContainer,
        elevation: 0,
        margin: EdgeInsets.zero,
        clipBehavior: .antiAlias,
        shape: mediumShape,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: Colors.transparent,
        selectedColor: scheme.primaryContainer,
        side: BorderSide(color: scheme.outlineVariant),
        shape: smallShape,
        labelStyle: texts.labelMedium?.copyWith(color: scheme.onSurface),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surfaceContainer,
        shape: mediumShape,
        titleTextStyle: texts.titleMedium?.copyWith(color: scheme.onSurface),
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant,
        space: 1,
        thickness: 1,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(style: button),
      filledButtonTheme: FilledButtonThemeData(style: button),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: button.copyWith(
          foregroundColor: WidgetStatePropertyAll(scheme.onSurface),
          side: WidgetStatePropertyAll(BorderSide(color: scheme.outline)),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: button.copyWith(
          foregroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.disabled)
                ? scheme.onSurfaceVariant
                : colors.accentText,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: scheme.surfaceContainerHigh,
        isDense: true,
        hintStyle: texts.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
        border: inputBorder(scheme.outlineVariant),
        enabledBorder: inputBorder(scheme.outlineVariant),
        focusedBorder: inputBorder(scheme.primary),
      ),
      listTileTheme: ListTileThemeData(
        shape: smallShape,
        selectedTileColor: scheme.surfaceContainerHighest,
        selectedColor: scheme.onSurface,
        iconColor: scheme.onSurfaceVariant,
        titleTextStyle: texts.bodyMedium?.copyWith(color: scheme.onSurface),
        subtitleTextStyle: texts.bodySmall?.copyWith(
          color: scheme.onSurfaceVariant,
        ),
      ),
      menuTheme: MenuThemeData(
        style: MenuStyle(
          backgroundColor: WidgetStatePropertyAll(scheme.surfaceContainerHigh),
          shape: WidgetStatePropertyAll(mediumShape),
        ),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: colors.sidebar,
        indicatorColor: scheme.primaryContainer,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: scheme.primary,
        linearTrackColor: scheme.surfaceContainerHighest,
        borderRadius: small,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: .floating,
        width: _sizes.dialogWidth,
        shape: smallShape,
      ),
      tooltipTheme: const TooltipThemeData(
        waitDuration: Duration(milliseconds: 400),
      ),
    );
  }

  static TextTheme _texts(TextTheme base) => base.copyWith(
    headlineMedium: base.headlineMedium?.copyWith(
      fontSize: 26,
      fontWeight: .w600,
    ),
    titleLarge: base.titleLarge?.copyWith(fontSize: 20, fontWeight: .w600),
    titleMedium: base.titleMedium?.copyWith(fontSize: 16, fontWeight: .w600),
    titleSmall: base.titleSmall?.copyWith(fontSize: 14, fontWeight: .w600),
    bodyMedium: base.bodyMedium?.copyWith(fontSize: 14, height: 1.55),
    bodySmall: base.bodySmall?.copyWith(fontSize: 12.5, height: 1.45),
    labelMedium: base.labelMedium?.copyWith(fontSize: 12.5),
  );
}
