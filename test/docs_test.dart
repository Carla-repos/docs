import 'dart:io';

import 'package:docs/carla_version.dart';
import 'package:docs/code_view.dart';
import 'package:docs/docs_content.dart';
import 'package:docs/docs_markdown.dart';
import 'package:docs/docs_model.dart';
import 'package:docs/docs_page.dart';
import 'package:docs/docs_repository.dart';
import 'package:docs/docs_syntax.dart';
import 'package:docs/home_benchmarks.dart';
import 'package:docs/home_examples.dart';
import 'package:docs/home_page.dart';
import 'package:docs/links.dart';
import 'package:docs/pressable.dart';
import 'package:docs/site_widgets.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

String _source(String id) => File('assets/docs/$id.md').readAsStringSync();

/// The kind of the first token of [code] with this [text].
Tok? _kind(LangSyntax lang, String code, String text) =>
    lang.tokens(code).firstWhere((t) => t.$2 == text).$1;

/// The home page with all its sections, that come one at a time.
Future<void> _pumpHome(WidgetTester t) async {
  await t.pumpWidget(const MaterialApp(home: HomePage()));
  for (var i = 0; i < 12; i++) {
    await t.pump(const Duration(milliseconds: 30));
  }
}

void main() {
  final books = {
    for (final b in allBooks) b.id: parseDocsMarkdown(_source(b.id)),
  };

  test('every entry has a reason, and every internal link has a target', () {
    final ids = {
      for (final e in books.entries)
        for (final DocEntry d in e.value) '${e.key}/${d.id}',
    };
    for (final b in books.entries) {
      for (final e in b.value) {
        expect(e.why, isNotEmpty, reason: '${b.key}/${e.id}');
        for (final r in e.references) {
          final target = r.split('|').last;
          if (!target.startsWith('http')) {
            expect(ids, contains(target), reason: '${b.key}/${e.id}');
          }
        }
      }
      for (final m in RegExp(r'\]\(([^)\s]+)\)').allMatches(_source(b.key))) {
        final target = m.group(1)!;
        if (RegExp(r'^[a-z]+/[a-z-]+$').hasMatch(target)) {
          expect(ids, contains(target));
        }
      }
    }
    // the ones of the home page
    final home = File('lib/home_page.dart').readAsStringSync();
    for (final m in RegExp(
      r"DocsLink\('[^']+', '(\w+)', '([\w-]+)'\)",
    ).allMatches(home)) {
      expect(ids, contains('${m.group(1)}/${m.group(2)}'));
    }
    for (final id in [
      'carla/targets',
      'carla/getting-started',
      'morgana/microcontrollers',
    ]) {
      expect(ids, contains(id));
    }
  });

  test('the options of the checker are not shown', () {
    final all = [
      ...carlaExamples,
      ...morganaExamples,
      ...runaExamples,
      ...evaExamples,
      ...sakeExamples,
      for (final b in books.values)
        for (final e in b) ?e.example,
    ];
    for (final e in all) {
      expect('${e.title} ${e.fileName}', isNot(contains('|')));
      expect(e.title, isNot(contains('libs:')));
    }
    expect(carlaExamples.first.output, 'Lucas is 15');
  });

  test('a short example becomes a whole program', () {
    expect(
      fullProgram('int f = fn() -> 1;\n\n-- in main\nio.println("a");\n'),
      '..@import("basic");\nconst io := @import("stdio");\n\n'
      'int f = fn() -> 1;\n\n@_start\nint main = fn() {\n'
      '    io.println("a");\n    0\n}\n',
    );
  });

  group('syntax', () {
    test('of Carla', () {
      const controls =
          'if else switch case default while for repeat break continue return defer where';
      const keywords =
          'fn let var const mut using as concept extend namespace unfold extern export our self varargs dyn';
      for (final k in controls.split(' ')) {
        expect(_kind(carlaSyntax, ' $k ', k), Tok.control, reason: k);
      }
      for (final k in keywords.split(' ')) {
        expect(_kind(carlaSyntax, ' $k ', k), Tok.keyword, reason: k);
      }
      for (final t
          in 'int2048 uint256 float1024 ubyte ishort uword ilong c_strz heap_string generic_ptr fn_ref Person T'
              .split(' ')) {
        expect(_kind(carlaSyntax, ' $t ', t), Tok.type, reason: t);
      }
      const reg = 'reg[io, 0x25, 8, ro] = 0b1; -- led';
      expect(_kind(carlaSyntax, reg, 'reg'), Tok.special);
      expect(_kind(carlaSyntax, reg, 'io'), Tok.type);
      expect(_kind(carlaSyntax, reg, 'ro'), Tok.constant);
      expect(_kind(carlaSyntax, reg, '0b1'), Tok.number);
      expect(_kind(carlaSyntax, reg, '-- led'), Tok.comment);
      expect(_kind(carlaSyntax, 'io.println(x);', 'io'), null);
      const when = 'constexpr(runa: os == Linux and arch == avr) { or }';
      expect(_kind(carlaSyntax, when, 'constexpr'), Tok.special);
      expect(_kind(carlaSyntax, when, 'and'), Tok.control);
      expect(_kind(carlaSyntax, when, 'os'), Tok.property);
      expect(_kind(carlaSyntax, 'syscall! 0x1(1)', 'syscall!'), Tok.special);
      expect(_kind(carlaSyntax, 'asm!("nop");', 'asm!'), Tok.special);
      const type = 'using S = reg[8] { 5: ro ready, 6: mode enum { a } };';
      expect(_kind(carlaSyntax, type, 'reg'), Tok.special);
      expect(_kind(carlaSyntax, type, 'ro'), Tok.constant);
      expect(_kind(carlaSyntax, type, 'enum'), Tok.keyword);
      expect(
        _kind(carlaSyntax, 'set_symbol! a = b;', 'set_symbol!'),
        Tok.special,
      );
      expect(_kind(carlaSyntax, 'a != b', '!='), Tok.operator);
      expect(_kind(carlaSyntax, 'x--;', '--'), Tok.operator);
      expect(_kind(carlaSyntax, 'x; -- y;', '-- y;'), Tok.comment);
      expect(_kind(carlaSyntax, '|int `id:"id"`|', '`id:"id"`'), Tok.note);
      expect(_kind(carlaSyntax, '..@import("a")', '..@import'), Tok.directive);
      expect(_kind(carlaSyntax, r'SQUARE($t)', r'$t'), Tok.directive);
    });

    test('of the others', () {
      expect(_kind(morganaSyntax, 'm = str h4869', 'h4869'), Tok.string);
      expect(_kind(morganaSyntax, '  ::loop::', '::loop::'), Tok.directive);
      expect(_kind(morganaSyntax, '  brnz done, end', 'end'), Tok.directive);
      expect(
        _kind(morganaSyntax, 'io_set 0x04, 8, 5, 1, 1', 'io_set'),
        Tok.special,
      );
      expect(_kind(runaSyntax, 'local int = 1', 'local'), Tok.keyword);
      expect(_kind(runaSyntax, 'if a then', 'if'), Tok.control);
      expect(_kind(evaSyntax, 'a: "it\'s"', '"it\'s"'), Tok.string);
      expect(_kind(evaSyntax, 'a: ref(host)', 'host'), Tok.type);
      expect(_kind(evaSyntax, 'a: nil', 'nil'), Tok.constant);
      expect(_kind(sakeSyntax, r'when $os -eq "x"', r'$os'), Tok.special);
      expect(_kind(sakeSyntax, 'override a::b {', 'override'), Tok.keyword);
    });

    test('loses no text', () {
      for (final b in books.values) {
        for (final e in b) {
          final x = e.example;
          if (x == null) continue;
          expect(x.lang.tokens(x.code).map((t) => t.$2).join(), x.code);
          expect(
            x.lang.highlight(x.code).map((s) => s.toPlainText()).join(),
            x.code,
          );
        }
      }
    });
  });

  test('the average speeds agree with the times in the README of Carla', () {
    expect([1, 2, 3].map((i) => (1 / averageSpeed(i)).toStringAsFixed(2)), [
      '1.26',
      '1.04',
      '1.07',
    ]);
  });

  for (final platform in TargetPlatform.values) {
    testWidgets('the download on ${platform.name}', (t) async {
      GoogleFonts.config.allowRuntimeFetching = false;
      debugDefaultTargetPlatformOverride = platform;
      final opened = <String>[];
      const launcher = MethodChannel('plugins.flutter.io/url_launcher');
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(launcher, (
        call,
      ) async {
        opened.add((call.arguments as Map)['url'] as String);
        return true;
      });
      final old = FlutterError.onError;
      FlutterError.onError = (_) {}; // the fonts don't load in a test
      await t.pumpWidget(
        const MaterialApp(home: Scaffold(body: DownloadButton())),
      );
      await t.tap(find.text('Download'));
      await t.pump(const Duration(seconds: 1));
      FlutterError.onError = old;
      final windows = platform == TargetPlatform.windows;
      expect(opened, windows ? [windowsInstallerUrl] : isEmpty);
      expect(
        find.text('Download the .sh?'),
        windows ? findsNothing : findsOneWidget,
      );
      debugDefaultTargetPlatformOverride = null;
    });
  }

  for (final width in [360.0, 768.0, 1440.0]) {
    testWidgets('the home page fits in $width', (t) async {
      GoogleFonts.config.allowRuntimeFetching = false;
      t.view.physicalSize = Size(width, 900);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final overflows = <String>[];
      final old = FlutterError.onError;
      FlutterError.onError = (d) => '${d.exception}'.contains('overflowed')
          ? overflows.add('$d')
          : null; // the fonts don't load in a test
      await _pumpHome(t);
      final shown = <String, int>{};
      for (final (protocol, server) in [
        ('HTTP/2 + TLS', '615,445 requests/s with 14 MB'),
        ('HTTP/3', '179,281 requests/s with 13 MB'),
      ]) {
        // in the middle: the header covers the top
        await Scrollable.ensureVisible(
          t.element(find.text(protocol)),
          alignment: .5,
        );
        await t.pump();
        await t.tap(find.text(protocol));
        await t.pump();
        shown[protocol] = find.text(server).evaluate().length;
      }
      FlutterError.onError = old;
      expect(shown, {'HTTP/2 + TLS': 1, 'HTTP/3': 1});
      expect(overflows, isEmpty);
    });
  }

  test('the version of Carla', () {
    String? read(String v) => parseCarlaVersion(
      'use crate::x;\n\npub const CARLA_VERSION: &\'static str = "$v";\n'
      'const CARLA_PS: &\'static str = "The MCUs time";\n',
    );
    expect(read('26.4+patch-4'), '26.4 patch 4 (alpha)');
    expect(read('26.10+patch-0012'), '26.10 patch 12 (alpha)');
    expect(read('26.5'), '26.5 (alpha)');
    expect(read('26.5+patch-'), isNull);
    expect(parseCarlaVersion('404: Not Found'), isNull);
  });

  testWidgets('a new version of Carla shows on the page', (t) async {
    GoogleFonts.config.allowRuntimeFetching = false;
    final old = FlutterError.onError;
    FlutterError.onError = (_) {}; // the fonts don't load in a test
    final before = carlaVersion.value;
    addTearDown(() => carlaVersion.value = before);
    await _pumpHome(t);
    carlaVersion.value = '27.0 (alpha)';
    await t.pump();
    FlutterError.onError = old;
    expect(find.text('Version 27.0 (alpha)'), findsOneWidget);
    expect(find.textContaining('Carla 27.0 (alpha).'), findsOneWidget);
  });

  testWidgets('newer docs do not move the entry being read', (t) async {
    GoogleFonts.config.allowRuntimeFetching = false;
    t.view.physicalSize = const Size(1440, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final old = FlutterError.onError;
    FlutterError.onError = (_) {}; // the fonts don't load in a test
    final book = bookById('eva');
    final entries = books['eva']!;
    final before = book.entries;
    addTearDown(() => book.entries = before);
    book.entries = entries;
    final read = entries[3];
    await t.pumpWidget(
      MaterialApp(
        home: DocsPage(bookId: 'eva', entryId: read.id),
      ),
    );
    await t.pump();
    double top() => t.getTopLeft(find.text(read.title).last).dy;
    final y = top();
    const added = DocEntry(id: 'added', title: 'Added', why: 'A new entry.');
    book.entries = [added, ...entries];
    DocsRepository.revision.value++;
    await t.pump();
    await t.pump();
    final shown = find.text('Added').evaluate().length;
    final after = top();
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 1));
    FlutterError.onError = old;
    expect(shown, greaterThan(0));
    expect(y, inInclusiveRange(0, 900));
    expect(after, closeTo(y, 1));
  });

  testWidgets('the docs build only what shows, and jump to any entry', (
    t,
  ) async {
    GoogleFonts.config.allowRuntimeFetching = false;
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final old = FlutterError.onError;
    final errors = <String>[];
    FlutterError.onError = (d) {
      final e = '${d.exception}'; // the fonts don't load in a test
      if (!e.contains('google_fonts') && !e.contains('GoogleFonts')) {
        errors.add(e);
      }
    };
    final book = bookById('carla');
    final before = book.entries;
    addTearDown(() => book.entries = before);
    final entries = book.entries = books['carla']!;
    await t.pumpWidget(const MaterialApp(home: DocsPage(bookId: 'carla')));
    await t.pump();
    final codes = find.byType(CodeView).evaluate().length;
    final tops = <double>[];
    for (final e in [entries[20], entries[3], entries.last]) {
      await t.tap(find.byIcon(Icons.menu));
      await t.pumpAndSettle();
      final item = find.descendant(
        of: find.byType(Drawer),
        matching: find.text(e.title),
      );
      await t.scrollUntilVisible(
        item,
        e == entries[3] ? -200 : 200,
        scrollable: find
            .descendant(
              of: find.descendant(
                of: find.byType(Drawer),
                matching: find.byType(ListView),
              ),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await t.pumpAndSettle();
      await t.tap(item);
      await t.pumpAndSettle();
      tops.add(t.getTopLeft(find.text(e.title)).dy);
    }
    // back over what was never built
    for (var i = 0; i < 5; i++) {
      await t.drag(find.byType(CustomScrollView), const Offset(0, 500));
      await t.pump();
    }
    final moved = find.text(entries.last.title).evaluate().isEmpty;
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 1));
    FlutterError.onError = old;
    expect(errors, isEmpty);
    expect(codes, lessThan(5));
    for (final y in tops) {
      expect(y, inInclusiveRange(64, 130)); // right under the bar
    }
    expect(moved, isTrue);
  });

  testWidgets('a button in a list lights up in the frame of the touch', (
    t,
  ) async {
    var taps = 0;
    await t.pumpWidget(
      MaterialApp(
        home: ListView(
          children: [
            Pressable(
              onTap: () => taps++,
              child: const SizedBox(height: 50, child: Text('Tap')),
            ),
            const SizedBox(height: 2000),
          ],
        ),
      ),
    );
    double light() {
      final box = t
          .widgetList<DecoratedBox>(
            find.descendant(
              of: find.byType(Pressable),
              matching: find.byType(DecoratedBox),
            ),
          )
          .firstWhere((d) => d.position == DecorationPosition.foreground);
      return (box.decoration as BoxDecoration).color!.a;
    }

    expect(light(), 0);
    final touch = await t.startGesture(t.getCenter(find.text('Tap')));
    await t.pump();
    expect(light(), greaterThan(.1));
    await touch.moveBy(const Offset(0, -40)); // it was a scroll
    await touch.up();
    await t.pumpAndSettle();
    expect(light(), 0);
    expect(taps, 0);
    await t.tap(find.text('Tap'));
    await t.pumpAndSettle();
    expect(taps, 1);
  });
}
