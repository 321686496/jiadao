import 'dart:ui' show FontFeature;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// 驾道 · 设计 Token
class C {
  static const ink = Color(0xFF0C1116);
  static const ink800 = Color(0xFF141B22);
  static const ink700 = Color(0xFF1B2731);
  static const paper = Color(0xFFF7F5F0);
  static const surface = Color(0xFFFFFFFF);
  static const amber = Color(0xFFFFC53D);
  static const amberDeep = Color(0xFFE8A200);
  static const amberSoft = Color(0xFFFFD873);
  static const mint = Color(0xFF2FD3A5);
  static const mintDeep = Color(0xFF0B6E56);
  static const mintLight = Color(0xFF7DF0CC);
  static const red = Color(0xFFE5533D);
  static const graphite = Color(0xFF5C6672);
  static const muted = Color(0xFF8A929C);
  static const line = Color(0x140C1116);
  static const darkLine = Color(0x1AFFFFFF);
  static const darkBg = Color(0xFF0A0E12);
  static const darkCard = Color(0xFF121920);
  static const darkText = Color(0xFFF2F0EA);
}

class R {
  static const hero = 26.0;
  static const card = 22.0;
  static const list = 18.0;
  static const pill = 999.0;
}

/// 随主题变化的语义色
class Pal extends ThemeExtension<Pal> {
  final Color bg;
  final Color surface;
  final Color text;
  final Color sub;
  final Color muted;
  final Color line;
  final Color tint;

  const Pal({
    required this.bg,
    required this.surface,
    required this.text,
    required this.sub,
    required this.muted,
    required this.line,
    required this.tint,
  });

  static Pal of(BuildContext? context) =>
      (context == null ? null : Theme.of(context).extension<Pal>()) ??
      const Pal(
        bg: C.paper,
        surface: C.surface,
        text: C.ink,
        sub: C.graphite,
        muted: C.muted,
        line: C.line,
        tint: Color(0x0F0C1116),
      );

  @override
  Pal copyWith({
    Color? bg,
    Color? surface,
    Color? text,
    Color? sub,
    Color? muted,
    Color? line,
    Color? tint,
  }) {
    return Pal(
      bg: bg ?? this.bg,
      surface: surface ?? this.surface,
      text: text ?? this.text,
      sub: sub ?? this.sub,
      muted: muted ?? this.muted,
      line: line ?? this.line,
      tint: tint ?? this.tint,
    );
  }

  @override
  Pal lerp(ThemeExtension<Pal>? other, double t) {
    if (other is! Pal) return this;
    return Pal(
      bg: Color.lerp(bg, other.bg, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      text: Color.lerp(text, other.text, t)!,
      sub: Color.lerp(sub, other.sub, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
      line: Color.lerp(line, other.line, t)!,
      tint: Color.lerp(tint, other.tint, t)!,
    );
  }
}

/// 字阶
class Txt {
  static const _tabular = <FontFeature>[FontFeature.tabularFigures()];

  static TextStyle display(BuildContext? c) => TextStyle(
    fontSize: 66,
    height: .95,
    fontWeight: FontWeight.w800,
    letterSpacing: -3.5,
    color: Pal.of(c).text,
    fontFeatures: _tabular,
  );

  static TextStyle h1(BuildContext? c) => TextStyle(
    fontSize: 27,
    height: 1.25,
    fontWeight: FontWeight.w800,
    letterSpacing: -1.0,
    color: Pal.of(c).text,
  );

  static TextStyle h2(BuildContext? c) => TextStyle(
    fontSize: 23,
    height: 1.3,
    fontWeight: FontWeight.w800,
    letterSpacing: -.6,
    color: Pal.of(c).text,
  );

  static TextStyle h3(BuildContext? c) => TextStyle(
    fontSize: 17,
    height: 1.35,
    fontWeight: FontWeight.w700,
    letterSpacing: -.3,
    color: Pal.of(c).text,
  );

  static TextStyle title(BuildContext? c) => TextStyle(
    fontSize: 15,
    height: 1.4,
    fontWeight: FontWeight.w700,
    letterSpacing: -.2,
    color: Pal.of(c).text,
  );

  static TextStyle body(BuildContext? c) => TextStyle(
    fontSize: 13,
    height: 1.7,
    fontWeight: FontWeight.w400,
    color: Pal.of(c).text,
  );

  static TextStyle small(BuildContext? c) => TextStyle(
    fontSize: 11.5,
    height: 1.55,
    fontWeight: FontWeight.w500,
    color: Pal.of(c).sub,
  );

  static TextStyle micro(BuildContext? c) => TextStyle(
    fontSize: 9.5,
    height: 1.4,
    fontWeight: FontWeight.w600,
    letterSpacing: .3,
    color: Pal.of(c).muted,
  );

  static TextStyle label(BuildContext? c) => TextStyle(
    fontSize: 9,
    height: 1.2,
    fontWeight: FontWeight.w600,
    letterSpacing: 2,
    color: Pal.of(c).muted,
  );

  static TextStyle num(BuildContext? c, double size, {Color? color, FontWeight w = FontWeight.w800}) =>
      TextStyle(
        fontSize: size,
        height: 1.05,
        fontWeight: w,
        letterSpacing: -1,
        color: color ?? Pal.of(c).text,
        fontFeatures: _tabular,
      );
}

class AppTheme {
  static ThemeData build(bool dark) {
    final pal = dark
        ? const Pal(
            bg: C.darkBg,
            surface: C.darkCard,
            text: C.darkText,
            sub: Color(0xFFA7B0B8),
            muted: Color(0xFF77828C),
            line: C.darkLine,
            tint: Color(0x14FFFFFF),
          )
        : const Pal(
            bg: C.paper,
            surface: C.surface,
            text: C.ink,
            sub: C.graphite,
            muted: C.muted,
            line: C.line,
            tint: Color(0x0F0C1116),
          );

    final base = dark ? ThemeData.dark() : ThemeData.light();
    final scheme = ColorScheme.fromSeed(
      seedColor: C.amber,
      brightness: dark ? Brightness.dark : Brightness.light,
    ).copyWith(
      primary: C.amber,
      secondary: C.mint,
      error: C.red,
      surface: pal.surface,
      background: pal.bg,
      onPrimary: C.ink,
      onSecondary: C.ink,
    );

    return base.copyWith(
      extensions: <ThemeExtension<dynamic>>[pal],
      colorScheme: scheme,
      scaffoldBackgroundColor: pal.bg,
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
      hoverColor: Colors.transparent,
      dividerColor: pal.line,
      appBarTheme: AppBarTheme(
        backgroundColor: pal.bg,
        elevation: 0,
        centerTitle: false,
        foregroundColor: pal.text,
        titleTextStyle: Txt.h3(null) .copyWith(color: pal.text),
        systemOverlayStyle: dark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: C.amberDeep,
        selectionColor: C.amber.withOpacity(.35),
        selectionHandleColor: C.amberDeep,
      ),
      textTheme: TextTheme(
        displayLarge: Txt.num(null, 66),
        displayMedium: Txt.num(null, 48),
        headlineLarge: Txt.h1(null),
        headlineMedium: Txt.h2(null),
        headlineSmall: Txt.h3(null),
        titleMedium: Txt.title(null),
        bodyMedium: Txt.body(null),
        bodySmall: Txt.small(null),
        labelSmall: Txt.micro(null),
      ).apply(bodyColor: pal.text, displayColor: pal.text),
    );
  }
}
