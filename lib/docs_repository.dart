import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'docs_content.dart';
import 'docs_markdown.dart';
import 'docs_model.dart';
import 'docs_search.dart';

const docsRepoOwner = 'carla-repos';
const docsRepoName = 'docs';

/// Branches tried, in order.
const docsBranches = ['main', 'master'];

/// book id -> file names tried in the repo, in order.
/// Edit this if your files are named differently.
const docsFiles = <String, List<String>>{
  'eva': ['eva.md'],
  'sake': ['sake.md', 'samar.md'],
  'carla': ['carla.md'],
  'stdlib': ['stdlib.md', 'carla-stdlib.md'],
  'morgana': ['morgana.md'],
};

/// Downloads the markdown files and replaces each book's entries.
/// The entries written in docs_content.dart stay as the fallback when the
/// download fails (offline, file missing, empty file...).
class DocsRepository {
  static Future<void>? _loading;

  /// Loads once per session; never throws.
  static Future<void> ensureLoaded() => _loading ??= _load();

  static Future<void> reload() {
    _loading = null;
    return ensureLoaded();
  }

  static Future<void> _load() async {
    await Future.wait(allBooks.map(_loadBook));
    DocsIndex.reset();
  }

  static Future<void> _loadBook(DocBook b) async {
    final names = docsFiles[b.id] ?? ['${b.id}.md'];
    for (final branch in docsBranches) {
      for (final name in names) {
        final md = await _get(
          'https://raw.githubusercontent.com/$docsRepoOwner/$docsRepoName/$branch/$name',
        );
        if (md == null) continue;
        final entries = parseDocsMarkdown(md);
        if (entries.isNotEmpty) {
          b.entries = entries;
          return;
        }
      }
    }
  }

  static Future<String?> _get(String url) async {
    try {
      final r = await http
          .get(Uri.parse(url))
          .timeout(const Duration(seconds: 8));
      if (r.statusCode == 200) return utf8.decode(r.bodyBytes);
    } catch (_) {}
    return null;
  }
}
