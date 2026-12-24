import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'code_view.dart';
import 'docs_markdown.dart';
import 'docs_model.dart';
import 'links.dart';
import 'theme.dart';

final _inline = RegExp(
  r'`([^`\n]+)`|\*\*([^*\n]+)\*\*|\[([^\]\n]+)\]\(([^)\s]+)\)',
);
// a `|` inside `code` doesn't end a cell
final _cell = RegExp(r'(?:`[^`]*`|[^|`])+');

/// Light markdown: `code`, **bold**, [links](book/entry), bullets, `###`
/// subheadings, tables and fenced blocks.
class DocText extends StatelessWidget {
  final String text;
  final Color accent;
  final double size;
  final bool italic;

  /// Opens a link. Without it, only the web addresses work.
  final void Function(String target)? onLink;

  const DocText({
    super.key,
    required this.text,
    required this.accent,
    this.size = 16,
    this.italic = false,
    this.onLink,
  });

  @override
  Widget build(BuildContext context) => SelectableArea(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: blocks(),
    ),
  );

  Widget _rich(String s, {double? size, Color? color}) => _RichLine(
    text: s,
    accent: accent,
    size: size ?? this.size,
    color: color ?? const Color(0xFFBDB8C4),
    italic: italic,
    onLink: onLink,
  );

  Widget _bullet(String s) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 6,
          height: 6,
          margin: EdgeInsets.only(top: size * .72, right: 12),
          decoration: BoxDecoration(color: accent, shape: BoxShape.circle),
        ),
        Expanded(child: _rich(s)),
      ],
    ),
  );

  Widget _table(List<String> lines) {
    List<String> cells(String l) {
      final t = l.trim();
      final inner = t.substring(1, t.length - 1);
      return [
        for (final m in _cell.allMatches(inner))
          m
              .group(0)!
              .trim()
              .replaceAll(r'\|', '|'), // `\|` is a `|` of the text
      ];
    }

    final head = cells(lines.first);
    final rows = [for (final l in lines.skip(2)) cells(l)];
    final line = BorderSide(color: Colors.white.withValues(alpha: .1));
    Widget cell(String s, {bool header = false}) => Padding(
      padding: const EdgeInsets.fromLTRB(0, 9, 18, 9),
      child: _rich(s, size: 14, color: header ? mutedColor : null),
    );
    return Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 18),
      child: Table(
        columnWidths: {
          // the last column takes what is left
          for (var i = 0; i < head.length; i++)
            i: FlexColumnWidth(i == head.length - 1 ? 1.4 : 1),
        },
        border: TableBorder(horizontalInside: line, bottom: line),
        children: [
          TableRow(children: [for (final c in head) cell(c, header: true)]),
          for (final r in rows)
            TableRow(
              children: [
                for (var i = 0; i < head.length; i++)
                  cell(i < r.length ? r[i] : ''),
              ],
            ),
        ],
      ),
    );
  }

  void _prose(List<Widget> out, List<String> lines) {
    if (lines.isEmpty) return;
    final first = lines.first.trimLeft();
    if (lines.length > 2 && lines.every((l) => l.trim().startsWith('|'))) {
      out.add(_table(lines));
    } else if (lines.every((l) => l.trimLeft().startsWith('- '))) {
      for (final l in lines) {
        out.add(_bullet(l.trimLeft().substring(2)));
      }
      out.add(const SizedBox(height: 6));
    } else if (first.startsWith('### ')) {
      out.add(
        Padding(
          padding: const EdgeInsets.only(top: 18, bottom: 6),
          child: Text(
            first.substring(4),
            style: GoogleFonts.josefinSans(
              color: Colors.white,
              fontSize: 23,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      );
      _prose(out, lines.sublist(1));
    } else {
      out.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: _rich(lines.map((l) => l.trim()).join(' ')),
        ),
      );
    }
  }

  /// One widget for each paragraph, table or code, so that a long page can
  /// build only the ones on the screen.
  List<Widget> blocks() {
    final lines = dedent(text).split('\n');
    final out = <Widget>[];
    var block = <String>[];
    void flush() {
      _prose(out, block);
      block = [];
    }

    for (var i = 0; i < lines.length; i++) {
      if (isFence(lines[i])) {
        flush();
        final (example, end) = readExample(lines, i);
        out.add(
          Padding(
            padding: const EdgeInsets.only(top: 4, bottom: 18),
            child: CodeView.of(example),
          ),
        );
        i = end;
      } else if (lines[i].trim().isEmpty) {
        flush();
      } else {
        block.add(lines[i]);
      }
    }
    flush();
    return out;
  }
}

/// Makes [child] selectable, unless it is already inside a selectable page.
class SelectableArea extends StatelessWidget {
  final Widget child;
  const SelectableArea({super.key, required this.child});

  @override
  Widget build(BuildContext context) =>
      SelectionContainer.maybeOf(context) == null
      ? SelectionArea(child: child)
      : child;
}

/// A paragraph with its `code`, **bold** and links.
class _RichLine extends StatefulWidget {
  final String text;
  final Color accent;
  final double size;
  final Color color;
  final bool italic;
  final void Function(String target)? onLink;

  const _RichLine({
    required this.text,
    required this.accent,
    required this.size,
    required this.color,
    required this.italic,
    required this.onLink,
  });

  @override
  State<_RichLine> createState() => _RichLineState();
}

class _RichLineState extends State<_RichLine> {
  final _taps = <TapGestureRecognizer>[];
  late TextSpan _span = _spans();

  void _clear() {
    for (final t in _taps) {
      t.dispose();
    }
    _taps.clear();
  }

  @override
  void didUpdateWidget(_RichLine old) {
    super.didUpdateWidget(old);
    if (old.text != widget.text ||
        old.accent != widget.accent ||
        old.size != widget.size ||
        old.color != widget.color ||
        old.italic != widget.italic) {
      _clear();
      _span = _spans();
    }
  }

  @override
  void dispose() {
    _clear();
    super.dispose();
  }

  void _open(String target) =>
      widget.onLink == null ? openUrl(target) : widget.onLink!(target);

  TextSpan _spans() {
    final s = widget.text;
    final fontSize = widget.size;
    final kids = <InlineSpan>[];
    var last = 0;
    for (final m in _inline.allMatches(s)) {
      if (m.start > last) kids.add(TextSpan(text: s.substring(last, m.start)));
      last = m.end;
      if (m.group(1) != null) {
        kids.add(
          TextSpan(
            text: m.group(1),
            style: GoogleFonts.jetBrainsMono(
              fontSize: fontSize * .9,
              fontStyle: FontStyle.normal,
              color: Color.lerp(widget.accent, Colors.white, .55),
              backgroundColor: Colors.white.withValues(alpha: .08),
            ),
          ),
        );
      } else if (m.group(2) != null) {
        kids.add(
          TextSpan(
            text: m.group(2),
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        );
      } else {
        final target = m.group(4)!;
        final tap = TapGestureRecognizer()..onTap = () => _open(target);
        _taps.add(tap);
        kids.add(
          TextSpan(
            text: m.group(3),
            recognizer: tap,
            style: TextStyle(
              color: Color.lerp(widget.accent, Colors.white, .35),
              decoration: TextDecoration.underline,
            ),
          ),
        );
      }
    }
    if (last < s.length) kids.add(TextSpan(text: s.substring(last)));
    return TextSpan(
      style: GoogleFonts.poppins(
        color: widget.color,
        fontSize: fontSize,
        height: 1.7,
        fontStyle: widget.italic ? FontStyle.italic : null,
      ),
      children: kids,
    );
  }

  @override
  Widget build(BuildContext context) => Text.rich(_span);
}
