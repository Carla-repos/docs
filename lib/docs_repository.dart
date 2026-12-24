import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart' show ValueNotifier, kReleaseMode;
import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;

import 'docs_content.dart';
import 'docs_markdown.dart';
import 'docs_model.dart';
import 'docs_search.dart';

/// Where the published site looks for newer docs, so that an edit on GitHub
/// doesn't need a deploy.
const docsUrl =
    'https://raw.githubusercontent.com/carla-repos/docs/main/assets/docs';

/// Fills the books with `assets/docs/<id>.md`: first the file that came with the
/// site, so that nobody waits, and then the one on GitHub if it is different.
/// While developing, always the local one.
class DocsRepository {
  static Future<void>? _loading;
  static final _source = <String, String>{}; // the text of each book

  /// True when the books can be read.
  static bool ready = false;

  /// Changes when newer docs arrive from GitHub.
  static final revision = ValueNotifier(0);

  /// Loads once per session; never throws.
  static Future<void> ensureLoaded() => _loading ??= _load();

  static Future<void> _load() async {
    await Future.wait(allBooks.map(_loadLocal));
    DocsIndex.reset();
    ready = true;
    if (kReleaseMode) unawaited(_update());
  }

  static Future<void> _loadLocal(DocBook b) async {
    try {
      _use(b, await rootBundle.loadString('assets/docs/${b.id}.md'));
    } catch (_) {} // the book keeps its error entry
  }

  static Future<void> _update() async {
    final files = await Future.wait(
      allBooks.map((b) => _download('$docsUrl/${b.id}.md')),
    );
    var changed = false;
    for (final (i, b) in allBooks.indexed) {
      if (_use(b, files[i])) changed = true;
    }
    if (!changed) return;
    DocsIndex.reset();
    revision.value++;
  }

  /// True if [md] is valid and new.
  static bool _use(DocBook b, String? md) {
    if (md == null || md == _source[b.id]) return false;
    final entries = parseDocsMarkdown(md);
    if (entries.isEmpty) return false;
    b.entries = entries;
    _source[b.id] = md;
    return true;
  }

  static Future<String?> _download(String url) async {
    try {
      final r = await http
          .get(Uri.parse(url))
          .timeout(const Duration(seconds: 4));
      if (r.statusCode == 200) return utf8.decode(r.bodyBytes);
    } catch (_) {}
    return null;
  }
}
