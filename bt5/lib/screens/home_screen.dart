import 'package:flutter/material.dart';
import '../db/database_helper.dart';
import '../models/word.dart';

// ── Design tokens ─────────────────────────────────────────────────────────────
const _bg       = Color(0xFF0D1117);
const _surface  = Color(0xFF161B27);
const _card     = Color(0xFF1C2333);
const _accent   = Color(0xFF58A6FF);
const _accent2  = Color(0xFF3FB950);
const _textMain = Colors.white;
const _textSub  = Color(0xFF8B949E);
const _border   = Color(0xFF30363D);

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _db          = DatabaseHelper.instance;
  final _searchCtrl  = TextEditingController();
  final _focusNode   = FocusNode();

  List<Word> _results    = [];
  bool       _loading    = true;  // true while seeding
  bool       _searching  = false;
  int        _wordCount  = 0;
  String     _query      = '';

  @override
  void initState() {
    super.initState();
    _init();
    _searchCtrl.addListener(_onQueryChanged);
  }

  @override
  void dispose() {
    _searchCtrl.removeListener(_onQueryChanged);
    _searchCtrl.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  // ── Initialisation ────────────────────────────────────────────────────────────

  Future<void> _init() async {
    final seeded = await _db.isSeeded();
    if (!seeded) {
      await _db.seedFromAsset();
    }
    final count = await _db.wordCount();
    if (mounted) {
      setState(() {
        _wordCount = count;
        _loading   = false;
      });
    }
  }

  // ── Search ────────────────────────────────────────────────────────────────────

  void _onQueryChanged() {
    final q = _searchCtrl.text;
    if (q == _query) return;
    _query = q;
    if (q.trim().isEmpty) {
      setState(() { _results = []; _searching = false; });
      return;
    }
    setState(() => _searching = true);
    _db.search(q).then((results) {
      if (mounted && _searchCtrl.text == q) {
        setState(() { _results = results; _searching = false; });
      }
    });
  }

  void _clearSearch() {
    _searchCtrl.clear();
    _focusNode.requestFocus();
  }

  // ── Detail bottom sheet ───────────────────────────────────────────────────────

  void _showDetail(Word word) {
    showModalBottomSheet(
      context: context,
      backgroundColor: _surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _WordDetailSheet(word: word),
    );
  }

  // ── Build ─────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── Header ────────────────────────────────────────────────────────
            _Header(wordCount: _wordCount, loading: _loading),

            // ── Search bar ────────────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: _SearchBar(
                controller: _searchCtrl,
                focusNode: _focusNode,
                onClear: _clearSearch,
              ),
            ),

            // ── Body ──────────────────────────────────────────────────────────
            Expanded(child: _buildBody()),
          ],
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: _accent),
            SizedBox(height: 16),
            Text('Đang tải từ điển…',
                style: TextStyle(color: _textSub, fontSize: 14)),
          ],
        ),
      );
    }

    if (_query.trim().isEmpty) {
      return const _WelcomeState();
    }

    if (_searching) {
      return const Center(
          child: CircularProgressIndicator(color: _accent, strokeWidth: 2));
    }

    if (_results.isEmpty) {
      return _NoResultState(query: _query);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
          child: Text(
            '${_results.length} kết quả cho "$_query"',
            style: const TextStyle(color: _textSub, fontSize: 12),
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            itemCount: _results.length,
            itemBuilder: (_, i) => _WordCard(
              word: _results[i],
              query: _query,
              onTap: () => _showDetail(_results[i]),
            ),
          ),
        ),
      ],
    );
  }
}

// ── Sub-widgets ───────────────────────────────────────────────────────────────

class _Header extends StatelessWidget {
  const _Header({required this.wordCount, required this.loading});
  final int wordCount;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF0D1117), Color(0xFF161B27)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: _accent.withOpacity(0.15),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _accent.withOpacity(0.3)),
            ),
            child: const Icon(Icons.menu_book_rounded, color: _accent, size: 26),
          ),
          const SizedBox(width: 14),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Từ Điển Offline',
                style: TextStyle(
                    color: _textMain,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    letterSpacing: -0.4),
              ),
              Text(
                loading ? 'Đang tải…' : '$wordCount từ vựng Anh–Việt',
                style: const TextStyle(color: _textSub, fontSize: 12),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SearchBar extends StatelessWidget {
  const _SearchBar({
    required this.controller,
    required this.focusNode,
    required this.onClear,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: TextField(
        controller: controller,
        focusNode: focusNode,
        autofocus: false,
        style: const TextStyle(color: _textMain, fontSize: 16),
        cursorColor: _accent,
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          hintText: 'Tìm kiếm từ tiếng Anh hoặc nghĩa…',
          hintStyle: const TextStyle(color: _textSub, fontSize: 15),
          prefixIcon: const Icon(Icons.search_rounded, color: _accent, size: 22),
          suffixIcon: ValueListenableBuilder<TextEditingValue>(
            valueListenable: controller,
            builder: (_, value, __) => value.text.isEmpty
                ? const SizedBox.shrink()
                : IconButton(
                    icon: const Icon(Icons.close_rounded, color: _textSub, size: 20),
                    onPressed: onClear,
                  ),
          ),
          border: InputBorder.none,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        ),
      ),
    );
  }
}

class _WordCard extends StatelessWidget {
  const _WordCard({
    required this.word,
    required this.query,
    required this.onTap,
  });

  final Word word;
  final String query;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      color: _card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: _border),
      ),
      elevation: 0,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        splashColor: _accent.withOpacity(0.08),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              // Word icon
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: _accent.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Center(
                  child: Icon(Icons.translate_rounded, color: _accent, size: 18),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _HighlightedText(
                      text: word.word,
                      query: query,
                      baseStyle: const TextStyle(
                          color: _textMain,
                          fontWeight: FontWeight.w700,
                          fontSize: 16),
                      highlightStyle: const TextStyle(
                          color: _accent,
                          fontWeight: FontWeight.w700,
                          fontSize: 16),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      word.meaning,
                      style: const TextStyle(color: _textSub, fontSize: 13),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: _border, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}

/// Highlights [query] occurrences inside [text] using RichText.
class _HighlightedText extends StatelessWidget {
  const _HighlightedText({
    required this.text,
    required this.query,
    required this.baseStyle,
    required this.highlightStyle,
  });

  final String text;
  final String query;
  final TextStyle baseStyle;
  final TextStyle highlightStyle;

  @override
  Widget build(BuildContext context) {
    if (query.isEmpty) return Text(text, style: baseStyle);
    final lower = text.toLowerCase();
    final q = query.toLowerCase();
    final idx = lower.indexOf(q);
    if (idx < 0) return Text(text, style: baseStyle);

    return RichText(
      text: TextSpan(children: [
        if (idx > 0) TextSpan(text: text.substring(0, idx), style: baseStyle),
        TextSpan(
            text: text.substring(idx, idx + q.length), style: highlightStyle),
        if (idx + q.length < text.length)
          TextSpan(text: text.substring(idx + q.length), style: baseStyle),
      ]),
    );
  }
}

class _WordDetailSheet extends StatelessWidget {
  const _WordDetailSheet({required this.word});
  final Word word;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 40),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: _border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 24),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _accent.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Icons.menu_book_rounded, color: _accent, size: 28),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(word.word,
                        style: const TextStyle(
                            color: _textMain,
                            fontSize: 28,
                            fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    const Text('English',
                        style: TextStyle(color: _accent, fontSize: 12)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          const Divider(color: _border),
          const SizedBox(height: 16),
          const Row(
            children: [
              Icon(Icons.lightbulb_outline_rounded, color: _accent2, size: 18),
              SizedBox(width: 8),
              Text('Nghĩa tiếng Việt',
                  style: TextStyle(
                      color: _accent2, fontSize: 13, fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: _card,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _border),
            ),
            child: Text(
              word.meaning,
              style: const TextStyle(
                  color: _textMain, fontSize: 17, height: 1.5),
            ),
          ),
        ],
      ),
    );
  }
}

class _WelcomeState extends StatelessWidget {
  const _WelcomeState();

  @override
  Widget build(BuildContext context) {
    final suggestions = ['learn', 'success', 'dream', 'technology', 'passion'];
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: _card,
              shape: BoxShape.circle,
              border: Border.all(color: _border, width: 2),
            ),
            child: const Icon(Icons.search_rounded, size: 48, color: _accent),
          ),
          const SizedBox(height: 20),
          const Text('Tra cứu từ vựng',
              style: TextStyle(
                  color: _textMain, fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          const Text('Nhập từ tiếng Anh hoặc nghĩa để tìm kiếm',
              style: TextStyle(color: _textSub, fontSize: 13)),
          const SizedBox(height: 24),
          Wrap(
            spacing: 8,
            children: suggestions
                .map((s) => ActionChip(
                      label: Text(s),
                      labelStyle: const TextStyle(color: _accent, fontSize: 13),
                      backgroundColor: _accent.withOpacity(0.1),
                      side: BorderSide(color: _accent.withOpacity(0.3)),
                      onPressed: () {
                        // Chips just visually suggest – user must type
                      },
                    ))
                .toList(),
          ),
        ],
      ),
    );
  }
}

class _NoResultState extends StatelessWidget {
  const _NoResultState({required this.query});
  final String query;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.search_off_rounded, size: 56, color: _textSub),
          const SizedBox(height: 16),
          Text('Không tìm thấy "$query"',
              style: const TextStyle(
                  color: _textMain, fontSize: 16, fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          const Text('Thử từ khóa khác hoặc kiểm tra chính tả',
              style: TextStyle(color: _textSub, fontSize: 13)),
        ],
      ),
    );
  }
}
