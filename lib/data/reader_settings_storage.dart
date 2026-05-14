import 'package:shared_preferences/shared_preferences.dart';

const _keyWpm = 'amblyo_reader_wpm';
const _keyFontSize = 'amblyo_reader_font_size';
const _keyPageViewFontSize = 'amblyo_reader_page_view_font_size';
const _keyConvergenceOffset = 'amblyo_reader_convergence_offset';
const _defaultPageViewFontSize = 20.0;

Future<int> loadWpm(int defaultWpm) async {
  final prefs = await SharedPreferences.getInstance();
  return prefs.getInt(_keyWpm) ?? defaultWpm;
}

Future<void> saveWpm(int wpm) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setInt(_keyWpm, wpm);
}

Future<double> loadFontSize(double defaultFontSize) async {
  final prefs = await SharedPreferences.getInstance();
  return prefs.getDouble(_keyFontSize) ?? defaultFontSize;
}

Future<void> saveFontSize(double fontSize) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setDouble(_keyFontSize, fontSize);
}

Future<double> loadConvergenceOffset() async {
  final prefs = await SharedPreferences.getInstance();
  return prefs.getDouble(_keyConvergenceOffset) ?? 0.0;
}

Future<void> saveConvergenceOffset(double offset) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setDouble(_keyConvergenceOffset, offset);
}

Future<double> loadPageViewFontSize() async {
  final prefs = await SharedPreferences.getInstance();
  return prefs.getDouble(_keyPageViewFontSize) ?? _defaultPageViewFontSize;
}

Future<void> savePageViewFontSize(double fontSize) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setDouble(_keyPageViewFontSize, fontSize);
}
