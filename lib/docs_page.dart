import 'dart:async';

import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, TargetPlatform;
import 'package:flutter/material.dart';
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
  late String _active =
      (widget.entryId != null && findEntry(_book, widget.entryId!) != null)
      ? widget.entryId!
      : _book.entries.first.id;
  final _scroll = ScrollController();
  final _scaffold = GlobalKey<ScaffoldState>();
  final _search = TextEditingController();
  final _focus = FocusNode();
  final _keys = <String, GlobalKey>{};
  Timer? _urlTimer;
  List<SearchHit> _hits = const [];

  bool get _isApple =>
      defaultTargetPlatform == TargetPlatform.macOS ||
      defaultTargetPlatform == TargetPlatform.iOS;

  GlobalKey _key(DocBook b, DocEntry e) =>
      _keys.putIfAbsent('${b.id}/${e.id}', () => GlobalKey());

  @override
  void initState() {
    super.initState();
    DocsRepository.revision.addListener(_onNewDocs);
    // Deep link: /docs/<book>/<entry> scrolls straight to that entry.
    final id = widget.entryId;
    final e = id == null ? null : findEntry(_book, id);
    if (e != null) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _scrollTo(_book, e, animate: false),
      );
    }
  }

  @override
  void dispose() {
    DocsRepository.revision.removeListener(_onNewDocs);
    _urlTimer?.cancel();
    _scroll.dispose();
    _search.dispose();
    _focus.dispose();
    super.dispose();
  }

  /// Where the entry being read is on the screen.
  double? _activeTop() {
    final e = findEntry(_book, _active);
    final box = e == null
        ? null
        : _key(_book, e).currentContext?.findRenderObject();
    return box is RenderBox && box.attached
        ? box.localToGlobal(Offset.zero).dy
        : null;
  }

  /// Newer docs arrived: shows them without moving the entry being read.
  void _onNewDocs() {
    final before = _scroll.hasClients && _scroll.offset > 0
        ? _activeTop()
        : null;
    setState(() {
      if (findEntry(_book, _active) == null) _active = _book.entries.first.id;
      if (_search.text.isNotEmpty) {
        _hits = DocsIndex.instance.search(_search.text);
      }
    });
    if (before == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final after = mounted ? _activeTop() : null;
      if (after == null || after == before || !_scroll.hasClients) return;
      final p = _scroll.position;
      p.jumpTo(
        (p.pixels + after - before).clamp(p.minScrollExtent, p.maxScrollExtent),
      );
    });
  }

  // ── actions ────────────────────────────────────────────────
  /// Rewrites the address bar (no new history entry, no rebuild), so the URL
  /// always points at the entry being read.
  void _syncUrl() {
    _urlTimer?.cancel();
    _urlTimer = Timer(const Duration(milliseconds: 250), () {
      if (!mounted) return;
      final atTop = _scroll.hasClients && _scroll.offset < 40;
      final entry = (atTop && _active == _book.entries.first.id)
          ? null
          : _active;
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
      _active = b.entries.first.id;
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
    _syncUrl();
  }

  void _scrollTo(DocBook b, DocEntry e, {bool animate = true}) {
    final ctx = _key(b, e).currentContext;
    if (ctx == null) return;
    Scrollable.ensureVisible(
      ctx,
      duration: animate ? const Duration(milliseconds: 450) : Duration.zero,
      curve: Curves.easeOutCubic,
      alignment: 0,
    );
  }

  void _jump(DocBook b, DocEntry e) {
    final other = b.id != _book.id;
    setState(() {
      _book = b;
      _active = e.id;
    });
    if (_scaffold.currentState?.isDrawerOpen ?? false) {
      _scaffold.currentState!.closeDrawer();
    }
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _scrollTo(b, e, animate: !other),
    );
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

  void _updateActive() {
    String? cur;
    for (final e in _book.entries) {
      final ctx = _key(_book, e).currentContext;
      final box = ctx?.findRenderObject();
      if (box is! RenderBox || !box.attached) continue;
      if (box.localToGlobal(Offset.zero).dy <= 150) {
        cur = e.id;
      } else {
        break;
      }
    }
    cur ??= _book.entries.first.id;
    if (cur != _active) {
      setState(() => _active = cur!);
      _syncUrl();
    }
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
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 8),
      children: [
        for (var i = 0; i < _book.entries.length; i++)
          _SideItem(
            leading: (i + 1).toString().padLeft(2, '0'),
            title: _book.entries[i].title,
            active: _book.entries[i].id == _active,
            color: _book.color,
            onTap: () => _jump(_book, _book.entries[i]),
          ),
      ],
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
    final b = _book;
    return NotificationListener<ScrollNotification>(
      onNotification: (_) {
        _updateActive();
        return false;
      },
      child: SingleChildScrollView(
        controller: _scroll,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: wide ? 56 : 20,
                vertical: 48,
              ),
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
                  const SizedBox(height: 56),
                  for (var i = 0; i < b.entries.length; i++)
                    _EntryView(
                      key: _key(b, b.entries[i]),
                      number: i + 1,
                      entry: b.entries[i],
                      book: b,
                      onRef: _openRef,
                      onCopyLink: () => _copyLink(b, b.entries[i]),
                    ),
                  VersionText(text: (v) => 'Carla ecosystem, $v', size: 14),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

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
                      Container(
                        width: 320,
                        decoration: BoxDecoration(
                          color: panelColor,
                          border: Border(
                            right: BorderSide(
                              color: Colors.white.withValues(alpha: .08),
                            ),
                          ),
                        ),
                        child: _sidebar(),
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
class _EntryView extends StatelessWidget {
  final int number;
  final DocEntry entry;
  final DocBook book;
  final void Function(String target) onRef;
  final VoidCallback onCopyLink;

  const _EntryView({
    super.key,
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

  @override
  Widget build(BuildContext context) {
    final accent = book.color2 ?? book.color;
    return Padding(
      padding: const EdgeInsets.only(bottom: 72),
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
          const SizedBox(height: 18),
          if (entry.why.isNotEmpty)
            Container(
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
                  DocText(
                    text: entry.why,
                    accent: accent,
                    onLink: onRef,
                    size: 15,
                  ),
                ],
              ),
            ),
          if (entry.explanation1.isNotEmpty)
            DocText(text: entry.explanation1, accent: accent, onLink: onRef),
          if (entry.example != null) ...[
            const SizedBox(height: 6),
            _code(entry.example!),
          ],
          if (entry.explanation2.isNotEmpty)
            DocText(text: entry.explanation2, accent: accent, onLink: onRef),
          if (entry.examples.isNotEmpty) ...[
            _label('More examples', accent),
            for (final e in entry.examples) ...[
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
          ],
          if (entry.footer.isNotEmpty)
            Container(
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
            ),
          if (entry.references.isNotEmpty) ...[
            _label('References', accent),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final r in entry.references)
                  _RefChip(raw: r, color: accent, onRef: onRef),
              ],
            ),
          ],
          const SizedBox(height: 40),
          Divider(height: 1, color: Colors.white.withValues(alpha: .08)),
        ],
      ),
    );
  }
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
    return InkWell(
      borderRadius: BorderRadius.circular(8),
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
  Widget build(BuildContext context) => InkWell(
    borderRadius: BorderRadius.circular(8),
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
    return InkWell(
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
