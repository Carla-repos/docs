import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import 'base_widgets.dart';
import 'docs_syntax.dart';
import 'docs_text.dart';
import 'pressable.dart';
import 'theme.dart';

// ─────────────────────────────────────────────────────────────
// Code view + "Code examples" component
// ─────────────────────────────────────────────────────────────
class CodeExample {
  final LangSyntax lang;
  final String title;
  final String code;
  final String? fileName;
  final String? note;

  /// What it prints, checked by tool/check_docs.py.
  final String? output;

  const CodeExample({
    required this.lang,
    required this.title,
    required this.code,
    this.fileName,
    this.note,
    this.output,
  });
}

const _inMain = '-- in main\n';

/// A short example of Carla as a whole program, ready to build.
/// tool/check_docs.py has the same function.
String fullProgram(String code) {
  final at = code.indexOf(_inMain);
  if (at < 0) return code;
  final top = code.substring(0, at).trim();
  final body = code
      .substring(at + _inMain.length)
      .trim()
      .split('\n')
      .map((l) => l.trim().isEmpty ? '' : '    $l')
      .join('\n');
  return '..@import("basic");\n'
      'const io := @import("stdio");\n\n'
      '${top.isEmpty ? '' : '$top\n\n'}'
      '@_start\n'
      'int main = fn() {\n'
      '$body\n'
      '    0\n'
      '}\n';
}

class CodeView extends StatefulWidget {
  final String code;
  final LangSyntax lang;
  final String? fileName;
  final String? output;

  const CodeView({
    super.key,
    required this.code,
    required this.lang,
    this.fileName,
    this.output,
  });

  CodeView.of(CodeExample e, {super.key})
    : code = e.code,
      lang = e.lang,
      fileName = e.fileName,
      output = e.output;

  @override
  State<CodeView> createState() => _CodeViewState();
}

class _CodeViewState extends State<CodeView> {
  bool _copied = false;
  late List<TextSpan> _spans = widget.lang.highlight(widget.code);

  @override
  void didUpdateWidget(CodeView old) {
    super.didUpdateWidget(old);
    if (old.code != widget.code || old.lang != widget.lang) {
      _spans = widget.lang.highlight(widget.code);
    }
  }

  Future<void> _copy() async {
    setState(() => _copied = true); // the answer to the touch comes first
    try {
      await Clipboard.setData(ClipboardData(text: fullProgram(widget.code)));
    } catch (_) {
      if (mounted) setState(() => _copied = false);
      return;
    }
    await Future.delayed(const Duration(seconds: 2));
    if (mounted) setState(() => _copied = false);
  }

  @override
  Widget build(BuildContext context) {
    final accent = widget.lang.accent;
    final lines = widget.code.split('\n');
    final mono = GoogleFonts.jetBrainsMono(
      fontSize: 13,
      height: 1.6,
      color: LangSyntax.plain,
    );

    return Container(
      decoration: BoxDecoration(
        color: panelColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accent.withValues(alpha: .4)),
        // too expensive for a phone to draw while it scrolls
        boxShadow: isWide(context)
            ? [BoxShadow(color: accent.withValues(alpha: .14), blurRadius: 40)]
            : null,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SelectionContainer.disabled(
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 6, 8, 6),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: .1),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(13),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: accent,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      widget.fileName ?? 'example.${widget.lang.ext}',
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.jetBrainsMono(
                        fontSize: 12,
                        color: const Color(0xFF9A9AA8),
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _copy,
                    style: TextButton.styleFrom(
                      foregroundColor: _copied
                          ? accent
                          : const Color(0xFF9A9AA8),
                    ),
                    icon: Icon(
                      _copied ? Icons.check : Icons.copy_rounded,
                      size: 16,
                    ),
                    label: Text(
                      _copied
                          ? 'Copied'
                          : widget.code.contains(_inMain)
                          ? 'Copy program'
                          : 'Copy',
                      style: GoogleFonts.poppins(fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(18),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SelectionContainer.disabled(
                    child: Text(
                      List.generate(lines.length, (i) => '${i + 1}').join('\n'),
                      textAlign: TextAlign.right,
                      style: mono.copyWith(color: const Color(0xFF4A4A55)),
                    ),
                  ),
                  const SizedBox(width: 18),
                  SelectableArea(
                    child: Text.rich(TextSpan(style: mono, children: _spans)),
                  ),
                ],
              ),
            ),
          ),
          if (widget.output != null) _Output(widget.output!),
        ],
      ),
    );
  }
}

/// What the program prints, under its code.
class _Output extends StatelessWidget {
  final String text;
  const _Output(this.text);

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(18, 12, 18, 14),
    decoration: BoxDecoration(
      color: Colors.black.withValues(alpha: .45),
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(13)),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          label: 'Output',
          child: const Padding(
            padding: EdgeInsets.only(top: 2),
            child: Icon(Icons.chevron_right, size: 18, color: mutedColor),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SelectableArea(
              child: Text(
                text,
                style: GoogleFonts.jetBrainsMono(
                  fontSize: 13,
                  height: 1.6,
                  color: softWhite,
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

class Pill extends StatelessWidget {
  final String label;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  const Pill({
    super.key,
    required this.label,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Pressable(
      radius: 10,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: .18) : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? color : Colors.white.withValues(alpha: .14),
          ),
        ),
        child: Text(
          label,
          style: GoogleFonts.josefinSans(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: selected ? color : mutedColor,
          ),
        ),
      ),
    );
  }
}

/// The examples of one project: a list of titles and the selected code.
class CodeExamples extends StatefulWidget {
  final List<CodeExample> examples;
  final Color accent;
  const CodeExamples({super.key, required this.examples, required this.accent});

  @override
  State<CodeExamples> createState() => _CodeExamplesState();
}

class _CodeExamplesState extends State<CodeExamples> {
  int _index = 0;

  Widget _item(int i, {required bool wide}) {
    final e = widget.examples[i];
    final selected = i == _index;
    void select() => setState(() => _index = i);
    if (!wide) {
      return Pill(
        label: e.title,
        color: widget.accent,
        selected: selected,
        onTap: select,
      );
    }
    return Semantics(
      selected: selected,
      button: true,
      child: Pressable(
        onTap: select,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
          decoration: BoxDecoration(
            color: widget.accent.withValues(alpha: selected ? .1 : 0),
            border: Border(
              left: BorderSide(
                width: 3,
                color: selected
                    ? widget.accent
                    : Colors.white.withValues(alpha: .1),
              ),
            ),
          ),
          child: Text(
            e.title,
            style: GoogleFonts.josefinSans(
              fontSize: 19,
              fontWeight: FontWeight.w600,
              color: selected ? Colors.white : mutedColor,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    final example = widget.examples[_index];
    final items = [
      for (var i = 0; i < widget.examples.length; i++) _item(i, wide: wide),
    ];
    final view = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (example.note != null) ...[
          DocText(text: example.note!, accent: widget.accent, size: 15),
          const SizedBox(height: 6),
        ],
        CodeView.of(example, key: ValueKey(example)),
      ],
    );
    if (!wide) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(spacing: 8, runSpacing: 8, children: items),
          const SizedBox(height: 18),
          view,
        ],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(width: 250, child: Column(children: items)),
        const SizedBox(width: 40),
        Expanded(child: view),
      ],
    );
  }
}
