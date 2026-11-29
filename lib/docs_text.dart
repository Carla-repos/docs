import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'docs_model.dart';
import 'docs_syntax.dart';
import 'home_page.dart';

final _fence = RegExp(r'```([A-Za-z0-9_+\-]*)[ \t]*\n([\s\S]*?)\n?```');
final _inline = RegExp(r'`([^`\n]+)`|\*\*([^*\n]+)\*\*');
final _blank = RegExp(r'\n[ \t]*\n');

class DocText extends StatelessWidget {
  final String text;
  final Color accent;
  final double size;
  final bool italic;

  const DocText({
    super.key,
    required this.text,
    required this.accent,
    this.size = 16,
    this.italic = false,
  });

  TextSpan _spans(String s) {
    final base = GoogleFonts.poppins(
      color: const Color(0xFFB4B4B4),
      fontSize: size,
      height: 1.7,
      fontStyle: italic ? FontStyle.italic : null,
    );
    final codeColor = Color.lerp(accent, Colors.white, .55)!;
    final kids = <InlineSpan>[];
    var last = 0;
    for (final m in _inline.allMatches(s)) {
      if (m.start > last) kids.add(TextSpan(text: s.substring(last, m.start)));
      if (m.group(1) != null) {
        kids.add(
          TextSpan(
            text: ' ${m.group(1)} ',
            style: GoogleFonts.jetBrainsMono(
              fontSize: size * .88,
              color: codeColor,
              backgroundColor: Colors.white.withValues(alpha: .08),
            ),
          ),
        );
      } else {
        kids.add(
          TextSpan(
            text: m.group(2),
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        );
      }
      last = m.end;
    }
    if (last < s.length) kids.add(TextSpan(text: s.substring(last)));
    return TextSpan(style: base, children: kids);
  }

  Widget _bullet(String s) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 6,
          height: 6,
          margin: EdgeInsets.only(top: size * .85, right: 12),
          decoration: BoxDecoration(color: accent, shape: BoxShape.circle),
        ),
        Expanded(child: SelectableText.rich(_spans(s))),
      ],
    ),
  );

  void _prose(List<Widget> out, String s) {
    for (final raw in s.split(_blank)) {
      final p = raw.trim();
      if (p.isEmpty) continue;
      final lines = p.split('\n');
      if (lines.every((l) => l.trimLeft().startsWith('- '))) {
        for (final l in lines) {
          out.add(_bullet(l.trimLeft().substring(2)));
        }
        out.add(const SizedBox(height: 6));
      } else if (p.startsWith('### ')) {
        out.add(
          Padding(
            padding: const EdgeInsets.only(top: 14, bottom: 6),
            child: Text(
              p.substring(4),
              style: GoogleFonts.josefinSans(
                color: softWhite,
                fontSize: 22,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        );
      } else {
        out.add(
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: SelectableText.rich(_spans(p.replaceAll('\n', ' '))),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final src = dedent(text);
    final out = <Widget>[];
    var last = 0;
    for (final m in _fence.allMatches(src)) {
      _prose(out, src.substring(last, m.start));
      final tag = m.group(1) ?? '';
      out.add(
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: CodeView(
            code: m.group(2)!,
            lang: langForTag(tag),
            fileName: tag.isEmpty ? 'text' : tag,
          ),
        ),
      );
      last = m.end;
    }
    _prose(out, src.substring(last));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: out,
    );
  }
}
