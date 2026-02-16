class SavedBook {
  const SavedBook({
    required this.id,
    required this.title,
    required this.filePath,
  });

  final String id;
  final String title;
  final String filePath;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'filePath': filePath,
      };

  static SavedBook fromJson(Map<String, dynamic> json) => SavedBook(
        id: json['id'] as String,
        title: json['title'] as String,
        filePath: json['filePath'] as String,
      );
}

class ChapterInfo {
  const ChapterInfo({required this.title, required this.startWordIndex});

  final String title;
  final int startWordIndex;
}

class BookContent {
  const BookContent({
    required this.title,
    required this.words,
    required this.chapters,
  });

  final String title;
  final List<String> words;
  final List<ChapterInfo> chapters;
}
