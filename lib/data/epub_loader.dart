import 'dart:io';

import 'package:epub_parser/epub_parser.dart';
import 'package:file_picker/file_picker.dart';
import 'package:html/parser.dart' show parse;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import 'library_storage.dart';
import 'passages.dart';
import '../models/saved_book.dart';

String _htmlToText(String html) {
  final doc = parse(html);
  return doc.body?.text ?? '';
}

List<String> _textToWords(String text) {
  return text
      .replaceAll(RegExp(r'[^\w\s]'), ' ')
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty)
      .toList();
}

void _collectChapterText(EpubChapter chapter, StringBuffer buffer) {
  buffer.writeln(_htmlToText(chapter.HtmlContent ?? ''));
  for (final sub in chapter.SubChapters ?? <EpubChapter>[]) {
    _collectChapterText(sub, buffer);
  }
}

Future<Passage?> loadPassageFromEpubBytes(List<int> bytes) async {
  try {
    final content = await loadBookContentFromBytes(bytes);
    if (content == null || content.words.isEmpty) return null;
    final text = content.words.join(' ');
    return Passage(title: content.title, text: text);
  } catch (_) {
    return null;
  }
}

Future<BookContent?> loadBookContentFromBytes(List<int> bytes) async {
  try {
    final book = await EpubReader.readBook(bytes);
    final chapters = book.Chapters ?? <EpubChapter>[];
    final allWords = <String>[];
    final chapterInfos = <ChapterInfo>[];
    for (final chapter in chapters) {
      final buffer = StringBuffer();
      _collectChapterText(chapter, buffer);
      final text = buffer.toString().trim();
      final words = _textToWords(text);
      if (words.isNotEmpty) {
        chapterInfos.add(ChapterInfo(
          title: chapter.Title?.isNotEmpty == true ? chapter.Title! : 'Chapter',
          startWordIndex: allWords.length,
        ));
        allWords.addAll(words);
      }
    }
    if (allWords.isEmpty) return null;
    final title = book.Title?.isNotEmpty == true ? book.Title! : 'EPUB';
    return BookContent(title: title, words: allWords, chapters: chapterInfos);
  } catch (_) {
    return null;
  }
}

Future<BookContent?> loadBookContentFromPath(String path) async {
  try {
    final file = File(path);
    if (!await file.exists()) return null;
    final bytes = await file.readAsBytes();
    return loadBookContentFromBytes(bytes);
  } catch (_) {
    return null;
  }
}

Future<Passage?> pickEpubAndLoad() async {
  final result = await FilePicker.platform.pickFiles(
    type: FileType.custom,
    allowedExtensions: ['epub'],
    withData: true,
  );
  if (result == null || result.files.isEmpty) return null;
  final file = result.files.single;
  final bytes = file.bytes;
  if (bytes == null) return null;
  return loadPassageFromEpubBytes(bytes);
}

Future<SavedBook?> pickEpubAndAddToLibrary() async {
  final result = await FilePicker.platform.pickFiles(
    type: FileType.custom,
    allowedExtensions: ['epub'],
    withData: true,
  );
  if (result == null || result.files.isEmpty) return null;
  final file = result.files.single;
  final bytes = file.bytes;
  if (bytes == null) return null;
  final content = await loadBookContentFromBytes(bytes);
  if (content == null) return null;
  final dir = await getApplicationDocumentsDirectory();
  final booksDir = Directory('${dir.path}/books');
  if (!await booksDir.exists()) await booksDir.create(recursive: true);
  final id = const Uuid().v4();
  final path = '${booksDir.path}/$id.epub';
  await File(path).writeAsBytes(bytes);
  final saved = SavedBook(id: id, title: content.title, filePath: path);
  await addSavedBook(saved);
  return saved;
}
