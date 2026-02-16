import 'package:flutter/material.dart';

int wordsThatFit({
  required List<String> words,
  required int startIndex,
  required double maxWidth,
  required double maxHeight,
  required double fontSize,
  double lineHeight = 1.5,
}) {
  if (startIndex >= words.length || maxWidth <= 0 || maxHeight <= 0) return 0;
  final style = TextStyle(fontSize: fontSize, height: lineHeight);
  var count = 0;
  var text = '';
  final painter = TextPainter(
    textDirection: TextDirection.ltr,
    maxLines: null,
  );
  for (var i = startIndex; i < words.length; i++) {
    final add = count == 0 ? words[i] : ' ${words[i]}';
    text += add;
    painter.text = TextSpan(text: text, style: style);
    painter.layout(maxWidth: maxWidth);
    if (painter.height > maxHeight) return count;
    count++;
  }
  return count;
}

List<int> computePageStarts({
  required List<String> words,
  required double maxWidth,
  required double maxHeight,
  required double fontSize,
  double lineHeight = 1.5,
}) {
  if (words.isEmpty || maxWidth <= 0 || maxHeight <= 0) return [0];
  final starts = <int>[0];
  var i = 0;
  while (i < words.length) {
    var n = wordsThatFit(
      words: words,
      startIndex: i,
      maxWidth: maxWidth,
      maxHeight: maxHeight,
      fontSize: fontSize,
      lineHeight: lineHeight,
    );
    if (n == 0) n = 1;
    i += n;
    starts.add(i);
  }
  return starts;
}
