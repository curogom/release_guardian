import 'package:material_ui/material_ui.dart';

const ink = Color(0xff20382f);
const muted = Color(0xff516b60);
const canvasColor = Color(0xfff4f1de);
const panel = Color(0xfffffcf0);
const edge = Color(0xffc1ceac);
const mint = Color(0xff16785f);
const amber = Color(0xff925515);
const red = Color(0xffac3947);
const mutedStyle = TextStyle(color: muted, fontSize: 11);

ThemeData guardianTheme() => ThemeData(
  useMaterial3: true,
  brightness: Brightness.light,
  colorScheme: ColorScheme.fromSeed(
    seedColor: mint,
    brightness: Brightness.light,
  ),
  scaffoldBackgroundColor: canvasColor,
  fontFamily: 'Guardian KR',
  fontFamilyFallback: const ['Apple SD Gothic Neo', 'Noto Sans KR', 'sans-serif'],
);
