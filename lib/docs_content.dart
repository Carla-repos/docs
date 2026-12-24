import 'package:flutter/material.dart';

import 'docs_model.dart';
import 'theme.dart';

/// The books, in the order of the menus. Their text is in
/// `assets/docs/<id>.md`, loaded by docs_repository.dart.
final allBooks = <DocBook>[
  _book(
    'carla',
    'Carla',
    'The language: explicit by design.',
    carlaPurple,
    carlaPink,
  ),
  _book(
    'stdlib',
    'Carla STDLIB',
    'The standard library, small and readable.',
    const Color(0xFFC77DFF),
    carlaPink,
  ),
  _book(
    'morgana',
    'Morgana',
    'Code generation without LLVM.',
    carlaPurple,
    carlaPink,
  ),
  _book('runa', 'Runa', 'Lua inside your program.', runaPurple),
  _book('eva', 'Eva', 'Configuration that can think a little.', evaOrange),
  _book('sake', 'Sake', 'One build file per project.', sakeRed),
];

DocBook _book(
  String id,
  String name,
  String subtitle,
  Color color, [
  Color? color2,
]) => DocBook(
  id: id,
  name: name,
  subtitle: subtitle,
  color: color,
  color2: color2,
  entries: const [
    DocEntry(
      id: 'overview',
      title: 'These docs could not be loaded',
      why: 'The file is missing or has an error in its format.',
      explanation1: 'Reload the page to try again.',
      references: [
        'Report the error|https://github.com/carla-repos/docs/issues',
      ],
    ),
  ],
);

DocBook bookById(String id) =>
    allBooks.firstWhere((b) => b.id == id, orElse: () => allBooks.first);

DocEntry? findEntry(DocBook b, String id) {
  for (final e in b.entries) {
    if (e.id == id) return e;
  }
  return null;
}
