import 'package:flutter/material.dart';

import 'docs_model.dart';
import 'docs_syntax.dart';
import 'home_page.dart';

CodeExample ex(
  LangSyntax lang,
  String title,
  String code, {
  String? file,
  String? note,
}) => CodeExample(
  lang: lang,
  title: title,
  code: dedent(code),
  fileName: file,
  note: note,
);

final allBooks = <DocBook>[
  evaDocs,
  sakeDocs,
  carlaDocs,
  carlaStdlibDocs,
  morganaDocs,
];

DocBook bookById(String id) =>
    allBooks.firstWhere((b) => b.id == id, orElse: () => allBooks.first);

DocEntry? findEntry(DocBook b, String id) {
  for (final e in b.entries) {
    if (e.id == id) return e;
  }
  return null;
}

final evaDocs = DocBook(
  id: 'eva',
  name: 'Eva docs',
  subtitle: 'Declarative project configuration.',
  color: evaOrange,
  entries: [
    DocEntry(
      id: 'overview',
      title: 'Fail to load',
      why: "The file was not found, there is no internet, or maybe there is a fail in the file format.",
      explanation1: "Sorry about that.",
      references: [ "Report error|https://github.com/Carla-repos/docs/issues" ]
    ),
  ]
);

final sakeDocs = DocBook(
  id: 'sake',
  name: 'Sake docs',
  subtitle: 'A portable build language. One Sake file per project.',
  color: sakeRed,
  entries: [
    DocEntry(
      id: 'overview',
      title: 'Fail to load',
      why: "The file was not found, there is no internet, or maybe there is a fail in the file format.",
      explanation1: "Sorry about that.",
      references: [ "Report error|https://github.com/Carla-repos/docs/issues" ]
    ),
  ]
);

final carlaDocs = DocBook(
  id: 'carla',
  name: 'Carla docs',
  subtitle: 'The language: explicit by design.',
  color: carlaPurple,
  color2: carlaPink,
  entries: [
    DocEntry(
      id: 'overview',
      title: 'Fail to load',
      why: "The file was not found, there is no internet, or maybe there is a fail in the file format.",
      explanation1: "Sorry about that.",
      references: [ "Report error|https://github.com/Carla-repos/docs/issues" ]
    ),
  ]
);

final carlaStdlibDocs = DocBook(
  id: 'stdlib',
  name: 'Carla STDLIB',
  subtitle: 'The standard library.',
  color: const Color(0xFFC77DFF),
  color2: carlaPink,
  entries: [
    DocEntry(
      id: 'overview',
      title: 'Fail to load',
      why: "The file was not found, there is no internet, or maybe there is a fail in the file format.",
      explanation1: "Sorry about that.",
      references: [ "Report error|https://github.com/Carla-repos/docs/issues" ]
    ),
  ]
);

final morganaDocs = DocBook(
  id: 'morgana',
  name: 'Morgana docs',
  subtitle: 'Code generation without LLVM.',
  color: carlaPink,
  color2: carlaPurple,
  entries: [
    DocEntry(
      id: 'overview',
      title: 'Fail to load',
      why: "The file was not found, there is no internet, or maybe there is a fail in the file format.",
      explanation1: "Sorry about that.",
      references: [ "Report error|https://github.com/Carla-repos/docs/issues" ]
    ),
  ]
);
