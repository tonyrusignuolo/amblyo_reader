import 'package:flutter/material.dart';
import '../data/epub_loader.dart';
import '../data/library_storage.dart';
import '../data/passages.dart';
import '../models/saved_book.dart';
import 'calibrate_screen.dart';
import 'page_view_screen.dart';
import 'reader_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<SavedBook> _savedBooks = [];
  bool _loadingEpub = false;

  @override
  void initState() {
    super.initState();
    _loadSavedBooks();
  }

  Future<void> _loadSavedBooks() async {
    final list = await getSavedBooks();
    if (mounted) setState(() => _savedBooks = list);
  }

  Future<void> _openEpub() async {
    setState(() => _loadingEpub = true);
    try {
      final saved = await pickEpubAndAddToLibrary();
      if (!mounted) return;
      if (saved != null) {
        setState(() => _savedBooks = [..._savedBooks, saved]);
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => PageViewScreen(book: saved),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _loadingEpub = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Amblyo Reader'),
        actions: [
          IconButton(
            icon: const Icon(Icons.tune),
            tooltip: 'Calibrate',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) => const CalibrateScreen(),
              ),
            ),
          ),
        ],
      ),
      body: _loadingEpub
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.symmetric(vertical: 16),
              children: [
                ListTile(
                  leading: const Icon(Icons.folder_open),
                  title: const Text('Open EPUB'),
                  subtitle: const Text('Add an .epub to your library'),
                  onTap: _openEpub,
                ),
                const Divider(),
                ..._savedBooks.map(
                  (book) => ListTile(
                    leading: const Icon(Icons.menu_book),
                    title: Text(
                      book.title,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: const Text('Tap to open'),
                    trailing: const Icon(Icons.arrow_forward),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (context) => PageViewScreen(book: book),
                      ),
                    ),
                  ),
                ),
                if (_savedBooks.isNotEmpty) const Divider(),
                ...boilerplatePassages.map(
                  (passage) => ListTile(
                    title: Text(passage.title),
                    subtitle: Text(
                      '${passage.words.length} words',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    trailing: const Icon(Icons.arrow_forward),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (context) => ReaderScreen(passage: passage),
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
