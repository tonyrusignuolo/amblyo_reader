import 'dart:async';
import 'package:flutter/material.dart';
import '../data/calibration_storage.dart';
import '../data/passages.dart';
import '../data/reader_settings_storage.dart';
import '../models/calibration.dart';
import '../utils/word_colors.dart';

const _baseTextStyle = TextStyle(
  fontWeight: FontWeight.bold,
  fontFamily: 'monospace',
);

class ReaderScreen extends StatefulWidget {
  const ReaderScreen({
    super.key,
    required this.passage,
    this.startWordIndex = 0,
  });

  final Passage passage;
  final int startWordIndex;

  @override
  State<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends State<ReaderScreen> {
  static const int _minWpm = 1;
  static const int _maxWpm = 300;
  static const int _defaultWpm = 60;
  static const double _minFontSize = 16;
  static const double _maxFontSize = 96;
  static const double _defaultFontSize = 36;
  static const double _minConvergenceOffset = -60.0;
  static const double _maxConvergenceOffset = 60.0;

  Calibration? _calibration;
  int _wordIndex = 0;
  int _wpm = _defaultWpm;
  double _fontSizeSp = _defaultFontSize;
  double _convergenceOffset = 0.0;
  Timer? _timer;
  bool _loaded = false;

  List<String> get _words => widget.passage.words;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    final c = await loadCalibration();
    final wpm = await loadWpm(_defaultWpm);
    final fontSize = await loadFontSize(_defaultFontSize);
    final convergenceOffset = await loadConvergenceOffset();
    final start = (widget.startWordIndex).clamp(0, widget.passage.words.length - 1);
    if (mounted) {
      setState(() {
        _calibration = c;
        _wordIndex = start;
        _wpm = wpm.clamp(_minWpm, _maxWpm);
        _fontSizeSp = fontSize.clamp(_minFontSize, _maxFontSize);
        _convergenceOffset = convergenceOffset.clamp(_minConvergenceOffset, _maxConvergenceOffset);
        _loaded = true;
      });
      _scheduleNext();
    }
  }

  void _scheduleNext() {
    _timer?.cancel();
    if (!_loaded || _calibration == null || _wordIndex >= _words.length) return;
    final msPerWord = 60000 / _wpm;
    _timer = Timer(Duration(milliseconds: msPerWord.round()), () {
      if (!mounted) return;
      setState(() {
        _wordIndex++;
        if (_wordIndex < _words.length) _scheduleNext();
      });
    });
  }

  String get _convergenceOffsetLabel {
    final px = _convergenceOffset.round();
    if (px == 0) return 'Vergence: 0 px';
    final sign = px > 0 ? '+' : '';
    final dir = px > 0 ? 'diverge' : 'converge';
    return 'Vergence: $sign$px px ($dir)';
  }

  Widget _buildEyeLayer(
    String word,
    List<Color> colors,
    int anchorIdx,
    TextStyle textStyle,
    Color visibleColor,
  ) {
    return Row(
      mainAxisSize: MainAxisSize.max,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Expanded(
          child: Align(
            alignment: Alignment.centerRight,
            child: RichText(
              textAlign: TextAlign.right,
              text: TextSpan(
                style: textStyle,
                children: [
                  for (var i = 0; i < anchorIdx; i++)
                    TextSpan(
                      text: word[i],
                      style: TextStyle(
                        color: colors[i] == visibleColor ? colors[i] : Colors.transparent,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        // Invisible anchor placeholder keeps the layout identical to the visible anchor.
        RichText(
          text: TextSpan(
            style: textStyle.copyWith(color: Colors.transparent),
            text: word[anchorIdx],
          ),
        ),
        Expanded(
          child: Align(
            alignment: Alignment.centerLeft,
            child: RichText(
              textAlign: TextAlign.left,
              text: TextSpan(
                style: textStyle,
                children: [
                  for (var i = anchorIdx + 1; i < word.length; i++)
                    TextSpan(
                      text: word[i],
                      style: TextStyle(
                        color: colors[i] == visibleColor ? colors[i] : Colors.transparent,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  void _setWpm(int wpm) {
    final v = wpm.clamp(_minWpm, _maxWpm);
    setState(() {
      _wpm = v;
      _scheduleNext();
    });
    saveWpm(v);
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded || _calibration == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    if (_wordIndex >= _words.length) {
      return Scaffold(
        appBar: AppBar(title: Text(widget.passage.title)),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'Done',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Back'),
              ),
            ],
          ),
        ),
      );
    }
    final cal = _calibration!;
    final word = _words[_wordIndex];
    final colors = letterColorsForWord(
      word,
      cal,
      anchorColor: cal.anchorColor,
    );
    final anchorIdx = anchorIndexForWord(word);
    final t = Theme.of(context);
    final isLightBg = cal.backgroundGray > 0.5;
    final contrastColor = isLightBg ? Colors.black : Colors.white;
    final textStyle = (t.textTheme.headlineLarge?.copyWith(
      color: contrastColor,
      fontWeight: FontWeight.bold,
      fontFamily: 'monospace',
      fontSize: _fontSizeSp.clamp(_minFontSize, _maxFontSize),
    ) ?? _baseTextStyle.copyWith(color: contrastColor, fontSize: _fontSizeSp));
    return Scaffold(
      backgroundColor: cal.backgroundColor,
      appBar: AppBar(
        title: Text(widget.passage.title),
        backgroundColor: cal.backgroundColor,
        foregroundColor: contrastColor,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Text(
                '$_wordIndex / ${_words.length}',
                style: t.textTheme.bodySmall?.copyWith(
                  color: contrastColor.withOpacity(0.8),
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Transform.translate(
                      offset: Offset(-_convergenceOffset / 2, 0),
                      child: _buildEyeLayer(word, colors, anchorIdx, textStyle, cal.leftColor),
                    ),
                    Transform.translate(
                      offset: Offset(_convergenceOffset / 2, 0),
                      child: _buildEyeLayer(word, colors, anchorIdx, textStyle, cal.rightColor),
                    ),
                    Align(
                      alignment: Alignment.center,
                      child: RichText(
                        text: TextSpan(
                          style: textStyle.copyWith(color: colors[anchorIdx]),
                          text: word[anchorIdx],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    '$_wpm words/min',
                    style: t.textTheme.bodySmall?.copyWith(
                      color: contrastColor.withOpacity(0.8),
                    ),
                  ),
                  Slider(
                    value: _wpm.toDouble(),
                    min: _minWpm.toDouble(),
                    max: _maxWpm.toDouble(),
                    divisions: _maxWpm - _minWpm,
                    onChanged: (v) => _setWpm(v.round()),
                  ),
                  Text(
                    'Font size: ${_fontSizeSp.round()}',
                    style: t.textTheme.bodySmall?.copyWith(
                      color: contrastColor.withOpacity(0.8),
                    ),
                  ),
                  Slider(
                    value: _fontSizeSp.clamp(_minFontSize, _maxFontSize),
                    min: _minFontSize,
                    max: _maxFontSize,
                    divisions: (_maxFontSize - _minFontSize).round(),
                    onChanged: (v) {
                      final size = v.clamp(_minFontSize, _maxFontSize);
                      setState(() => _fontSizeSp = size);
                      saveFontSize(size);
                    },
                  ),
                  Text(
                    _convergenceOffsetLabel,
                    style: t.textTheme.bodySmall?.copyWith(
                      color: contrastColor.withOpacity(0.8),
                    ),
                  ),
                  Slider(
                    value: _convergenceOffset.clamp(_minConvergenceOffset, _maxConvergenceOffset),
                    min: _minConvergenceOffset,
                    max: _maxConvergenceOffset,
                    onChanged: (v) {
                      setState(() => _convergenceOffset = v);
                      saveConvergenceOffset(v);
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
