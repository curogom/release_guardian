import 'package:material_ui/material_ui.dart';

const ink = Color(0xffeef6fa);
const muted = Color(0xff9db2c7);
const canvasColor = Color(0xff09131f);
const panel = Color(0xff111f2f);
const edge = Color(0xff263b4e);
const mint = Color(0xff84ead5);
const amber = Color(0xffffcc89);
const red = Color(0xffff9eaa);
const mutedStyle = TextStyle(color: muted, fontSize: 11);

ThemeData guardianTheme() => ThemeData(
  useMaterial3: true,
  brightness: Brightness.dark,
  colorScheme: ColorScheme.fromSeed(
    seedColor: mint,
    brightness: Brightness.dark,
  ),
  scaffoldBackgroundColor: canvasColor,
  fontFamily: 'Apple SD Gothic Neo',
  fontFamilyFallback: const ['Apple SD Gothic Neo', 'Noto Sans CJK KR'],
);
