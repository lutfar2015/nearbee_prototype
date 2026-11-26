import 'package:material_ui/material_ui.dart';

import 'generated_tokens.dart';

@immutable
class NbColors extends ThemeExtension<NbColors> {
  const NbColors(this.values);

  final Map<String, Color> values;

  Color get bgBase => values['bgBase']!;
  Color get bgCanvas => values['bgCanvas']!;
  Color get surface1 => values['surface1']!;
  Color get surface2 => values['surface2']!;
  Color get surface3 => values['surface3']!;
  Color get scrim => values['scrim']!;
  Color get borderSubtle => values['borderSubtle']!;
  Color get borderStrong => values['borderStrong']!;
  Color get textPrimary => values['textPrimary']!;
  Color get textSecondary => values['textSecondary']!;
  Color get textTertiary => values['textTertiary']!;
  Color get primary => values['primary']!;
  Color get onPrimary => values['onPrimary']!;
  Color get secondary => values['secondary']!;
  Color get onSecondary => values['onSecondary']!;
  Color get accent => values['accent']!;
  Color get accentPressed => values['accentPressed']!;
  Color get accentSubtle => values['accentSubtle']!;
  Color get accentText => values['accentText']!;
  Color get onAccent => values['onAccent']!;
  Color get success => values['success']!;
  Color get warning => values['warning']!;
  Color get error => values['error']!;
  Color get onError => values['onError']!;
  Color get info => values['info']!;
  Color get focus => values['focus']!;
  Color get canvasGlow => values['canvasGlow']!;

  static const dark = NbColors(NbTokenData.darkColors);
  static const light = NbColors(NbTokenData.lightColors);

  @override
  NbColors copyWith({Map<String, Color>? values}) =>
      NbColors(values ?? this.values);

  @override
  NbColors lerp(covariant NbColors? other, double t) {
    if (other == null) return this;
    return NbColors({
      for (final key in values.keys)
        key: Color.lerp(values[key], other.values[key], t)!,
    });
  }
}

@immutable
class NbSpacing extends ThemeExtension<NbSpacing> {
  const NbSpacing(this.values);
  final Map<String, double> values;

  double get xxs => values['xxs']!;
  double get xs => values['xs']!;
  double get sm => values['sm']!;
  double get md => values['md']!;
  double get lg => values['lg']!;
  double get xl => values['xl']!;
  double get xxl => values['xxl']!;
  double get section => values['section']!;

  static const standard = NbSpacing(NbTokenData.spacing);

  @override
  NbSpacing copyWith({Map<String, double>? values}) =>
      NbSpacing(values ?? this.values);

  @override
  NbSpacing lerp(covariant NbSpacing? other, double t) {
    if (other == null) return this;
    return NbSpacing({
      for (final key in values.keys)
        key: values[key]! + (other.values[key]! - values[key]!) * t,
    });
  }
}

@immutable
class NbRadii extends ThemeExtension<NbRadii> {
  const NbRadii(this.values);
  final Map<String, double> values;

  double get xs => values['xs']!;
  double get sm => values['sm']!;
  double get md => values['md']!;
  double get lg => values['lg']!;
  double get xl => values['xl']!;
  double get pill => values['pill']!;

  static const standard = NbRadii(NbTokenData.radii);

  @override
  NbRadii copyWith({Map<String, double>? values}) =>
      NbRadii(values ?? this.values);

  @override
  NbRadii lerp(covariant NbRadii? other, double t) {
    if (other == null) return this;
    return NbRadii({
      for (final key in values.keys)
        key: values[key]! + (other.values[key]! - values[key]!) * t,
    });
  }
}

@immutable
class NbMotion extends ThemeExtension<NbMotion> {
  const NbMotion({
    required this.instant,
    required this.fast,
    required this.base,
    required this.slow,
    required this.screen,
    required this.standard,
    required this.decelerate,
    required this.accelerate,
    required this.orbitInnerSeconds,
    required this.orbitOuterSeconds,
    required this.springMass,
    required this.springStiffness,
    required this.springDamping,
  });
  final Duration instant;
  final Duration fast;
  final Duration base;
  final Duration slow;
  final Duration screen;
  final Curve standard;
  final Curve decelerate;
  final Curve accelerate;
  final double orbitInnerSeconds;
  final double orbitOuterSeconds;
  final double springMass;
  final double springStiffness;
  final double springDamping;

  static Curve _curve(String name) {
    final points = NbTokenData.curves[name]!;
    return Cubic(points[0], points[1], points[2], points[3]);
  }

  static final tokens = NbMotion(
    instant: Duration(milliseconds: NbTokenData.motion['instant']!.round()),
    fast: Duration(milliseconds: NbTokenData.motion['fast']!.round()),
    base: Duration(milliseconds: NbTokenData.motion['base']!.round()),
    slow: Duration(milliseconds: NbTokenData.motion['slow']!.round()),
    screen: Duration(milliseconds: NbTokenData.motion['screen']!.round()),
    standard: _curve('standard'),
    decelerate: _curve('decelerate'),
    accelerate: _curve('accelerate'),
    orbitInnerSeconds: NbTokenData.motion['orbitInnerSeconds']!,
    orbitOuterSeconds: NbTokenData.motion['orbitOuterSeconds']!,
    springMass: NbTokenData.spring['mass']!,
    springStiffness: NbTokenData.spring['stiffness']!,
    springDamping: NbTokenData.spring['damping']!,
  );

  static Duration respectReduceMotion(
    BuildContext context,
    Duration duration,
  ) => MediaQuery.disableAnimationsOf(context) ? Duration.zero : duration;

  @override
  NbMotion copyWith({
    Duration? instant,
    Duration? fast,
    Duration? base,
    Duration? slow,
    Duration? screen,
    Curve? standard,
    Curve? decelerate,
    Curve? accelerate,
    double? orbitInnerSeconds,
    double? orbitOuterSeconds,
    double? springMass,
    double? springStiffness,
    double? springDamping,
  }) => NbMotion(
    instant: instant ?? this.instant,
    fast: fast ?? this.fast,
    base: base ?? this.base,
    slow: slow ?? this.slow,
    screen: screen ?? this.screen,
    standard: standard ?? this.standard,
    decelerate: decelerate ?? this.decelerate,
    accelerate: accelerate ?? this.accelerate,
    orbitInnerSeconds: orbitInnerSeconds ?? this.orbitInnerSeconds,
    orbitOuterSeconds: orbitOuterSeconds ?? this.orbitOuterSeconds,
    springMass: springMass ?? this.springMass,
    springStiffness: springStiffness ?? this.springStiffness,
    springDamping: springDamping ?? this.springDamping,
  );

  @override
  NbMotion lerp(covariant NbMotion? other, double t) {
    if (other == null) return this;
    Duration mix(Duration a, Duration b) => Duration(
      microseconds:
          (a.inMicroseconds + (b.inMicroseconds - a.inMicroseconds) * t)
              .round(),
    );
    return NbMotion(
      instant: mix(instant, other.instant),
      fast: mix(fast, other.fast),
      base: mix(base, other.base),
      slow: mix(slow, other.slow),
      screen: mix(screen, other.screen),
      standard: t < 0.5 ? standard : other.standard,
      decelerate: t < 0.5 ? decelerate : other.decelerate,
      accelerate: t < 0.5 ? accelerate : other.accelerate,
      orbitInnerSeconds:
          orbitInnerSeconds + (other.orbitInnerSeconds - orbitInnerSeconds) * t,
      orbitOuterSeconds:
          orbitOuterSeconds + (other.orbitOuterSeconds - orbitOuterSeconds) * t,
      springMass: springMass + (other.springMass - springMass) * t,
      springStiffness:
          springStiffness + (other.springStiffness - springStiffness) * t,
      springDamping: springDamping + (other.springDamping - springDamping) * t,
    );
  }
}

@immutable
class NbText extends ThemeExtension<NbText> {
  const NbText(this.styles);
  final Map<String, TextStyle> styles;

  TextStyle get display => styles['display']!;
  TextStyle get h1 => styles['h1']!;
  TextStyle get h2 => styles['h2']!;
  TextStyle get h3 => styles['h3']!;
  TextStyle get title => styles['title']!;
  TextStyle get bodyL => styles['bodyL']!;
  TextStyle get body => styles['body']!;
  TextStyle get bodyStrong => styles['bodyStrong']!;
  TextStyle get caption => styles['caption']!;
  TextStyle get overline => styles['overline']!;
  TextStyle get button => styles['button']!;
  TextStyle get numeric => styles['numeric']!;

  static NbText forColors(NbColors colors) {
    final styles = <String, TextStyle>{};
    for (final entry in NbTokenData.typography.entries) {
      final values = entry.value;
      final font = values['font']! as String;
      final weight = values['weight']! as int;
      styles[entry.key] = TextStyle(
        fontFamily: font,
        fontSize: (values['size']! as num).toDouble(),
        height:
            (values['lineHeight']! as num).toDouble() /
            (values['size']! as num).toDouble(),
        fontWeight: FontWeight.values[weight ~/ 100 - 1],
        letterSpacing: (values['letterSpacing']! as num).toDouble(),
        color: colors.textPrimary,
        fontFeatures: entry.key == 'numeric'
            ? const [FontFeature.tabularFigures()]
            : null,
      );
    }
    return NbText(styles);
  }

  @override
  NbText copyWith({Map<String, TextStyle>? styles}) =>
      NbText(styles ?? this.styles);

  @override
  NbText lerp(covariant NbText? other, double t) {
    if (other == null) return this;
    return NbText({
      for (final key in styles.keys)
        key: TextStyle.lerp(styles[key], other.styles[key], t)!,
    });
  }
}

ThemeData buildNbTheme({required bool dark}) {
  final colors = dark ? NbColors.dark : NbColors.light;
  final primaryScheme = ColorScheme(
    brightness: dark ? Brightness.dark : Brightness.light,
    primary: colors.primary,
    onPrimary: colors.onPrimary,
    secondary: colors.accent,
    onSecondary: colors.onAccent,
    error: colors.error,
    onError: colors.onError,
    surface: colors.surface1,
    onSurface: colors.textPrimary,
  );
  return ThemeData(
    useMaterial3: true,
    brightness: dark ? Brightness.dark : Brightness.light,
    scaffoldBackgroundColor: colors.bgBase,
    colorScheme: primaryScheme,
    fontFamily: 'Manrope',
    extensions: [
      colors,
      NbSpacing.standard,
      NbRadii.standard,
      NbMotion.tokens,
      NbText.forColors(colors),
    ],
    appBarTheme: AppBarTheme(
      backgroundColor: colors.bgBase,
      foregroundColor: colors.textPrimary,
      elevation: 0,
      centerTitle: true,
    ),
    dividerColor: colors.borderSubtle,
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: colors.accent,
      selectionColor: colors.accent.withValues(alpha: 0.3),
      selectionHandleColor: colors.accent,
    ),
  );
}

extension NbThemeContext on BuildContext {
  NbColors get nbColors => Theme.of(this).extension<NbColors>()!;
  NbSpacing get nbSpacing => Theme.of(this).extension<NbSpacing>()!;
  NbRadii get nbRadii => Theme.of(this).extension<NbRadii>()!;
  NbMotion get nbMotion => Theme.of(this).extension<NbMotion>()!;
  NbText get nbText => Theme.of(this).extension<NbText>()!;
}
