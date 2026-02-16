import 'dart:math';
import 'package:flutter/material.dart';
import '../data/calibration_storage.dart';
import '../models/calibration.dart';
import '../utils/word_colors.dart';

class CalibrateScreen extends StatefulWidget {
  const CalibrateScreen({super.key});

  @override
  State<CalibrateScreen> createState() => _CalibrateScreenState();
}

class _CalibrateScreenState extends State<CalibrateScreen> {
  late Calibration _calibration;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final c = await loadCalibration();
    if (mounted) {
      setState(() {
        _calibration = c;
        _loaded = true;
      });
    }
  }

  Future<void> _save() async {
    await saveCalibration(_calibration);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    final t = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Calibrate'),
        actions: [
          TextButton(
            onPressed: _save,
            child: const Text('Save'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        children: [
          Text(
            'Colors use pure red/green/cyan channels so each lens can fully block one. Try a dark background first—it often filters better.',
            style: t.textTheme.bodyMedium,
          ),
          const SizedBox(height: 24),
          _slider(
            label: 'Background (gray → white). Darker = stronger filter.',
            value: _calibration.backgroundGray,
            onChanged: (v) =>
                setState(() => _calibration = _calibration.copyWith(backgroundGray: v)),
          ),
          const SizedBox(height: 16),
          _slider(
            label: 'Filter strength (push colors toward full for more separation)',
            value: _calibration.channelStrength,
            min: 0.5,
            max: 1.5,
            onChanged: (v) =>
                setState(() => _calibration = _calibration.copyWith(channelStrength: v)),
          ),
          const SizedBox(height: 24),
          _section('Left eye', [
            _lensChooser(
              value: _calibration.leftLens,
              onChanged: (v) =>
                  setState(() => _calibration = _calibration.copyWith(leftLens: v)),
            ),
            _slider(
              label: 'Darker ↔ Brighter',
              value: _calibration.leftLightness,
              onChanged: (v) =>
                  setState(() => _calibration = _calibration.copyWith(leftLightness: v)),
            ),
          ]),
          const SizedBox(height: 24),
          _section('Right eye', [
            _lensChooser(
              value: _calibration.rightLens,
              onChanged: (v) =>
                  setState(() => _calibration = _calibration.copyWith(rightLens: v)),
            ),
            _slider(
              label: 'Darker ↔ Brighter',
              value: _calibration.rightLightness,
              onChanged: (v) =>
                  setState(() => _calibration = _calibration.copyWith(rightLightness: v)),
            ),
          ]),
          const SizedBox(height: 32),
          Text('Preview', style: t.textTheme.titleSmall),
          const SizedBox(height: 8),
          _PreviewWord(calibration: _calibration),
        ],
      ),
    );
  }

  Widget _section(String title, List<Widget> children) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 8),
        ...children,
      ],
    );
  }

  Widget _lensChooser({
    required LensColor value,
    required ValueChanged<LensColor> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: LensColor.values
            .map(
              (l) => Padding(
                padding: const EdgeInsets.only(right: 12),
                child: ChoiceChip(
                  label: Text(l.name),
                  selected: value == l,
                  onSelected: (_) => onChanged(l),
                ),
              ),
            )
            .toList(),
      ),
    );
  }

  Widget _slider({
    required String label,
    required double value,
    double min = 0.0,
    double max = 1.0,
    required ValueChanged<double> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.titleSmall),
        Slider(
          value: value.clamp(min, max),
          min: min,
          max: max,
          onChanged: onChanged,
        ),
      ],
    );
  }
}

class _PreviewWord extends StatelessWidget {
  const _PreviewWord({required this.calibration});

  final Calibration calibration;

  @override
  Widget build(BuildContext context) {
    const word = 'calibrate';
    final colors = letterColorsForWord(
      word,
      calibration,
      anchorColor: calibration.anchorColor,
      random: Random(42),
    );
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: calibration.backgroundColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Center(
        child: RichText(
          text: TextSpan(
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
            children: [
              for (var i = 0; i < word.length; i++)
                TextSpan(
                  text: word[i],
                  style: TextStyle(color: colors[i]),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
