import 'package:flutter/material.dart';

import 'home_page.dart';

const _dq = r'"(?:\\.|[^"\\\n])*"';
const _sq = r"'(?:\\.|[^'\\\n])*'";

enum Tok {
  comment,
  string,
  number,
  keyword,
  type,
  directive,
  function,
  property,
  special,
  operator,
  punct,
}

class SyntaxRule {
  final Tok tok;
  final String pattern; // no capturing groups, use (?: ... )
  const SyntaxRule(this.tok, this.pattern);
}

class LangSyntax {
  static const plain = Color(0xFFE6E6E6);
  static const commentColor = Color(0xFF6B6B7B);

  final String label;
  final String ext;
  final Color accent;
  final Map<Tok, Color> palette;
  final List<SyntaxRule> rules;
  final RegExp _re;

  LangSyntax({
    required this.label,
    required this.ext,
    required this.accent,
    required this.palette,
    required this.rules,
  }) : _re = RegExp(
         rules.map((r) => '(${r.pattern})').join('|'),
         multiLine: true,
       );

  TextStyle _styleFor(Tok t) {
    final color = t == Tok.comment ? commentColor : (palette[t] ?? plain);
    return TextStyle(
      color: color,
      fontWeight: (t == Tok.keyword || t == Tok.directive)
          ? FontWeight.w700
          : null,
      fontStyle: t == Tok.comment ? FontStyle.italic : null,
    );
  }

  List<TextSpan> highlight(String code) {
    final spans = <TextSpan>[];
    var last = 0;
    for (final m in _re.allMatches(code)) {
      if (m.end == m.start) continue;
      if (m.start > last) {
        spans.add(TextSpan(text: code.substring(last, m.start)));
      }
      var tok = Tok.punct;
      for (var i = 0; i < rules.length; i++) {
        if (m.group(i + 1) != null) {
          tok = rules[i].tok;
          break;
        }
      }
      spans.add(TextSpan(text: m.group(0), style: _styleFor(tok)));
      last = m.end;
    }
    if (last < code.length) spans.add(TextSpan(text: code.substring(last)));
    return spans;
  }
}

Map<Tok, Color> _palette({
  required Color keyword,
  required Color type,
  required Color string,
  required Color number,
  required Color directive,
  required Color function,
  required Color property,
  required Color special,
  Color op = const Color(0xFF9A9AA8),
  Color punct = const Color(0xFF9A9AA8),
}) => {
  Tok.keyword: keyword,
  Tok.type: type,
  Tok.string: string,
  Tok.number: number,
  Tok.directive: directive,
  Tok.function: function,
  Tok.property: property,
  Tok.special: special,
  Tok.operator: op,
  Tok.punct: punct,
};

final carlaSyntax = LangSyntax(
  label: 'Carla',
  ext: 'crl',
  accent: carlaPurple,
  palette: _palette(
    keyword: const Color(0xFFC77DFF),
    type: const Color(0xFFFFFFFF),
    string: const Color(0xFFE0AAFF),
    number: const Color(0xFF9D4EDD),
    directive: const Color(0xFFD946EF),
    function: const Color(0xFFEBD4FF),
    property: const Color(0xFFE6E6E6),
    special: const Color(0xFFFF5CCB),
  ),
  rules: const [
    SyntaxRule(Tok.comment, r'--[^\n]*'),
    SyntaxRule(Tok.string, _dq),
    SyntaxRule(Tok.directive, r'@_?[A-Za-z]\w*'),
    SyntaxRule(Tok.special, r'\bruna:|\b[A-Za-z_]\w*!(?!=)'),
    SyntaxRule(
      Tok.keyword,
      r'\b(?:fn|as|let|const|using|extend|if|else|var|return|constexpr|self|while|for|loop|match|break|continue|true|false)\b',
    ),
    SyntaxRule(
      Tok.type,
      r'\b(?:int|uint|byte|bool|void|string|cstr_z|float|char)\b|\b[A-Z]\w*\b',
    ),
    SyntaxRule(
      Tok.number,
      r'\b(?:0x[0-9A-Fa-f_]+|0b[01_]+|\d[\d_]*(?:\.\d+)?)\b',
    ),
    SyntaxRule(Tok.function, r'\b[A-Za-z_]\w*(?=\s*\()'),
    SyntaxRule(Tok.operator, r':=|\.\*|::|\.\.|=>|[-+*/%&|^~<>=!]+'),
    SyntaxRule(Tok.punct, r'[{}()\[\];,.:]'),
  ],
);

// Morgana IR: purple + pink
final morganaSyntax = LangSyntax(
  label: 'Morgana',
  ext: 'mor',
  accent: carlaPurple,
  palette: _palette(
    keyword: const Color(0xFFCE6BE0),
    type: const Color(0xFFEA80FC),
    string: const Color(0xFFFF80AB),
    number: const Color(0xFFFF4081),
    directive: const Color(0xFFF48FB1),
    function: const Color(0xFFFFC1E3),
    property: const Color(0xFFE6E6E6),
    special: const Color(0xFFFF5C93),
  ),
  rules: const [
    SyntaxRule(Tok.comment, r';[^\n]*|//[^\n]*'),
    SyntaxRule(Tok.string, _dq),
    SyntaxRule(Tok.directive, r'^[ \t]*\.?[A-Za-z_]\w*:'),
    SyntaxRule(
      Tok.function,
      r'(?<=\bcall\s)[A-Za-z_]\w*|(?<=\bunfold\s)[A-Za-z_]\w*',
    ),
    SyntaxRule(
      Tok.keyword,
      r'\b(?:alloc|store|load|move|call_indirect|call|br|ret|unfold|turn_pin|add|sub|mul|div|cmp)\b',
    ),
    SyntaxRule(Tok.special, r'\b(?:on|off)\b'),
    SyntaxRule(
      Tok.type,
      r'\b(?:i8|i16|i32|i64|u8|u16|u32|u64|ptr|void|bool)\b',
    ),
    SyntaxRule(Tok.number, r'\b0x[0-9A-Fa-f]+\b|-?\b\d+\b'),
    SyntaxRule(Tok.operator, r'[=,<>+\-*/]'),
    SyntaxRule(Tok.punct, r'[{}()\[\]]'),
  ],
);

// Runa (Lua): purple
final runaSyntax = LangSyntax(
  label: 'Runa',
  ext: 'lua',
  accent: runaPurple,
  palette: _palette(
    keyword: const Color(0xFFB388FF),
    type: const Color(0xFF9FA8DA),
    string: const Color(0xFFD1C4E9),
    number: const Color(0xFF9575CD),
    directive: const Color(0xFFB388FF),
    function: const Color(0xFFEDE7F6),
    property: const Color(0xFFE6E6E6),
    special: const Color(0xFFB388FF),
  ),
  rules: const [
    SyntaxRule(Tok.comment, r'--\[\[[\s\S]*?\]\]|--[^\n]*'),
    SyntaxRule(Tok.string, _dq),
    SyntaxRule(Tok.string, r"'(?:\\.|[^'\\\n])*'"),
    SyntaxRule(
      Tok.keyword,
      r'\b(?:and|break|do|else|elseif|end|false|for|function|goto|if|in|local|nil|not|or|repeat|return|then|true|until|while)\b',
    ),
    SyntaxRule(
      Tok.type,
      r'\b(?:print|require|pairs|ipairs|table|string|math|io|type|tostring|tonumber)\b',
    ),
    SyntaxRule(Tok.number, r'\b(?:0x[0-9A-Fa-f]+|\d+(?:\.\d+)?)\b'),
    SyntaxRule(Tok.function, r'\b[A-Za-z_]\w*(?=\s*\()'),
    SyntaxRule(Tok.operator, r'==|~=|<=|>=|\.\.\.?|[-+*/%^#<>=]'),
    SyntaxRule(Tok.punct, r'[{}()\[\];,.:]'),
  ],
);

// Eva: orange
final evaSyntax = LangSyntax(
  label: 'Eva',
  ext: 'eva',
  accent: evaOrange,
  palette: _palette(
    keyword: const Color(0xFFFFB74D),
    type: const Color(0xFFFFCC80),
    string: const Color(0xFFFFE0B2),
    number: const Color(0xFFFF9800),
    directive: const Color(0xFFFFA726),
    function: const Color(0xFFFFD180),
    property: const Color(0xFFFF8A50),
    special: const Color(0xFFFFB74D),
  ),
  rules: const [
    SyntaxRule(Tok.comment, r"'[^\n]*"),
    SyntaxRule(Tok.string, _dq),
    SyntaxRule(Tok.directive, r'@[A-Za-z_]\w*'),
    SyntaxRule(Tok.property, r'\b[A-Za-z_]\w*(?=\s*:)'),
    SyntaxRule(Tok.keyword, r'\b(?:true|false|null)\b'),
    SyntaxRule(Tok.number, r'\b\d+(?:\.\d+)?\b'),
    SyntaxRule(Tok.function, r'\b[A-Za-z_]\w*(?=\s*\()'),
    SyntaxRule(Tok.operator, r'[:=]'),
    SyntaxRule(Tok.punct, r'[\[\]{}(),]'),
  ],
);

// Sake: red
final sakeSyntax = LangSyntax(
  label: 'Sake',
  ext: 'Sake',
  accent: sakeRed,
  palette: _palette(
    keyword: const Color(0xFFFF5252),
    type: const Color(0xFFFF8A80),
    string: const Color(0xFFFFCDD2),
    number: const Color(0xFFEF9A9A),
    directive: const Color(0xFFFF5252),
    function: const Color(0xFFFFEBEE),
    property: const Color(0xFFFF6E6E),
    special: const Color(0xFFFFAB91),
  ),
  rules: const [
    SyntaxRule(Tok.comment, r'//[^\n]*'),
    SyntaxRule(Tok.string, _dq),
    SyntaxRule(Tok.special, r'`[^`]*`'),
    SyntaxRule(Tok.type, r'\b[A-Za-z0-9_]+::[A-Za-z0-9_]+\b'),
    SyntaxRule(
      Tok.keyword,
      r'\b(?:rule|runner|architecture|dependencies|die|log|if|else)\b',
    ),
    SyntaxRule(Tok.property, r'\b[A-Za-z_]\w*(?=\s*=>)'),
    SyntaxRule(Tok.number, r'\b\d+(?:\.\d+)?\b'),
    SyntaxRule(Tok.operator, r'=>|::|[=!<>]+'),
    SyntaxRule(Tok.punct, r'[{}()\[\],;]'),
  ],
);

final plainSyntax = LangSyntax(
  label: 'Text',
  ext: 'txt',
  accent: const Color(0xFF9A9AA8),
  palette: const <Tok, Color>{},
  rules: const [SyntaxRule(Tok.punct, r'(?!)')], // never matches
);

final shellSyntax = LangSyntax(
  label: 'Shell',
  ext: 'sh',
  accent: const Color(0xFF26A69A),
  palette: const <Tok, Color>{
    Tok.directive: Color(0xFF4DB6AC), // prompt
    Tok.function: Color(0xFFE0F2F1), // command
    Tok.keyword: Color(0xFF80CBC4),
    Tok.string: Color(0xFFA5D6A7),
    Tok.number: Color(0xFFFFCC80),
    Tok.property: Color(0xFF90CAF9), // flags
    Tok.special: Color(0xFFCE93D8), // variables
    Tok.operator: Color(0xFF9A9AA8),
    Tok.punct: Color(0xFF9A9AA8),
  },
  rules: const [
    SyntaxRule(Tok.comment, r'#[^\n]*'),
    SyntaxRule(Tok.string, _dq),
    SyntaxRule(Tok.string, _sq),
    SyntaxRule(Tok.directive, r'^[ \t]*(?:\$|>)(?= )'),
    SyntaxRule(Tok.function, r'(?<=\$ )[\w./-]+'),
    SyntaxRule(Tok.special, r'\$\{?\w+\}?'),
    SyntaxRule(Tok.property, r'(?<=\s)--?[A-Za-z][\w-]*'),
    SyntaxRule(
      Tok.keyword,
      r'\b(?:if|then|else|fi|for|do|done|while|case|esac|export|cd|echo|sudo|source)\b',
    ),
    SyntaxRule(Tok.number, r'\b\d+\b'),
    SyntaxRule(Tok.operator, r'[|&;<>=]+'),
    SyntaxRule(Tok.punct, r'[{}()\[\]]'),
  ],
);

final jsonSyntax = LangSyntax(
  label: 'JSON',
  ext: 'json',
  accent: const Color(0xFFFFCA28),
  palette: const <Tok, Color>{
    Tok.property: Color(0xFF90CAF9),
    Tok.string: Color(0xFFA5D6A7),
    Tok.number: Color(0xFFFFCC80),
    Tok.keyword: Color(0xFFCE93D8),
    Tok.punct: Color(0xFF9A9AA8),
  },
  rules: const [
    SyntaxRule(Tok.property, r'"(?:\\.|[^"\\\n])*"(?=\s*:)'),
    SyntaxRule(Tok.string, _dq),
    SyntaxRule(Tok.keyword, r'\b(?:true|false|null)\b'),
    SyntaxRule(Tok.number, r'-?\b\d+(?:\.\d+)?(?:[eE][+-]?\d+)?\b'),
    SyntaxRule(Tok.punct, r'[{}\[\],:]'),
  ],
);

final cSyntax = LangSyntax(
  label: 'C',
  ext: 'c',
  accent: const Color(0xFF42A5F5),
  palette: const <Tok, Color>{
    Tok.keyword: Color(0xFF64B5F6),
    Tok.type: Color(0xFF4DD0E1),
    Tok.string: Color(0xFFA5D6A7),
    Tok.number: Color(0xFFFFCC80),
    Tok.directive: Color(0xFFBA68C8),
    Tok.function: Color(0xFFFFF59D),
    Tok.operator: Color(0xFF9A9AA8),
    Tok.punct: Color(0xFF9A9AA8),
  },
  rules: const [
    SyntaxRule(Tok.comment, r'//[^\n]*|/\*[\s\S]*?\*/'),
    SyntaxRule(Tok.string, _dq),
    SyntaxRule(Tok.string, r"'(?:\\.|[^'\\\n])'"),
    SyntaxRule(Tok.directive, r'^[ \t]*#[ \t]*\w+'),
    SyntaxRule(
      Tok.keyword,
      r'\b(?:if|else|for|while|do|switch|case|break|continue|return|struct|enum|union|typedef|static|const|extern|sizeof)\b',
    ),
    SyntaxRule(
      Tok.type,
      r'\b(?:int|char|void|long|short|unsigned|signed|float|double|bool|size_t|u?int\d+_t)\b',
    ),
    SyntaxRule(Tok.number, r'\b(?:0x[0-9A-Fa-f]+|\d+(?:\.\d+)?)\b'),
    SyntaxRule(Tok.function, r'\b[A-Za-z_]\w*(?=\s*\()'),
    SyntaxRule(Tok.operator, r'[-+*/%&|^~<>=!?:]+'),
    SyntaxRule(Tok.punct, r'[{}()\[\];,.]'),
  ],
);

/// Maps the tag after ``` to a highlighter.
LangSyntax langForTag(String tag) {
  switch (tag.toLowerCase()) {
    case 'carla':
    case 'crl':
      return carlaSyntax;
    case 'morgana':
    case 'mor':
    case 'ir':
      return morganaSyntax;
    case 'lua':
    case 'runa':
      return runaSyntax;
    case 'eva':
      return evaSyntax;
    case 'sake':
      return sakeSyntax;
    case 'shell':
    case 'sh':
    case 'bash':
    case 'zsh':
    case 'console':
      return shellSyntax;
    case 'json':
      return jsonSyntax;
    case 'c':
    case 'h':
      return cSyntax;
    default:
      return plainSyntax;
  }
}
