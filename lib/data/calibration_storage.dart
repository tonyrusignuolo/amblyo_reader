import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/calibration.dart';

const _key = 'amblyo_reader_calibration';

Future<Calibration> loadCalibration() async {
  final prefs = await SharedPreferences.getInstance();
  final raw = prefs.getString(_key);
  if (raw == null) return const Calibration();
  try {
    return Calibration.fromJson(
      jsonDecode(raw) as Map<String, dynamic>,
    );
  } catch (_) {
    return const Calibration();
  }
}

Future<void> saveCalibration(Calibration c) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setString(_key, jsonEncode(c.toJson()));
}
