import 'dart:async';

import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, TargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import 'base_widgets.dart';
import 'code_view.dart';
import 'docs_content.dart';
import 'docs_model.dart';
import 'docs_repository.dart';
import 'docs_search.dart';
import 'docs_text.dart';
import 'links.dart';
import 'pressable.dart';
import 'theme.dart';

/// Opens a docs book: fade out, loading bar, then the docs page.
void openDocs(BuildContext context, String bookId, {String? entryId}) {
  context.push(docsPath(bookId, entryId));
}

// ─────────────────────────────────────────────────────────────
// Loading screen
// ─────────────────────────────────────────────────────────────
class DocsGate extends StatefulWidget {
  final String bookId;
  final String? entryId;
  const DocsGate({super.key, required this.bookId, this.entryId});

  @override
  State<DocsGate> createState() => _DocsGateState();
}

class _DocsGateState extends State<DocsGate>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );
  late final Animation<double> _progress = CurvedAnimation(
    parent: _c,
    curve: Curves.easeInOutCubic,
  );
  bool _ready = DocsRepository.ready;

  @override
  void initState() {
    super.initState();
    if (!_ready) _run();
  }

  /// The bar eases to 85% while the docs load; the page shows as soon as they
  /// are there.
  Future<void> _run() async {
    _c.animateTo(
      .85,
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeOut,
    );
    await DocsRepository.ensureLoaded();
    if (mounted) setState(() => _ready = true);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final book = bookById(widget.bookId);
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 200),
      child: _ready
          ? DocsPage(
              key: const ValueKey('docs'),
              bookId: widget.bookId,
              entryId: widget.entryId,
            )
          : _DocsLoader(
              key: const ValueKey('loader'),
              book: book,
              progress: _progress,
            ),
    );
  }
}

class _DocsLoader extends StatelessWidget {
  final DocBook book;
  final Animation<double> progress;
  const _DocsLoader({super.key, required this.book, required this.progress});

  String _status(double v) {
    if (v < .35) return 'Fetching docs…';
    if (v < .75) return 'Building search index…';
    return 'Almost there…';
  }

  @override
  Widget build(BuildContext context) {
    final c1 = book.color;
    final c2 = book.color2 ?? book.color;
    return Scaffold(
      backgroundColor: Colors.black,
      body: Container(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: Alignment.center,
            radius: .9,
            colors: [c1.withValues(alpha: .16), Colors.transparent],
          ),
        ),
        child: Center(
          child: SizedBox(
            width: 360,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CTitle(
                  text: book.name,
                  color: book.color,
                  color2: book.color2,
                  fontSize: 44,
                  fontWeight: FontWeight.bold,
                ),
                const SizedBox(height: 28),
                AnimatedBuilder(
                  animation: progress,
                  builder: (_, __) {
                    final v = progress.value;
                    return Column(
                      children: [
                        Container(
                          height: 6,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: .08),
                            borderRadius: BorderRadius.circular(3),
                          ),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: FractionallySizedBox(
                              widthFactor: v.clamp(0.001, 1.0),
                              child: Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(3),
                                  gradient: LinearGradient(colors: [c1, c2]),
                                  boxShadow: [
                                    BoxShadow(
                                      color: c1.withValues(alpha: .6),
                                      blurRadius: 14,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              _status(v),
                              style: GoogleFonts.poppins(
                                color: mutedColor,
                                fontSize: 13,
                              ),
                            ),
                            Text(
                              '${(v * 100).round()}%',
                              style: GoogleFonts.jetBrainsMono(
                                color: mutedColor,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Docs page
// ─────────────────────────────────────────────────────────────
class DocsPage extends StatefulWidget {
  final String bookId;
  final String? entryId;
  const DocsPage({super.key, required this.bookId, this.entryId});

  @override
  State<DocsPage> createState() => _DocsPageState();
}

class _DocsPageState extends State<DocsPage> {
  late DocBook _book = bookById(widget.bookId);

  /// The entry being read. Only the menu listens, so a scroll rebuilds nothing
  /// else.
  late final _active = ValueNotifier(
    (widget.entryId != null && findEntry(_book, widget.entryId!) != null)
        ? widget.entryId!
        : _book.entries.first.id,
  );

  /// The page as a list of blocks, of which only the visible ones exist.
  late List<_Block> _blocks = _blocksOf(_book);

  /// The block at offset 0. The ones before it grow upwards, so a jump to any
  /// entry is exact without the height of what is in between.
  late int _anchor = _startOf(_active.value);
  final _above = GlobalKey();
  final _below = GlobalKey();
  final _view = GlobalKey();
  bool _updating = false;
  final _scroll = ScrollController();
  final _scaffold = GlobalKey<ScaffoldState>();
  final _search = TextEditingController();
  final _focus = FocusNode();
  Timer? _urlTimer;
  List<SearchHit> _hits = const [];

  bool get _isApple =>
      defaultTargetPlatform == TargetPlatform.macOS ||
      defaultTargetPlatform == TargetPlatform.iOS;

  @override
  void initState() {
    super.initState();
    DocsRepository.revision.addListener(_onNewDocs);
  }

  @override
  void dispose() {
    DocsRepository.revision.removeListener(_onNewDocs);
    _urlTimer?.cancel();
    _active.dispose();
    _scroll.dispose();
    _search.dispose();
    _focus.dispose();
    super.dispose();
  }

  /// The first block of an entry.
  int _startOf(String id) {
    final i = _blocks.indexWhere((b) => b.entry.id == id);
    // the first entry starts with the title of the book
    return i < 0 ? 0 : i;
  }

  /// The last block that starts above [line], and where, in the page.
  (int, double)? _blockAt(double line) {
    final view = _view.currentContext?.findRenderObject();
    if (view is! RenderBox || !view.attached) return null;
    (int, double)? found;
    for (final (key, below) in [(_above, false), (_below, true)]) {
      final list = key.currentContext?.findRenderObject();
      if (list is! RenderSliverMultiBoxAdaptor) continue;
      for (var c = list.firstChild; c != null; c = list.childAfter(c)) {
        final i = list.indexOf(c);
        final y = c.localToGlobal(Offset.zero, ancestor: view).dy;
        if (y <= line && (found == null || y > found.$2)) {
          found = (below ? _anchor + i : _anchor - 1 - i, y);
        }
      }
    }
    return found;
  }

  /// Puts a block at [y] of the page.
  void _place(int block, [double y = 0]) {
    _anchor = block;
    if (_scroll.hasClients) _scroll.jumpTo(-y);
  }

  /// Newer docs arrived: shows them without moving the entry being read.
  void _onNewDocs() {
    final at = _scroll.hasClients ? _blockAt(_readingLine) : null;
    final old = at == null ? null : _blocks[at.$1].entry.id;
    final inside = old == null ? 0 : at!.$1 - _startOf(old);
    setState(() {
      _blocks = _blocksOf(_book);
      if (findEntry(_book, _active.value) == null) {
        _active.value = _book.entries.first.id;
      }
      if (_search.text.isNotEmpty) {
        _hits = DocsIndex.instance.search(_search.text);
      }
      if (old == null || findEntry(_book, old) == null) {
        _place(0);
      } else {
        final start = _startOf(old);
        final size = _blocks.where((b) => b.entry.id == old).length;
        _place(start + inside.clamp(0, size - 1), at!.$2);
      }
    });
  }

  // ── actions ────────────────────────────────────────────────
  /// Rewrites the address bar (no new history entry, no rebuild), so the URL
  /// always points at the entry being read.
  void _syncUrl() {
    _urlTimer?.cancel();
    _urlTimer = Timer(const Duration(milliseconds: 250), () {
      if (!mounted) return;
      final atTop = _scroll.hasClients && _scroll.position.extentBefore < 40;
      final entry = (atTop && _active.value == _book.entries.first.id)
          ? null
          : _active.value;
      SystemNavigator.routeInformationUpdated(
        uri: Uri.parse(docsPath(_book.id, entry)),
        replace: true,
      );
    });
  }

  Future<void> _copyLink(DocBook b, DocEntry e) async {
    final origin = Uri.base.scheme.startsWith('http') ? Uri.base.origin : '';
    await Clipboard.setData(
      ClipboardData(text: '$origin${docsPath(b.id, e.id)}'),
    );
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Link copied')));
  }

  void _focusSearch() {
    if (!isWide(context) && !(_scaffold.currentState?.isDrawerOpen ?? false)) {
      _scaffold.currentState?.openDrawer();
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _focus.requestFocus();
      _search.selection = TextSelection(
        baseOffset: 0,
        extentOffset: _search.text.length,
      );
    });
  }

  void _escape() {
    if (_search.text.isNotEmpty) {
      _search.clear();
      setState(() => _hits = const []);
    }
    _focus.unfocus();
  }

  void _onQuery(String v) =>
      setState(() => _hits = DocsIndex.instance.search(v));

  void _switchBook(DocBook b) {
    if (b.id == _book.id) return;
    setState(() {
      _book = b;
      _blocks = _blocksOf(b);
      _active.value = b.entries.first.id;
      _place(0);
    });
    _syncUrl();
  }

  void _jump(DocBook b, DocEntry e) {
    setState(() {
      if (b.id != _book.id) {
        _book = b;
        _blocks = _blocksOf(b);
      }
      _active.value = e.id;
      _place(_startOf(e.id));
    });
    if (_scaffold.currentState?.isDrawerOpen ?? false) {
      _scaffold.currentState!.closeDrawer();
    }
    _syncUrl();
  }

  void _openRef(String target) {
    if (target.startsWith('http')) {
      openUrl(target);
      return;
    }
    final parts = target.split('/');
    if (parts.length != 2) return;
    final b = bookById(parts[0]);
    final e = findEntry(b, parts[1]);
    if (e != null) _jump(b, e);
  }

  /// An entry is the one being read when its title is above this.
  static const _readingLine = 86.0;

  /// Once for each frame, after its layout.
  void _updateActive() {
    if (_updating) return;
    _updating = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _updating = false;
      if (!mounted) return;
      final at = _blockAt(_readingLine);
      final id = at == null ? null : _blocks[at.$1].entry.id;
      if (id == null || id == _active.value) return;
      _active.value = id;
      _syncUrl();
    });
  }

  // ── pieces ─────────────────────────────────────────────────
  Widget _topBar(bool wide) {
    return Container(
      height: 64,
      padding: EdgeInsets.symmetric(horizontal: wide ? 20 : 8),
      decoration: BoxDecoration(
        color: Colors.black,
        border: Border(
          bottom: BorderSide(color: Colors.white.withValues(alpha: .08)),
        ),
      ),
      child: Row(
        children: [
          if (!wide)
            IconButton(
              onPressed: () => _scaffold.currentState?.openDrawer(),
              icon: const Icon(Icons.menu, color: softWhite),
            ),
          TextButton.icon(
            onPressed: () => context.go('/'),
            icon: const Icon(Icons.arrow_back, size: 18),
            label: Text('Home', style: GoogleFonts.poppins(fontSize: 14)),
            style: TextButton.styleFrom(foregroundColor: mutedColor),
          ),
          const SizedBox(width: 8),
          Container(
            width: 1,
            height: 22,
            color: Colors.white.withValues(alpha: .12),
          ),
          const SizedBox(width: 16),
          Flexible(
            child: CTitle(
              text: _book.name,
              color: _book.color,
              color2: _book.color2,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          const Spacer(),
          if (!wide)
            IconButton(
              onPressed: _focusSearch,
              icon: const Icon(Icons.search, color: softWhite),
            ),
        ],
      ),
    );
  }

  Widget _sidebar() {
    final searching = _search.text.trim().isNotEmpty;
    final accent = _book.color;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final b in allBooks)
                    _MiniChip(
                      label: b.name,
                      color: b.color2 ?? b.color,
                      selected: b.id == _book.id,
                      onTap: () => _switchBook(b),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _search,
                focusNode: _focus,
                onChanged: _onQuery,
                onSubmitted: (_) {
                  if (_hits.isNotEmpty)
                    _jump(_hits.first.book, _hits.first.entry);
                },
                style: GoogleFonts.poppins(color: Colors.white, fontSize: 14),
                cursorColor: accent,
                decoration: InputDecoration(
                  isDense: true,
                  hintText: 'Search docs…',
                  hintStyle: GoogleFonts.poppins(
                    color: mutedColor,
                    fontSize: 14,
                  ),
                  prefixIcon: const Icon(
                    Icons.search,
                    size: 20,
                    color: mutedColor,
                  ),
                  suffixIcon: _search.text.isEmpty
                      ? Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: _KeyHint(label: _isApple ? '⌘ K' : 'Ctrl K'),
                        )
                      : IconButton(
                          onPressed: _escape,
                          icon: const Icon(
                            Icons.close,
                            size: 18,
                            color: mutedColor,
                          ),
                        ),
                  suffixIconConstraints: const BoxConstraints(
                    minWidth: 0,
                    minHeight: 0,
                  ),
                  filled: true,
                  fillColor: Colors.white.withValues(alpha: .05),
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide.none,
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(color: accent),
                  ),
                ),
              ),
            ],
          ),
        ),
        Divider(height: 1, color: Colors.white.withValues(alpha: .08)),
        Expanded(child: searching ? _results() : _toc()),
      ],
    );
  }

  Widget _toc() {
    final book = _book;
    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: book.entries.length,
      itemBuilder: (_, i) {
        final e = book.entries[i];
        return ValueListenableBuilder(
          valueListenable: _active,
          builder: (_, active, _) => _SideItem(
            leading: (i + 1).toString().padLeft(2, '0'),
            title: e.title,
            active: e.id == active,
            color: book.color,
            onTap: () => _jump(book, e),
          ),
        );
      },
    );
  }

  Widget _results() {
    if (_hits.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(20),
        child: Text(
          'No results for "${_search.text.trim()}".',
          style: GoogleFonts.poppins(color: mutedColor, fontSize: 13),
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 8),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: Text(
            '${_hits.length} result${_hits.length == 1 ? '' : 's'}',
            style: GoogleFonts.poppins(color: mutedColor, fontSize: 12),
          ),
        ),
        for (final h in _hits)
          _SideItem(
            leading: '',
            tag: h.book.name,
            title: h.entry.title,
            subtitle: h.snippet,
            active: false,
            color: h.book.color2 ?? h.book.color,
            onTap: () => _jump(h.book, h.entry),
          ),
      ],
    );
  }

  Widget _content(bool wide) {
    final padding = EdgeInsets.symmetric(horizontal: wide ? 56 : 20);
    Widget block(int i) => Center(
      key: ValueKey((_book.id, i)),
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 900),
        child: Padding(
          padding: padding,
          child: SizedBox(width: double.infinity, child: _blocks[i].build()),
        ),
      ),
    );
    return NotificationListener<ScrollNotification>(
      onNotification: (n) {
        if (n.depth == 0) _updateActive(); // not the ones of the code
        return false;
      },
      child: SelectionArea(
        child: CustomScrollView(
          key: _view,
          controller: _scroll,
          center: _below,
          slivers: [
            SliverList.builder(
              key: _above,
              itemCount: _anchor,
              itemBuilder: (_, i) => block(_anchor - 1 - i),
            ),
            SliverList.builder(
              key: _below,
              itemCount: _blocks.length - _anchor,
              itemBuilder: (_, i) => block(_anchor + i),
            ),
          ],
        ),
      ),
    );
  }

  List<_Block> _blocksOf(DocBook b) => [
    _Block(
      b.entries.first,
      () => Padding(
        padding: const EdgeInsets.only(top: 48, bottom: 56),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CTitle(
              text: b.name,
              color: b.color,
              color2: b.color2,
              fontSize: 48,
              fontWeight: FontWeight.bold,
            ),
            const SizedBox(height: 8),
            CDescription(text: b.subtitle),
          ],
        ),
      ),
    ),
    for (final (i, e) in b.entries.indexed)
      for (final build in _EntryBlocks(
        number: i + 1,
        entry: e,
        book: b,
        onRef: _openRef,
        onCopyLink: () => _copyLink(b, e),
      ).all())
        _Block(e, build),
    _Block(
      b.entries.last,
      () => Padding(
        padding: const EdgeInsets.only(bottom: 48),
        child: VersionText(text: (v) => 'Carla ecosystem, $v', size: 14),
      ),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyK, control: true):
            _focusSearch,
        const SingleActivator(LogicalKeyboardKey.keyK, meta: true):
            _focusSearch,
        const SingleActivator(LogicalKeyboardKey.escape): _escape,
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          key: _scaffold,
          backgroundColor: Colors.black,
          drawer: wide
              ? null
              : Drawer(
                  backgroundColor: panelColor,
                  child: SafeArea(child: _sidebar()),
                ),
          body: Column(
            children: [
              _topBar(wide),
              Expanded(
                child: Row(
                  children: [
                    if (wide)
                      SizedBox(
                        width: 320,
                        child: Material(
                          color: panelColor,
                          shape: Border(
                            right: BorderSide(
                              color: Colors.white.withValues(alpha: .08),
                            ),
                          ),
                          child: _sidebar(),
                        ),
                      ),
                    Expanded(child: _content(wide)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Entry rendering
// ─────────────────────────────────────────────────────────────
/// A piece of the page: a title, a paragraph, a code...
class _Block {
  final DocEntry entry;
  final Widget Function() build;
  const _Block(this.entry, this.build);
}

class _EntryBlocks {
  final int number;
  final DocEntry entry;
  final DocBook book;
  final void Function(String target) onRef;
  final VoidCallback onCopyLink;

  const _EntryBlocks({
    required this.number,
    required this.entry,
    required this.book,
    required this.onRef,
    required this.onCopyLink,
  });

  Widget _label(String t, Color c) => Padding(
    padding: const EdgeInsets.only(top: 8, bottom: 10),
    child: Text(
      t.toUpperCase(),
      style: GoogleFonts.poppins(
        color: c,
        fontSize: 12,
        fontWeight: FontWeight.w600,
        letterSpacing: 1.6,
      ),
    ),
  );

  Widget _code(CodeExample e) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (e.note != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: CDescription(text: e.note!, size: 14),
          ),
        CodeView.of(e),
      ],
    ),
  );

  List<Widget Function()> all() {
    final accent = book.color2 ?? book.color;
    List<Widget Function()> prose(String text) => [
      if (text.isNotEmpty)
        for (final w in DocText(
          text: text,
          accent: accent,
          onLink: onRef,
        ).blocks())
          () => w,
    ];
    return [
      () => _title(accent),
      if (entry.why.isNotEmpty) () => _why(accent),
      ...prose(entry.explanation1),
      if (entry.example != null)
        () => Padding(
          padding: const EdgeInsets.only(top: 6),
          child: _code(entry.example!),
        ),
      ...prose(entry.explanation2),
      if (entry.examples.isNotEmpty) () => _label('More examples', accent),
      for (final e in entry.examples)
        () => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(
                e.title,
                style: GoogleFonts.poppins(
                  color: softWhite,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            _code(e),
          ],
        ),
      if (entry.footer.isNotEmpty) () => _footer(accent),
      if (entry.references.isNotEmpty) () => _references(accent),
      () => Padding(
        padding: const EdgeInsets.only(top: 40, bottom: 72),
        child: Divider(height: 1, color: Colors.white.withValues(alpha: .08)),
      ),
    ];
  }

  Widget _title(Color accent) => Padding(
    padding: const EdgeInsets.only(bottom: 18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          number.toString().padLeft(2, '0'),
          style: GoogleFonts.jetBrainsMono(color: accent, fontSize: 13),
        ),
        Row(
          children: [
            Flexible(
              child: CTitle(
                text: entry.title,
                color: softWhite,
                fontSize: 34,
                fontWeight: FontWeight.bold,
              ),
            ),
            IconButton(
              tooltip: 'Copy link',
              onPressed: onCopyLink,
              icon: Icon(Icons.link, size: 20, color: accent),
            ),
          ],
        ),
      ],
    ),
  );

  Widget _why(Color accent) => Container(
    margin: const EdgeInsets.only(bottom: 18),
    padding: const EdgeInsets.fromLTRB(18, 4, 18, 8),
    decoration: BoxDecoration(
      color: accent.withValues(alpha: .08),
      border: Border(left: BorderSide(color: accent, width: 3)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _label('Why', accent),
        DocText(text: entry.why, accent: accent, onLink: onRef, size: 15),
      ],
    ),
  );

  Widget _footer(Color accent) => Container(
    margin: const EdgeInsets.only(top: 6),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: Colors.white.withValues(alpha: .1)),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 3),
          child: Icon(Icons.info_outline, size: 16, color: accent),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: DocText(
            text: entry.footer,
            accent: accent,
            onLink: onRef,
            size: 13,
            italic: true,
          ),
        ),
      ],
    ),
  );

  Widget _references(Color accent) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _label('References', accent),
      SelectionContainer.disabled(
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final r in entry.references)
              _RefChip(raw: r, color: accent, onRef: onRef),
          ],
        ),
      ),
    ],
  );
}

class _RefChip extends StatelessWidget {
  final String raw;
  final Color color;
  final void Function(String) onRef;
  const _RefChip({required this.raw, required this.color, required this.onRef});

  @override
  Widget build(BuildContext context) {
    final i = raw.indexOf('|');
    final label = i < 0 ? raw : raw.substring(0, i);
    final target = i < 0 ? null : raw.substring(i + 1);
    final link = target != null;
    return Pressable(
      radius: 8,
      onTap: link ? () => onRef(target) : null,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: link
                ? color.withValues(alpha: .6)
                : Colors.white.withValues(alpha: .14),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: GoogleFonts.poppins(
                color: link ? color : mutedColor,
                fontSize: 13,
              ),
            ),
            if (link) ...[
              const SizedBox(width: 6),
              Icon(
                target.startsWith('http')
                    ? Icons.open_in_new
                    : Icons.arrow_forward,
                size: 13,
                color: color,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Small widgets
// ─────────────────────────────────────────────────────────────
class _KeyHint extends StatelessWidget {
  final String label;
  const _KeyHint({required this.label});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(6),
      border: Border.all(color: Colors.white.withValues(alpha: .16)),
    ),
    child: Text(
      label,
      style: GoogleFonts.jetBrainsMono(color: mutedColor, fontSize: 11),
    ),
  );
}

class _MiniChip extends StatelessWidget {
  final String label;
  final Color color;
  final bool selected;
  final VoidCallback onTap;
  const _MiniChip({
    required this.label,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Pressable(
    radius: 8,
    onTap: onTap,
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: selected ? color.withValues(alpha: .18) : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: selected ? color : Colors.white.withValues(alpha: .14),
        ),
      ),
      child: Text(
        label,
        style: GoogleFonts.poppins(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: selected ? color : mutedColor,
        ),
      ),
    ),
  );
}

class _SideItem extends StatelessWidget {
  final String leading;
  final String title;
  final String? subtitle;
  final String? tag;
  final bool active;
  final Color color;
  final VoidCallback onTap;

  const _SideItem({
    required this.leading,
    required this.title,
    required this.active,
    required this.color,
    required this.onTap,
    this.subtitle,
    this.tag,
  });

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 10, 12, 10),
        decoration: BoxDecoration(
          color: active ? color.withValues(alpha: .1) : null,
          border: Border(
            left: BorderSide(
              color: active ? color : Colors.transparent,
              width: 3,
            ),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (leading.isNotEmpty)
              SizedBox(
                width: 30,
                child: Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    leading,
                    style: GoogleFonts.jetBrainsMono(
                      color: mutedColor,
                      fontSize: 11,
                    ),
                  ),
                ),
              ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (tag != null)
                    Text(
                      tag!,
                      style: GoogleFonts.poppins(
                        color: color,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  Text(
                    title,
                    style: GoogleFonts.poppins(
                      color: active ? Colors.white : softWhite,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  if (subtitle != null && subtitle!.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        subtitle!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(
                          color: mutedColor,
                          fontSize: 12,
                          height: 1.4,
                        ),
                      ),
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
