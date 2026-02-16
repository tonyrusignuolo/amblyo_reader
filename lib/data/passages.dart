class Passage {
  const Passage({required this.title, required this.text});
  final String title;
  final String text;
  List<String> get words => text
      .replaceAll(RegExp(r'[^\w\s]'), ' ')
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty)
      .toList();
}

const List<Passage> boilerplatePassages = [
  Passage(
    title: 'Sample 1',
    text: '''
The quick brown fox jumps over the lazy dog. Pack my box with five dozen liquor jugs.
How vexingly quick daft zebras jump. Sphinx of black quartz judge my vow.
''',
  ),
  Passage(
    title: 'Sample 2',
    text: '''
Reading is a skill that improves with practice. Focus on one word at a time and let your eyes fuse the colors together. With patience you can train your brain to merge the images from both eyes into a single clear picture.
''',
  ),
  Passage(
    title: 'Sample 3',
    text: '''
The sun set behind the hills. Birds flew home to their nests. A gentle wind blew through the trees. It was a peaceful end to the day.
''',
  ),
];
