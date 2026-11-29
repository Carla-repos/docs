import 'docs_model.dart';
import 'docs_search.dart' show fold;
import 'docs_syntax.dart';
import 'home_page.dart' show CodeExample;

// ─────────────────────────────────────────────────────────────
// Markdown -> DocEntry
//
//   # Title                      starts a DocEntry (id = slug of the title,
//                                or "# Title {#custom-id}")
//   ## Why
//   why paragraph                first paragraph        -> why
//
//   more prose                   remaining prose        -> explanation1
//
//   ```carla title file:a.crl    first fenced block     -> example
//   code
//   ```
//
//   prose (fences allowed)       everything after it    -> explanation2
//
//   ## Examples                  each fenced block      -> examples
//   ### Optional title
//   ```lua
//   ```
//   ## Footer                    text                   -> footer
//   ## References                "- Label|target" or "- [Label](target)"
//
// Fence info string: `lang`, then an optional title and/or `file:name`.
// Unknown `## Heading` lines become `### Heading` subheadings in the prose.
// ─────────────────────────────────────────────────────────────

final _h1 = RegExp(r'^#\s+(.+?)\s*$');
final _h2 = RegExp(r'^##\s+(.+?)\s*$');
final _h3 = RegExp(r'^###\s+(.+?)\s*$');
final _idTag = RegExp(r'\s*\{#([A-Za-z0-9_-]+)\}\s*$');
final _mdLink = RegExp(r'^\[([^\]]+)\]\(([^)]+)\)$');
final _paraSplit = RegExp(r'\n[ \t]*\n');

class _Draft {
  final String title;
  final String? id;
  final body = <String>[];
  final examples = <String>[];
  final footer = <String>[];
  final refs = <String>[];
  _Draft(this.title, this.id);

  List<String> list(String section) {
    switch (section) {
      case 'examples':
        return examples;
      case 'footer':
        return footer;
      case 'references':
        return refs;
      default:
        return body;
    }
  }
}

class _Fence {
  final String info;
  final String code;
  final int end;
  _Fence(this.info, this.code, this.end);
}

_Fence _readFence(List<String> lines, int start) {
  final info = lines[start].trim().substring(3).trim();
  final buf = <String>[];
  var i = start + 1;
  for (; i < lines.length; i++) {
    if (lines[i].trimLeft().startsWith('```')) break;
    buf.add(lines[i]);
  }
  while (buf.isNotEmpty && buf.first.trim().isEmpty) {
    buf.removeAt(0);
  }
  while (buf.isNotEmpty && buf.last.trim().isEmpty) {
    buf.removeLast();
  }
  return _Fence(info, buf.join('\n'), i);
}

CodeExample _toExample(_Fence f, String fallbackTitle) {
  final tokens = f.info.split(RegExp(r'\s+')).where((t) => t.isNotEmpty);
  final lang = tokens.isEmpty ? '' : tokens.first;
  String? file;
  final title = <String>[];
  for (final t in tokens.skip(1)) {
    if (t.startsWith('file:')) {
      file = t.substring(5);
    } else {
      title.add(t);
    }
  }
  return CodeExample(
    lang: langForTag(lang),
    title: title.isEmpty ? fallbackTitle : title.join(' '),
    code: f.code,
    fileName: file,
  );
}

String _slug(String s) {
  final t = fold(s)
      .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
      .replaceAll(RegExp(r'^-+|-+$'), '');
  return t.isEmpty ? 'entry' : t;
}

DocEntry _build(_Draft d, String id) {
  final body = d.body;
  int? fs;
  for (var i = 0; i < body.length; i++) {
    if (body[i].trimLeft().startsWith('```')) {
      fs = i;
      break;
    }
  }
  final before = fs == null ? body : body.sublist(0, fs);
  final paras = before
      .join('\n')
      .split(_paraSplit)
      .map((p) => p.trim())
      .where((p) => p.isNotEmpty)
      .toList();

  final why = paras.isEmpty ? '' : paras.first;
  final exp1 = paras.length > 1 ? paras.sublist(1).join('\n\n') : '';

  CodeExample? example;
  var exp2 = '';
  if (fs != null) {
    final f = _readFence(body, fs);
    example = _toExample(f, 'Example');
    final rest = f.end + 1 >= body.length
        ? <String>[]
        : body.sublist(f.end + 1);
    exp2 = rest.join('\n').trim();
  }

  final more = <CodeExample>[];
  String? pending;
  for (var i = 0; i < d.examples.length; i++) {
    final line = d.examples[i];
    final h3 = _h3.firstMatch(line);
    if (h3 != null) {
      pending = h3.group(1);
      continue;
    }
    if (line.trimLeft().startsWith('```')) {
      final f = _readFence(d.examples, i);
      more.add(_toExample(f, pending ?? 'Example ${more.length + 1}'));
      pending = null;
      i = f.end;
    }
  }

  final refs = <String>[];
  for (final raw in d.refs) {
    var l = raw.trim();
    if (l.isEmpty) continue;
    if (l.startsWith('- ') || l.startsWith('* ')) l = l.substring(2).trim();
    final m = _mdLink.firstMatch(l);
    refs.add(m == null ? l : '${m.group(1)}|${m.group(2)}');
  }

  return DocEntry(
    id: id,
    title: d.title,
    why: why,
    explanation1: exp1,
    example: example,
    explanation2: exp2,
    examples: more,
    footer: d.footer.join('\n').trim(),
    references: refs,
  );
}

List<DocEntry> parseDocsMarkdown(String md) {
  final lines = md.replaceAll('\r\n', '\n').split('\n');
  final drafts = <_Draft>[];
  _Draft? cur;
  var section = 'why';
  var inFence = false;

  for (final raw in lines) {
    if (raw.trimLeft().startsWith('```')) {
      inFence = !inFence;
      cur?.list(section).add(raw);
      continue;
    }
    if (!inFence) {
      final m1 = _h1.firstMatch(raw);
      if (m1 != null) {
        var title = m1.group(1)!;
        String? id;
        final tag = _idTag.firstMatch(title);
        if (tag != null) {
          id = tag.group(1);
          title = title.substring(0, tag.start);
        }
        cur = _Draft(title.trim(), id);
        drafts.add(cur);
        section = 'why';
        continue;
      }
      final m2 = _h2.firstMatch(raw);
      if (cur != null && m2 != null) {
        final name = m2.group(1)!.trim().toLowerCase();
        if (name == 'why') {
          section = 'why';
        } else if (name == 'examples' || name == 'more examples') {
          section = 'examples';
        } else if (name == 'footer') {
          section = 'footer';
        } else if (name == 'references' || name == 'reference') {
          section = 'references';
        } else {
          cur.list(section).add('### ${m2.group(1)}');
        }
        continue;
      }
    }
    cur?.list(section).add(raw);
  }

  final used = <String>{};
  final out = <DocEntry>[];
  for (final d in drafts) {
    var id = d.id ?? _slug(d.title);
    final base = id;
    var n = 2;
    while (!used.add(id)) {
      id = '$base-${n++}';
    }
    out.add(_build(d, id));
  }
  return out;
}
