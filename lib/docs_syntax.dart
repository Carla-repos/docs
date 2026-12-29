import 'package:flutter/material.dart';

import 'theme.dart';

const _dq = r'"(?:\\.|[^"\\\n])*"';
const _sq = r"'(?:\\.|[^'\\\n])*'";
const _cNumber = r'\b(?:0x[0-9A-Fa-f]+|\d+(?:\.\d+)?)\b';

enum Tok {
  comment,
  string,
  number,

  /// `true`, `false`, `nil`...
  constant,

  /// Declarations: `let`, `using`, `extend`...
  keyword,

  /// Flow of the program: `if`, `return`, `br`...
  control,
  type,

  /// `@import`, `@typeof`, labels...
  directive,

  /// What makes the language different: `constexpr`, `reg`, `syscall!`...
  special,

  /// Metadata: the notes of Carla.
  note,
  function,
  property,
  operator,
  punct,
}

class SyntaxRule {
  final Tok tok;
  final String pattern; // no capturing groups, use (?: ... )

  /// Parts of the token that stand out as [Tok.special], such as the `{}` of
  /// a format string.
  final String? hole;
  const SyntaxRule(this.tok, this.pattern, {this.hole});
}

class LangSyntax {
  static const plain = Color(0xFFE6E6E6);
  static const commentColor = Color(0xFF7D7A8C);
  static const _dim = Color(0xFF9A9AA8);

  final String label;
  final String ext;
  final Color accent;
  final Map<Tok, Color> palette;
  final List<SyntaxRule> rules;
  final RegExp _re;
  final Map<int, RegExp> _holes;

  LangSyntax({
    required this.label,
    required this.ext,
    required this.accent,
    required this.palette,
    required this.rules,
  }) : _re = RegExp(
         rules.map((r) => '(${r.pattern})').join('|'),
         multiLine: true,
       ),
       _holes = {
         for (final (i, r) in rules.indexed)
           if (r.hole != null) i: RegExp(r.hole!),
       };

  TextStyle styleFor(Tok t) => TextStyle(
    color: switch (t) {
      Tok.comment => commentColor,
      Tok.operator || Tok.punct => palette[t] ?? _dim,
      Tok.control => palette[t] ?? palette[Tok.keyword] ?? plain,
      Tok.constant => palette[t] ?? palette[Tok.number] ?? plain,
      _ => palette[t] ?? plain,
    },
    fontWeight: switch (t) {
      Tok.keyword ||
      Tok.control ||
      Tok.directive ||
      Tok.special => FontWeight.w700,
      _ => null,
    },
    fontStyle: t == Tok.comment ? FontStyle.italic : null,
  );

  TextSpan _token(int rule, String text) {
    final style = styleFor(rules[rule].tok);
    final hole = _holes[rule];
    if (hole == null) return TextSpan(text: text, style: style);
    final kids = <TextSpan>[];
    var last = 0;
    for (final m in hole.allMatches(text)) {
      if (m.end == m.start) continue;
      kids.add(TextSpan(text: text.substring(last, m.start)));
      kids.add(TextSpan(text: m.group(0), style: styleFor(Tok.special)));
      last = m.end;
    }
    kids.add(TextSpan(text: text.substring(last)));
    return TextSpan(style: style, children: kids);
  }

  /// The tokens of [code], with the text of each one.
  List<(Tok?, String)> tokens(String code) => [
    for (final (rule, text) in _split(code))
      (rule == null ? null : rules[rule].tok, text),
  ];

  List<TextSpan> highlight(String code) => [
    for (final (rule, text) in _split(code))
      rule == null ? TextSpan(text: text) : _token(rule, text),
  ];

  Iterable<(int?, String)> _split(String code) sync* {
    var last = 0;
    for (final m in _re.allMatches(code)) {
      if (m.end == m.start) continue;
      if (m.start > last) yield (null, code.substring(last, m.start));
      var rule = 0;
      while (m.group(rule + 1) == null) {
        rule++;
      }
      yield (rule, m.group(0)!);
      last = m.end;
    }
    if (last < code.length) yield (null, code.substring(last));
  }
}

final carlaSyntax = LangSyntax(
  label: 'Carla',
  ext: 'crl',
  accent: carlaPurple,
  palette: const {
    Tok.keyword: Color(0xFFC77DFF),
    Tok.control: Color(0xFFFF6AC1),
    Tok.type: Color(0xFF8AD8F0),
    Tok.string: Color(0xFFF6BFD9),
    Tok.number: Color(0xFFFFB86C),
    Tok.directive: Color(0xFFE05CFF),
    Tok.special: Color(0xFFFF5C93),
    Tok.note: Color(0xFF9EE6B8),
    Tok.function: Color(0xFFEBD4FF),
  },
  rules: const [
    // `x--;` is a decrement; anywhere else `--` starts a comment
    SyntaxRule(Tok.operator, r'(?<=[\w)\]*])--(?=[ \t]*[;){])'),
    SyntaxRule(Tok.comment, r'--[^\n]*'),
    SyntaxRule(Tok.string, _dq, hole: r'\\.|%%|%(?::\d+)?'),
    SyntaxRule(Tok.note, r'`[^`]*`', hole: r'[\w-]+(?=:")'),
    // the Lua of a constexpr(runa: ...)
    SyntaxRule(Tok.special, r'\bconstexpr\b|\bruna:'),
    SyntaxRule(Tok.control, r'(?<=\bruna:[^\n)]*)\b(?:and|or|not)\b'),
    SyntaxRule(
      Tok.property,
      r'(?<=\bruna:[^\n)]*)\b(?:os|arch|larch|chip|libc|wide|floats|pretty)\b',
    ),
    // places of the hardware: reg[io, 0x25, 8, 0..3]
    SyntaxRule(Tok.type, r'(?<=\breg(?:_ok)?\[)(?:reg|sreg|vreg|mem|io)\b'),
    SyntaxRule(Tok.constant, r'(?<=\breg(?:_ok)?\[[^\]\n]*)\b(?:ro|wo|rw)\b'),
    // the fields and the registers of a type: 5: ro can_send
    SyntaxRule(Tok.constant, r'(?<=^\s*(?:0x[0-9a-fA-F]+|\d+(?:\.\.=?\d+)?):\s*)(?:ro|wo|rw|w1c)(?=\s+\w)|(?<=[{,]\s*(?:0x[0-9a-fA-F]+|\d+(?:\.\.=?\d+)?):\s*)(?:ro|wo|rw|w1c)(?=\s+\w)|(?<=\]\s)step(?=\s+\d)'),
    SyntaxRule(Tok.keyword, r'\benum(?=\s*[\[{])'),
    SyntaxRule(Tok.special, r'\breg(?:_ok)?(?=\[|\s*\{)|\b(?:syscall|asm|set_symbol|atomic|volatile|panic|nopanic|thread)!'),
    // the order of an atomic!: atomic! add(p, 1, .monotonic)
    SyntaxRule(
      Tok.constant,
      r'(?<=[\s,(])\.(?:monotonic|acquire|release|acq_rel|seq_cst)\b',
    ),
    SyntaxRule(
      Tok.directive,
      r'(?:\.\.)?@_?[A-Za-z]\w*|(?<!\w)[$#][A-Za-z_]\w*',
    ),
    SyntaxRule(
      Tok.control,
      r'\b(?:if|else|switch|case|default|while|for|repeat|break|continue|return|defer|where)\b',
    ),
    SyntaxRule(
      Tok.keyword,
      r'\b(?:fn|let|var|const|mut|using|ns_using|as|concept|extend|namespace|unfold|extern|export|our|self|varargs|dyn|sizeof)\b',
    ),
    SyntaxRule(Tok.constant, r'\b(?:true|false|nullptr|nil)\b'),
    SyntaxRule(
      Tok.type,
      r'\b(?:u?int(?:8|16|32|64|128|256|512|1024|2048)?|float(?:16|32|64|128|256|512|1024)?|half|double|[iu]?byte|[iu]?short|[iu]?word|[iu]?long|char|bool|void|c_strz|string|heap_string|out_buff|error|generic_ptr|fn_ref)\b|\b[A-Z][a-z]\w*\b|\b[A-Z]\b',
    ),
    SyntaxRule(
      Tok.number,
      r'\b(?:0x[0-9A-Fa-f_]+|0b[01_]+|0o[0-7_]+|\d[\d_]*(?:\.\d+)?(?:[eE][+-]?\d+)?)\b',
    ),
    SyntaxRule(
      Tok.function,
      r'\b[A-Za-z_]\w*(?=\s*(?:<[^>\n]*>)?\()|(?<=::)[a-z_]\w*',
    ),
    SyntaxRule(Tok.operator, r':=|->|\.\*|::|\.\.=?|=>|[-+*/%&|^~<>=!?]+'),
    SyntaxRule(Tok.punct, r'[{}()\[\];,.:]'),
  ],
);

final morganaSyntax = LangSyntax(
  label: 'Morgana',
  ext: 'morg',
  accent: carlaPink,
  palette: const {
    Tok.keyword: Color(0xFFFF80AB),
    Tok.control: Color(0xFFCE6BE0),
    Tok.type: Color(0xFF8AD8F0),
    Tok.string: Color(0xFFF6BFD9),
    Tok.number: Color(0xFFFFB86C),
    Tok.directive: Color(0xFFE05CFF),
    Tok.special: Color(0xFFFF4081),
    Tok.function: Color(0xFFFFC1E3),
  },
  rules: const [
    SyntaxRule(Tok.comment, r'#[^\n]*'),
    SyntaxRule(Tok.string, r'\bh(?:[0-9a-fA-F]{2})+\b'),
    SyntaxRule(
      Tok.directive,
      r'::\w+::|@_|(?<=\bbr )\w+|(?<=\b(?:brez|brnz) \w+, )\w+',
    ),
    SyntaxRule(Tok.control, r'\b(?:br|brez|brnz|ret|call|call_indirect)\b'),
    SyntaxRule(
      Tok.special,
      r'\b(?:syscall|asm|atomic|volatile|(?:reg|sreg|vreg|io|mem)_(?:load|store|get|set))\b|\bthread(?= (?:start|end)\b)',
    ),
    SyntaxRule(
      Tok.keyword,
      r'(?<=\batomic )(?:swap|cas|fence|pause)\b|(?<=\bthread )(?:start|end)\b',
    ),
    SyntaxRule(
      Tok.keyword,
      r'(?<=\basm h[0-9a-f]*\b[^\n]*, )(?:in|out|inout|give|clobber)\b',
    ),
    SyntaxRule(
      Tok.constant,
      r'(?<=\batomic \w+ )(?:monotonic|acquire|release|acq_rel|seq_cst)\b',
    ),
    SyntaxRule(Tok.function, r'\b[A-Za-z_]\w*(?=\()|(?<=\bptr_to )\w+'),
    SyntaxRule(
      Tok.keyword,
      r'\b(?:extern|export|unfold|alloc|store|storep|load|deref|move|ptr_to|cast|pack|extract|str|add|sub|mul|[su]div|[su]rem|and|or|xor|shl|shr|sar|eq|ne|[su](?:lt|le|gt|ge)|f(?:add|sub|mul|div|rem|eq|ne|lt|le|gt|ge))\b',
    ),
    SyntaxRule(
      Tok.type,
      r'\b(?:[iu](?:8|16|32|64|128|256|512|1024|2048)|u?int|f(?:16|32|64)|ptr|void)\b',
    ),
    SyntaxRule(Tok.number, r'\b0x[0-9A-Fa-f]+\b|-?\b\d+\b'),
    SyntaxRule(Tok.operator, r'='),
    SyntaxRule(Tok.punct, r'[{}(),:]'),
  ],
);

final runaSyntax = LangSyntax(
  label: 'Runa',
  ext: 'lua',
  accent: runaPurple,
  palette: const {
    Tok.keyword: Color(0xFFB388FF),
    Tok.control: Color(0xFF8C9EFF),
    Tok.type: Color(0xFF80DEEA),
    Tok.string: Color(0xFFD1C4E9),
    Tok.number: Color(0xFFFFCC80),
    Tok.special: Color(0xFFEA80FC),
    Tok.function: Color(0xFFE8DFFF),
    Tok.property: Color(0xFFB3C7FF),
  },
  rules: const [
    SyntaxRule(Tok.comment, r'--\[\[[\s\S]*?\]\]|--[^\n]*'),
    SyntaxRule(Tok.string, _dq, hole: r'\\.'),
    SyntaxRule(Tok.string, _sq, hole: r'\\.'),
    SyntaxRule(Tok.keyword, r'\b(?:local|function|end|do|then)\b'),
    SyntaxRule(
      Tok.control,
      r'\b(?:if|else|elseif|for|while|repeat|until|in|return|break|and|or|not)\b',
    ),
    SyntaxRule(Tok.constant, r'\b(?:true|false|nil)\b'),
    SyntaxRule(Tok.type, r'\bprint(?=\()'),
    SyntaxRule(Tok.number, _cNumber),
    SyntaxRule(
      Tok.property,
      r'(?<=\w\.)[A-Za-z_]\w*|\b[A-Za-z_]\w*(?= = [^\n]*[,}])',
    ),
    SyntaxRule(Tok.function, r'\b[A-Za-z_]\w*(?=\s*\()'),
    SyntaxRule(Tok.operator, r'==|~=|<=|>=|\.\.\.?|//|[-+*/%^#<>=]'),
    SyntaxRule(Tok.punct, r'[{}()\[\];,.:]'),
  ],
);

final evaSyntax = LangSyntax(
  label: 'Eva',
  ext: 'eva',
  accent: evaOrange,
  palette: const {
    Tok.type: Color(0xFFFFE082),
    Tok.string: Color(0xFFFFE3C2),
    Tok.number: Color(0xFFFF7043),
    Tok.directive: Color(0xFFFF9800),
    Tok.special: Color(0xFFFFB300),
    Tok.function: Color(0xFFFFD180),
    Tok.property: Color(0xFFFFAB7A),
  },
  rules: const [
    // strings first: an apostrophe inside them isn't a comment
    SyntaxRule(Tok.string, _dq, hole: r'\{\}'),
    SyntaxRule(Tok.comment, r"'[^\n]*"),
    SyntaxRule(Tok.directive, r'@[A-Za-z_]\w*'),
    SyntaxRule(Tok.property, r'\b[A-Za-z_]\w*(?=\s*:)'),
    SyntaxRule(Tok.constant, r'\b(?:true|false|nil)\b'),
    SyntaxRule(Tok.number, r'-?\b\d+(?:\.\d+)?(?:[eE][+-]?\d+)?\b'),
    SyntaxRule(
      Tok.special,
      r'\b(?:env|ref|if|else|coalesce|important|clamp|format|upper|lower|trim|startswith|endswith|contains|keys|values|entries|merge|deepmerge|absolute|basename|extname|debug)(?=\()',
    ),
    SyntaxRule(Tok.type, r'(?<=\bref\()\w+'),
    SyntaxRule(Tok.function, r'\b[A-Za-z_]\w*(?=\()'),
    SyntaxRule(Tok.punct, r'[\[\]{}(),:]'),
  ],
);

final sakeSyntax = LangSyntax(
  label: 'Sake',
  ext: 'Sake',
  accent: sakeRed,
  palette: const {
    Tok.keyword: Color(0xFFFF5252),
    Tok.control: Color(0xFFFF8A80),
    Tok.type: Color(0xFFFFCC80),
    Tok.string: Color(0xFFFFCDD2),
    Tok.number: Color(0xFFFFB86C),
    Tok.special: Color(0xFFFFD54F),
    Tok.note: Color(0xFFD7CCC8),
    Tok.property: Color(0xFFFFAB91),
  },
  rules: const [
    SyntaxRule(Tok.comment, r'//[^\n]*'),
    SyntaxRule(Tok.string, _dq, hole: r'\{[^}\n]+\}|\\.'),
    SyntaxRule(Tok.note, r'`[^`]*`', hole: r'\{[^}\n]+\}'), // the shell
    SyntaxRule(Tok.special, r'\$\w+'),
    SyntaxRule(Tok.type, r'\b\w+(?:::\w+)+\b|(?<=\barchitecture )\w+'),
    SyntaxRule(
      Tok.keyword,
      r'\b(?:rule|runner|architecture|dependencies|override|amends)\b',
    ),
    SyntaxRule(Tok.control, r'\b(?:when|and|or|die|log)\b|-(?:eq|ne)\b'),
    SyntaxRule(Tok.property, r'\b[\w-]+(?=\s*=>)'),
    SyntaxRule(Tok.number, r'\b\d+\b'),
    SyntaxRule(Tok.operator, r'=>'),
    SyntaxRule(Tok.punct, r'[{}()\[\],;]'),
  ],
);

LangSyntax _plain(String label, String ext) => LangSyntax(
  label: label,
  ext: ext,
  accent: const Color(0xFF9A9AA8),
  palette: const {},
  rules: const [SyntaxRule(Tok.punct, r'(?!)')], // never matches
);

final plainSyntax = _plain('Text', 'txt');

/// What an example prints.
final outputSyntax = _plain('Output', 'txt');

final shellSyntax = LangSyntax(
  label: 'Shell',
  ext: 'sh',
  accent: const Color(0xFF26A69A),
  palette: const {
    Tok.keyword: Color(0xFF80CBC4),
    Tok.string: Color(0xFFA5D6A7),
    Tok.number: Color(0xFFFFCC80),
    Tok.special: Color(0xFFCE93D8), // variables
    Tok.function: Color(0xFFB2F0E6), // commands
    Tok.property: Color(0xFF90CAF9), // flags
  },
  rules: const [
    SyntaxRule(Tok.comment, r'(?<=^|\s)#[^\n]*'),
    SyntaxRule(Tok.string, _dq),
    SyntaxRule(Tok.string, _sq),
    SyntaxRule(
      Tok.keyword,
      r'\b(?:if|then|else|fi|for|do|done|while|case|esac|export|cd|echo|sudo|source)\b',
    ),
    SyntaxRule(
      Tok.function,
      r'(?:^[ \t]*|(?<=&& )|(?<=\| )|(?<=\|\| )|(?<=; ))[A-Za-z./][\w./-]*',
    ),
    SyntaxRule(Tok.special, r'\$\{?\w+\}?'),
    SyntaxRule(Tok.property, r'(?<=\s)--?[A-Za-z][\w-]*'),
    SyntaxRule(Tok.number, r'\b\d+\b'),
    SyntaxRule(Tok.operator, r'[|&;<>=]+|\\$'),
    SyntaxRule(Tok.punct, r'[{}()\[\]]'),
  ],
);

final jsonSyntax = LangSyntax(
  label: 'JSON',
  ext: 'json',
  accent: const Color(0xFFFFCA28),
  palette: const {
    Tok.property: Color(0xFF90CAF9),
    Tok.string: Color(0xFFA5D6A7),
    Tok.number: Color(0xFFFFCC80),
    Tok.constant: Color(0xFFCE93D8),
  },
  rules: const [
    SyntaxRule(Tok.property, r'"(?:\\.|[^"\\\n])*"(?=\s*:)'),
    SyntaxRule(Tok.string, _dq),
    SyntaxRule(Tok.constant, r'\b(?:true|false|null)\b'),
    SyntaxRule(Tok.number, r'-?\b\d+(?:\.\d+)?(?:[eE][+-]?\d+)?\b'),
    SyntaxRule(Tok.punct, r'[{}\[\],:]'),
  ],
);

LangSyntax _cLike(
  String label,
  String ext,
  String keywords,
  String types,
) => LangSyntax(
  label: label,
  ext: ext,
  accent: const Color(0xFF42A5F5),
  palette: const {
    Tok.keyword: Color(0xFF64B5F6),
    Tok.type: Color(0xFF4DD0E1),
    Tok.string: Color(0xFFA5D6A7),
    Tok.number: Color(0xFFFFCC80),
    Tok.directive: Color(0xFFBA68C8),
    Tok.special: Color(0xFFFFCC80),
    Tok.function: Color(0xFFFFF59D),
  },
  rules: [
    const SyntaxRule(Tok.comment, r'//[^\n]*|/\*[\s\S]*?\*/'),
    const SyntaxRule(Tok.string, r'(?<=#include )<[^>\n]+>'),
    const SyntaxRule(Tok.string, _dq, hole: r'\\.|%(?:z?[usdg]|ld)'),
    const SyntaxRule(Tok.string, _sq),
    const SyntaxRule(Tok.directive, r'^[ \t]*#[ \t]*\w+'),
    SyntaxRule(Tok.keyword, '\\b(?:$keywords)\\b'),
    const SyntaxRule(Tok.constant, r'\b(?:true|false|NULL|nullptr)\b'),
    SyntaxRule(
      Tok.type,
      '\\b(?:int|char|void|long|short|unsigned|signed|float|double|bool|$types)\\b',
    ),
    const SyntaxRule(Tok.number, _cNumber),
    const SyntaxRule(Tok.function, r'\b[A-Za-z_]\w*(?=\s*(?:<[^>\n]*>)?\()'),
    const SyntaxRule(Tok.operator, r'[-+*/%&|^~<>=!?:]+'),
    const SyntaxRule(Tok.punct, r'[{}()\[\];,.]'),
  ],
);

const _cKeywords =
    r'if|else|for|while|do|switch|case|break|continue|return|struct|enum|union|typedef|static|const|extern|sizeof';
const _cTypes = r'size_t|u?int\d+_t|Runa|RunaValueFFI|EvaParser|EvaValue';

final cSyntax = _cLike('C', 'c', _cKeywords, _cTypes);
final cppSyntax = _cLike(
  'C++',
  'cpp',
  '$_cKeywords|auto|class|namespace|template|typename|using|new|delete|throw|try|catch',
  '$_cTypes|std|string|eva|list|map',
);

/// Maps the tag after ``` to a highlighter.
LangSyntax langForTag(String tag) => switch (tag.toLowerCase()) {
  'carla' || 'crl' => carlaSyntax,
  'morgana' || 'morg' || 'ir' => morganaSyntax,
  'lua' || 'runa' => runaSyntax,
  'eva' => evaSyntax,
  'sake' => sakeSyntax,
  'shell' || 'sh' || 'bash' || 'zsh' || 'console' => shellSyntax,
  'json' => jsonSyntax,
  'c' || 'h' => cSyntax,
  'cpp' || 'c++' || 'hpp' => cppSyntax,
  'output' => outputSyntax,
  _ => plainSyntax,
};
