import 'package:flutter/material.dart' show Color;
import 'code_view.dart' show CodeExample;

/// Removes the common indentation of a multi-line string, so doc text can be
/// indented naturally inside the Dart source.
String dedent(String s) {
  final lines = s.replaceAll('\r\n', '\n').split('\n');
  var min = 1 << 30;
  for (final l in lines) {
    if (l.trim().isEmpty) continue;
    final n = l.length - l.trimLeft().length;
    if (n < min) min = n;
  }
  if (min == 1 << 30 || min == 0) return s.trim();
  return lines
      .map((l) => l.length >= min ? l.substring(min) : l.trimLeft())
      .join('\n')
      .trim();
}

/// One "folder" of a docs book: a keyword, a function, a concept...
///
/// [why], [explanation1], [explanation2] and [footer] accept light markdown:
/// `inline code`, **bold**, "- " bullets, "### " subheadings and fenced
/// blocks (```shell, ```json, ```c, ```carla, ```lua, ```eva, ```sake,
/// ```morgana).
///
/// [references] entries are either 'Label|https://url', 'Label|book/entry-id'
/// (jumps inside the docs) or plain text.
class DocEntry {
  final String id;
  final String title;
  final String why;
  final String explanation1;
  final CodeExample? example;
  final String explanation2;
  final List<CodeExample> examples;
  final String footer;
  final List<String> references;

  const DocEntry({
    required this.id,
    required this.title,
    this.why = '',
    this.explanation1 = '',
    this.example,
    this.explanation2 = '',
    this.examples = const [],
    this.footer = '',
    this.references = const [],
  });
}

class DocBook {
  final String id;
  final String name;
  final String subtitle;
  final Color color;
  final Color? color2;

  /// Replaced by the entries downloaded from GitHub (see docs_repository).
  List<DocEntry> entries;

  DocBook({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.color,
    required this.entries,
    this.color2,
  });
}
