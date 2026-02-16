import 'package:flutter/material.dart';
import '../data/epub_loader.dart';
import '../data/passages.dart';
import '../data/reader_settings_storage.dart';
import '../models/saved_book.dart';
import '../utils/page_break.dart';
import 'reader_screen.dart';

const _defaultPageViewFontSize = 20.0;
const _minPageViewFontSize = 12.0;
const _maxPageViewFontSize = 36.0;
const _contentPadding = 24.0;

class PageViewScreen extends StatefulWidget {
  const PageViewScreen({super.key, required this.book});

  final SavedBook book;

  @override
  State<PageViewScreen> createState() => _PageViewScreenState();
}

class _PageViewScreenState extends State<PageViewScreen> {
  BookContent? _content;
  List<int> _pageStarts = [];
  int _currentPageIndex = 0;
  double _fontSize = _defaultPageViewFontSize;
  bool _loaded = false;
  String? _error;
  double _lastWidth = 0;
  double _lastHeight = 0;

  List<String> get _currentPageWords {
    if (_content == null || _pageStarts.length < 2) return [];
    final words = _content!.words;
    final idx = _currentPageIndex.clamp(0, _pageStarts.length - 2);
    final start = _pageStarts[idx];
    final end = _pageStarts[idx + 1];
    return words.sublist(start, end.clamp(0, words.length));
  }

  int get _currentPageStartWordIndex {
    if (_pageStarts.length < 2) return 0;
    final idx = _currentPageIndex.clamp(0, _pageStarts.length - 2);
    return _pageStarts[idx];
  }

  int _pageForWordIndex(int wordIndex) {
    if (_pageStarts.isEmpty) return 0;
    for (var i = _pageStarts.length - 1; i >= 0; i--) {
      if (wordIndex >= _pageStarts[i]) return i.clamp(0, _pageStarts.length - 2);
    }
    return 0;
  }

  bool _isComputingPages = false;

  Future<void> _computePageStarts(double width, double height) async {
    if (_content == null || width <= 0 || height <= 0 || _isComputingPages) return;
    final words = _content!.words;
    if (words.isEmpty) return;
    _isComputingPages = true;
    try {
      final maxW = width - _contentPadding * 2;
      final maxH = height;
      final starts = <int>[0];
      var i = 0;
      const yieldEvery = 15;
      while (i < words.length) {
        final n = wordsThatFit(
          words: words,
          startIndex: i,
          maxWidth: maxW,
          maxHeight: maxH,
          fontSize: _fontSize,
        );
        final step = n > 0 ? n : 1;
        i += step;
        starts.add(i);
        if (starts.length % yieldEvery == 0) await Future.delayed(Duration.zero);
      }
      if (mounted && starts.length >= 2) {
        setState(() {
          _pageStarts = starts;
          _currentPageIndex = _currentPageIndex.clamp(0, _pageStarts.length - 2);
        });
      }
    } catch (e, st) {
      debugPrintStack(stackTrace: st, label: '_computePageStarts');
      if (mounted) setState(() => _error = 'Error computing pages: $e');
    } finally {
      _isComputingPages = false;
    }
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final content = await loadBookContentFromPath(widget.book.filePath);
      final fontSize = await loadPageViewFontSize();
      if (!mounted) return;
      if (content == null) {
        setState(() {
          _error = 'Could not load book';
          _loaded = true;
        });
        return;
      }
      setState(() {
        _content = content;
        _fontSize = fontSize.clamp(_minPageViewFontSize, _maxPageViewFontSize);
        _loaded = true;
      });
    } catch (e, st) {
      if (!mounted) return;
      setState(() {
        _error = 'Error loading book: $e';
        _loaded = true;
      });
      debugPrintStack(stackTrace: st, label: 'PageViewScreen._load');
    }
  }

  void _openFusionAtWord(int wordIndex) {
    if (_content == null) return;
    final passage = Passage(
      title: _content!.title,
      text: _content!.words.join(' '),
    );
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => ReaderScreen(
          passage: passage,
          startWordIndex: wordIndex.clamp(0, _content!.words.length - 1),
        ),
      ),
    );
  }

  void _goPrevPage() {
    if (_currentPageIndex > 0) {
      setState(() => _currentPageIndex--);
    }
  }

  void _goNextPage() {
    if (_pageStarts.length >= 2 && _currentPageIndex < _pageStarts.length - 2) {
      setState(() => _currentPageIndex++);
    }
  }

  void _onPageTap(TapDownDetails details) {
    final w = details.globalPosition.dx;
    final screenWidth = MediaQuery.sizeOf(context).width;
    if (w < screenWidth * 0.35) {
      _goPrevPage();
    } else if (w > screenWidth * 0.65) {
      _goNextPage();
    }
  }

  void _showToc() {
    if (_content == null) return;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.5,
        minChildSize: 0.25,
        maxChildSize: 0.9,
        expand: false,
        builder: (context, scrollController) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'Table of Contents',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: ListView.builder(
                controller: scrollController,
                itemCount: _content!.chapters.length,
                itemBuilder: (context, i) {
                  final ch = _content!.chapters[i];
                  return ListTile(
                    title: Text(
                      ch.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    onTap: () {
                      setState(() {
                        _currentPageIndex = _pageForWordIndex(ch.startWordIndex);
                      });
                      Navigator.pop(context);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showSettings() {
    showModalBottomSheet(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheetState) {
          return Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Text size',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Slider(
                  value: _fontSize.clamp(_minPageViewFontSize, _maxPageViewFontSize),
                  min: _minPageViewFontSize,
                  max: _maxPageViewFontSize,
                  divisions: ((_maxPageViewFontSize - _minPageViewFontSize) / 2).round(),
                  onChanged: (v) {
                    setSheetState(() => _fontSize = v);
                    setState(() => _fontSize = v);
                    savePageViewFontSize(v);
                    if (_lastWidth > 0 && _lastHeight > 0) {
                      _computePageStarts(_lastWidth, _lastHeight);
                    }
                  },
                ),
                Text('${_fontSize.round()}'),
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) {
      return Scaffold(
        appBar: AppBar(title: Text(widget.book.title)),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    if (_error != null) {
      return Scaffold(
        appBar: AppBar(title: Text(widget.book.title)),
        body: Center(child: Text(_error!)),
      );
    }
    if (_content == null || _content!.words.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(widget.book.title)),
        body: const Center(child: Text('No content')),
      );
    }

    final t = Theme.of(context);
    final bottomBarHeight = 72.0;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.book.title,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.menu_book),
            tooltip: 'Table of contents',
            onPressed: _showToc,
          ),
          IconButton(
            icon: const Icon(Icons.settings),
            tooltip: 'Settings',
            onPressed: _showSettings,
          ),
        ],
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final contentWidth = constraints.maxWidth;
            final contentHeight = constraints.maxHeight - bottomBarHeight;
            if (contentWidth != _lastWidth || contentHeight != _lastHeight) {
              _lastWidth = contentWidth;
              _lastHeight = contentHeight;
              if (contentWidth > 50 && contentHeight > 50) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  _computePageStarts(contentWidth, contentHeight);
                });
              }
            }
            final pageWords = _currentPageWords;
            final pageStart = _currentPageStartWordIndex;
            final canGoPrev = _currentPageIndex > 0;
            final canGoNext = _pageStarts.length >= 2 && _currentPageIndex < _pageStarts.length - 2;

            return Column(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTapDown: _onPageTap,
                    behavior: HitTestBehavior.opaque,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: _contentPadding, vertical: 16),
                      child: _pageStarts.length < 2
                          ? const Center(child: CircularProgressIndicator())
                          : _PageText(
                              pageWords: pageWords,
                              pageStartWordIndex: pageStart,
                              fontSize: _fontSize,
                              onWordTap: _openFusionAtWord,
                            ),
                    ),
                  ),
                ),
                const Divider(height: 1),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.chevron_left),
                            onPressed: canGoPrev ? _goPrevPage : null,
                          ),
                          Text(
                            '${_currentPageIndex + 1} / ${_pageStarts.length}',
                            style: t.textTheme.bodySmall,
                          ),
                          IconButton(
                            icon: const Icon(Icons.chevron_right),
                            onPressed: canGoNext ? _goNextPage : null,
                          ),
                        ],
                      ),
                      Text(
                        'Tap sides to turn • Tap word for fusion mode',
                        style: t.textTheme.bodySmall?.copyWith(
                          color: t.colorScheme.onSurface.withOpacity(0.6),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _PageText extends StatelessWidget {
  const _PageText({
    required this.pageWords,
    required this.pageStartWordIndex,
    required this.fontSize,
    required this.onWordTap,
  });

  final List<String> pageWords;
  final int pageStartWordIndex;
  final double fontSize;
  final void Function(int wordIndex) onWordTap;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        for (var i = 0; i < pageWords.length; i++) ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 1, vertical: 2),
            child: GestureDetector(
              onTap: () => onWordTap(pageStartWordIndex + i),
              child: Text(
                pageWords[i],
                style: TextStyle(fontSize: fontSize, height: 1.5),
              ),
            ),
          ),
          if (i < pageWords.length - 1) const Text(' '),
        ],
      ],
    );
  }
}
