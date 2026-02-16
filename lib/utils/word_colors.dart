import 'dart:math';
import 'package:flutter/material.dart';
import '../models/calibration.dart';

int anchorIndexForWord(String word) {
  if (word.isEmpty) return 0;
  return (word.length - 1) ~/ 2;
}

List<Color> letterColorsForWord(
  String word,
  Calibration calibration, {
  Color anchorColor = Colors.white,
  Random? random,
}) {
  final r = random ?? Random();
  if (word.isEmpty) return [];
  final anchor = anchorIndexForWord(word);
  final left = calibration.leftColor;
  final right = calibration.rightColor;
  return List.generate(
    word.length,
    (i) => i == anchor ? anchorColor : (r.nextBool() ? left : right),
  );
}
