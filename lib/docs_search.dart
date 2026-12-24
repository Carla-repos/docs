import 'docs_content.dart';
import 'docs_model.dart';

class SearchHit {
  final DocBook book;
  final DocEntry entry;
  final double score;
  final String snippet;
  const SearchHit(this.book, this.entry, this.score, this.snippet);
}

const _from = 'àáâãäåçèéêëìíîïñòóôõöùúûüý';
const _to = 'aaaaaaceeeeiiiinooooouuuuy';

final _accents = RegExp('[$_from]');

String fold(String s) {
  s = s.toLowerCase();
  if (!s.contains(_accents)) return s;
  final b = StringBuffer();
  for (final r in s.runes) {
    final c = String.fromCharCode(r);
    final i = _from.indexOf(c);
    b.write(i >= 0 ? _to[i] : c);
  }
  return b.toString();
}

final _word = RegExp(r'[a-z0-9_]+');

class _Doc {
  final DocBook book;
  final DocEntry entry;
  _Doc(this.book, this.entry);
}

class DocsIndex {
  DocsIndex._() {
    _build();
  }
  static DocsIndex? _inst;
  static DocsIndex get instance => _inst ??= DocsIndex._();

  /// Drops the index so it is rebuilt from the current entries.
  static void reset() => _inst = null;

  final _docs = <_Doc>[];
  final _post = <String, Map<int, double>>{};
  late final List<String> _vocab;

  void _add(int id, String text, double w) {
    for (final m in _word.allMatches(fold(text))) {
      final map = _post.putIfAbsent(m.group(0)!, () => <int, double>{});
      map[id] = (map[id] ?? 0) + w;
    }
  }

  void _build() {
    for (final b in allBooks) {
      for (final e in b.entries) {
        final id = _docs.length;
        _docs.add(_Doc(b, e));
        _add(id, e.title, 8);
        _add(id, e.why, 3);
        _add(id, e.explanation1, 1.5);
        _add(id, e.explanation2, 1.5);
        _add(id, e.footer, .5);
        _add(id, b.name, .2);
      }
    }
    _vocab = _post.keys.toList()..sort();
  }

  int _lowerBound(String p) {
    var lo = 0, hi = _vocab.length;
    while (lo < hi) {
      final mid = (lo + hi) >> 1;
      if (_vocab[mid].compareTo(p) < 0) {
        lo = mid + 1;
      } else {
        hi = mid;
      }
    }
    return lo;
  }

  String _clean(String s) =>
      dedent(s).replaceAll('`', '').replaceAll(RegExp(r'\s+'), ' ').trim();

  String _snippet(_Doc d, String first) {
    for (final src in [
      d.entry.why,
      d.entry.explanation1,
      d.entry.explanation2,
    ]) {
      final clean = _clean(src);
      final i = fold(clean).indexOf(first);
      if (i >= 0) {
        final a = (i - 50).clamp(0, clean.length).toInt();
        final b = (i + 110).clamp(0, clean.length).toInt();
        return '${a > 0 ? '…' : ''}${clean.substring(a, b)}${b < clean.length ? '…' : ''}';
      }
    }
    final w = _clean(d.entry.why);
    return w.length > 120 ? '${w.substring(0, 120)}…' : w;
  }

  List<SearchHit> search(String query, {int limit = 40}) {
    final fq = fold(query.trim());
    final toks = _word.allMatches(fq).map((m) => m.group(0)!).toList();
    if (toks.isEmpty) return const [];

    var acc = <int, double>{};
    var first = true;
    for (final t in toks) {
      final hits = <int, double>{};
      for (
        var i = _lowerBound(t);
        i < _vocab.length && _vocab[i].startsWith(t);
        i++
      ) {
        final w = _vocab[i];
        final boost = (w == t ? 2.0 : 1.0) / (1 + (w.length - t.length) * .08);
        _post[w]!.forEach((d, s) => hits[d] = (hits[d] ?? 0) + s * boost);
      }
      if (first) {
        acc = hits;
        first = false;
      } else {
        acc = {
          for (final e in acc.entries)
            if (hits.containsKey(e.key)) e.key: e.value + hits[e.key]!,
        };
      }
      if (acc.isEmpty) return const [];
    }

    final out = <(_Doc, double)>[];
    acc.forEach((id, score) {
      final d = _docs[id];
      final title = fold(d.entry.title);
      var s = score;
      if (title.startsWith(fq)) {
        s += 20;
      } else if (title.contains(fq)) {
        s += 8;
      }
      out.add((d, s));
    });
    out.sort((a, b) => b.$2.compareTo(a.$2));
    return [
      for (final (d, s) in out.take(limit))
        SearchHit(d.book, d.entry, s, _snippet(d, toks.first)),
    ];
  }
}
