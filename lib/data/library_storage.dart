import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/saved_book.dart';

const _key = 'amblyo_reader_library';

Future<List<SavedBook>> getSavedBooks() async {
  final prefs = await SharedPreferences.getInstance();
  final raw = prefs.getString(_key);
  if (raw == null) return [];
  try {
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => SavedBook.fromJson(e as Map<String, dynamic>))
        .toList();
  } catch (_) {
    return [];
  }
}

Future<void> addSavedBook(SavedBook book) async {
  final list = await getSavedBooks();
  if (list.any((b) => b.id == book.id)) return;
  list.add(book);
  await _save(list);
}

Future<void> removeSavedBook(String id) async {
  final list = await getSavedBooks();
  list.removeWhere((b) => b.id == id);
  await _save(list);
}

Future<void> _save(List<SavedBook> list) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setString(
    _key,
    jsonEncode(list.map((e) => e.toJson()).toList()),
  );
}
