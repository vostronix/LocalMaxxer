import 'package:emberaide/barrel.dart';

/// Colors that have no place in Material's [ColorScheme].
@immutable
final class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.sidebar,
    required this.codeBackground,
    required this.success,
    required this.warning,
    required this.accentText,
    required this.logo,
    required this.logoTop,
    required this.logoBottom,
    required this.syntaxKeyword,
    required this.syntaxString,
    required this.syntaxNumber,
  });

  final Color sidebar;
  final Color codeBackground;
  final Color success;
  final Color warning;

  /// The accent color, readable as text on the background.
  final Color accentText;

  /// The tile of the logo, and the eyes of the flame.
  final Color logo;

  /// The tip and the bottom of the flame.
  final Color logoTop;
  final Color logoBottom;
  final Color syntaxKeyword;
  final Color syntaxString;
  final Color syntaxNumber;

  @override
  AppColors copyWith() => this;

  @override
  AppColors lerp(AppColors? other, double t) {
    if (other == null) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppColors(
      sidebar: mix(sidebar, other.sidebar),
      codeBackground: mix(codeBackground, other.codeBackground),
      success: mix(success, other.success),
      warning: mix(warning, other.warning),
      accentText: mix(accentText, other.accentText),
      logo: mix(logo, other.logo),
      logoTop: mix(logoTop, other.logoTop),
      logoBottom: mix(logoBottom, other.logoBottom),
      syntaxKeyword: mix(syntaxKeyword, other.syntaxKeyword),
      syntaxString: mix(syntaxString, other.syntaxString),
      syntaxNumber: mix(syntaxNumber, other.syntaxNumber),
    );
  }
}

@immutable
final class AppSpacing extends ThemeExtension<AppSpacing> {
  const AppSpacing({
    this.xxs = 2,
    this.xs = 4,
    this.s = 8,
    this.m = 12,
    this.l = 16,
    this.xl = 24,
    this.xxl = 40,
  });

  final double xxs;
  final double xs;
  final double s;
  final double m;
  final double l;
  final double xl;
  final double xxl;

  @override
  AppSpacing copyWith() => this;

  @override
  AppSpacing lerp(AppSpacing? other, double t) => other ?? this;
}

@immutable
final class AppSizes extends ThemeExtension<AppSizes> {
  const AppSizes({
    this.iconS = 16,
    this.iconM = 20,
    this.logoS = 28,
    this.logoL = 72,
    this.statusDot = 8,
    this.spinner = 16,
    this.stroke = 2,
    this.sidebarWidth = 272,
    this.sidebarBreakpoint = 860,
    this.contentWidth = 820,
    this.dialogWidth = 420,
    this.menuWidth = 320,
    this.numberField = 140,
    this.composerLines = 10,
    this.detailHeight = 280,
    this.thumbnail = 260,
    this.radiusS = 8,
    this.radiusM = 12,
  });

  final double iconS;
  final double iconM;
  final double logoS;
  final double logoL;
  final double statusDot;
  final double spinner;
  final double stroke;
  final double sidebarWidth;

  /// Windows narrower than this get a rail instead of the sidebar.
  final double sidebarBreakpoint;
  final double contentWidth;
  final double dialogWidth;
  final double menuWidth;
  final double numberField;
  final int composerLines;

  /// The most height a tool's output takes before it scrolls.
  final double detailHeight;
  final double thumbnail;
  final double radiusS;
  final double radiusM;

  @override
  AppSizes copyWith() => this;

  @override
  AppSizes lerp(AppSizes? other, double t) => other ?? this;
}

extension AppThemeContext on BuildContext {
  ThemeData get theme => Theme.of(this);
  ColorScheme get scheme => theme.colorScheme;
  TextTheme get texts => theme.textTheme;
  AppColors get colors => theme.extension<AppColors>()!;
  AppSpacing get spacing => theme.extension<AppSpacing>()!;
  AppSizes get sizes => theme.extension<AppSizes>()!;

  TextStyle get codeStyle => texts.bodySmall!.copyWith(
    fontFamily: AppTheme.codeFont,
    fontFamilyFallback: AppTheme.codeFallback,
  );
}
