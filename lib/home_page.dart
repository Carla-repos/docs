import 'package:docs/docs_syntax.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import 'docs_page.dart';
import 'site_widgets.dart';

var version = "Alpha-26.0";

// ─────────────────────────────────────────────────────────────
// Brand colors
// ─────────────────────────────────────────────────────────────
const carlaPurple = Color(0xFF9C27B0);
const carlaPink = Colors.pinkAccent; // Morgana's second color
const nornWhite = Color(0xFFF5F5F5);
const runaPurple = Color(0xFF7E57C2);
const evaOrange = Color(0xFFFF9800);
const sakeRed = Color(0xFFE53935);

const softWhite = Color(0xffcfcfcf);
const mutedColor = Color.fromARGB(255, 114, 114, 114);

// ─────────────────────────────────────────────────────────────
// Base widgets
// ─────────────────────────────────────────────────────────────
class CTitle extends StatelessWidget {
  final String text;
  final Color color;
  final Color? color2;
  final double fontSize;
  final FontWeight fontWeight;
  final TextAlign? textAlign;

  const CTitle({
    super.key,
    required this.text,
    required this.color,
    this.color2,
    this.fontSize = 36,
    this.fontWeight = FontWeight.w600,
    this.textAlign,
  });

  @override
  Widget build(BuildContext context) {
    final style = GoogleFonts.josefinSans(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: Colors.white,
    );

    if (color2 == null) {
      return Text(
        text,
        textAlign: textAlign,
        style: style.copyWith(color: color),
      );
    }

    return ShaderMask(
      blendMode: BlendMode.srcIn,
      shaderCallback: (bounds) {
        return LinearGradient(colors: [color, color2!]).createShader(bounds);
      },
      child: Text(text, textAlign: textAlign, style: style),
    );
  }
}

class CDescription extends StatelessWidget {
  final String text;
  final double? size; // was `int?` + `as double`, which throws on the VM
  final Color? color;
  const CDescription({super.key, required this.text, this.size, this.color});

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: GoogleFonts.poppins(
        color: color ?? mutedColor,
        fontSize: size ?? 18,
        fontWeight: FontWeight.w500,
        height: 1.5,
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Layout helpers
// ─────────────────────────────────────────────────────────────
bool isWide(BuildContext context) => MediaQuery.sizeOf(context).width >= 900;

EdgeInsets pagePadding(BuildContext context) {
  final w = MediaQuery.sizeOf(context).width;
  final horizontal = w >= 1300 ? 80.0 : (w >= 900 ? 56.0 : 24.0);
  final vertical = w >= 900 ? 96.0 : 56.0;
  return EdgeInsets.symmetric(horizontal: horizontal, vertical: vertical);
}

class PageSection extends StatelessWidget {
  final Widget child;
  final Color? glow;
  final Alignment glowAlign;
  final bool topBorder;

  const PageSection({
    super.key,
    required this.child,
    this.glow,
    this.glowAlign = Alignment.topLeft,
    this.topBorder = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        border: topBorder
            ? Border(
                top: BorderSide(color: Colors.white.withValues(alpha: .08)),
              )
            : null,
        gradient: glow == null
            ? null
            : RadialGradient(
                center: glowAlign,
                radius: 1.1,
                colors: [glow!.withValues(alpha: .14), Colors.transparent],
              ),
      ),
      padding: pagePadding(context),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1200),
          child: child,
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Code view + "Code examples" component
// ─────────────────────────────────────────────────────────────
class CodeExample {
  final LangSyntax lang;
  final String title;
  final String code;
  final String? fileName;
  final String? note;

  const CodeExample({
    required this.lang,
    required this.title,
    required this.code,
    this.fileName,
    this.note,
  });
}

class CodeView extends StatefulWidget {
  final String code;
  final LangSyntax lang;
  final String? fileName;

  const CodeView({
    super.key,
    required this.code,
    required this.lang,
    this.fileName,
  });

  @override
  State<CodeView> createState() => _CodeViewState();
}

class _CodeViewState extends State<CodeView> {
  bool _copied = false;

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: widget.code));
    if (!mounted) return;
    setState(() => _copied = true);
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
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: const Color(0xFF0A0A0C),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accent.withValues(alpha: .4)),
        boxShadow: [
          BoxShadow(color: accent.withValues(alpha: .14), blurRadius: 40),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(16, 6, 8, 6),
            color: accent.withValues(alpha: .1),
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
                    foregroundColor: _copied ? accent : const Color(0xFF9A9AA8),
                  ),
                  icon: Icon(
                    _copied ? Icons.check : Icons.copy_rounded,
                    size: 16,
                  ),
                  label: Text(
                    _copied ? 'Copied' : 'Copy',
                    style: GoogleFonts.poppins(fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(18),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    List.generate(lines.length, (i) => '${i + 1}').join('\n'),
                    textAlign: TextAlign.right,
                    style: mono.copyWith(color: const Color(0xFF4A4A55)),
                  ),
                  const SizedBox(width: 18),
                  SelectableText.rich(
                    TextSpan(
                      style: mono,
                      children: widget.lang.highlight(widget.code),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  final String label;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  const _Pill({
    required this.label,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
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
      ),
    );
  }
}

/// Pick a language, pick an example, read highlighted code.
/// Add examples in [codeExamples] at the bottom of this file.
class CodeExamples extends StatefulWidget {
  final List<CodeExample> examples;
  const CodeExamples({super.key, required this.examples});

  @override
  State<CodeExamples> createState() => _CodeExamplesState();
}

class _CodeExamplesState extends State<CodeExamples> {
  late final List<LangSyntax> _langs;
  late LangSyntax _lang;
  int _index = 0;

  @override
  void initState() {
    super.initState();
    _langs = <LangSyntax>[];
    for (final e in widget.examples) {
      if (!_langs.contains(e.lang)) _langs.add(e.lang);
    }
    _lang = _langs.first;
  }

  @override
  Widget build(BuildContext context) {
    final current = widget.examples.where((e) => e.lang == _lang).toList();
    final example = current[_index.clamp(0, current.length - 1)];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final l in _langs)
              _Pill(
                label: l.label,
                color: l.accent == carlaPurple && l == morganaSyntax
                    ? carlaPink
                    : l.accent,
                selected: l == _lang,
                onTap: () => setState(() {
                  _lang = l;
                  _index = 0;
                }),
              ),
          ],
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var i = 0; i < current.length; i++)
              _Pill(
                label: current[i].title,
                color: _lang.accent,
                selected: i == _index,
                onTap: () => setState(() => _index = i),
              ),
          ],
        ),
        const SizedBox(height: 18),
        if (example.note != null) ...[
          CDescription(text: example.note!, size: 14),
          const SizedBox(height: 12),
        ],
        CodeView(
          key: ValueKey(example),
          code: example.code,
          lang: example.lang,
          fileName: example.fileName,
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Project sections
// ─────────────────────────────────────────────────────────────
class RoleTag extends StatelessWidget {
  final String label;
  final Color color;
  const RoleTag({super.key, required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        border: Border.all(color: color.withValues(alpha: .6)),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: GoogleFonts.poppins(
          color: color,
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

class _PointRow extends StatelessWidget {
  final String text;
  final Color color;
  const _PointRow({required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 6,
            height: 6,
            margin: const EdgeInsets.only(top: 9),
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: GoogleFonts.poppins(
                color: const Color(0xFFB4B4B4),
                fontSize: 15,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RepoPill extends StatelessWidget {
  final String repo;
  final Color color;
  const _RepoPill({required this.repo, required this.color});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.code, size: 18, color: color),
        const SizedBox(width: 8),
        SelectableText(
          repo,
          style: GoogleFonts.jetBrainsMono(fontSize: 13, color: mutedColor),
        ),
      ],
    );
  }
}

class ProjectSection extends StatelessWidget {
  final String role;
  final String name;
  final String tagline;
  final String description;
  final List<String> points;
  final String repo;
  final Color color;
  final Color? color2;
  final CodeExample example;
  final bool reversed;
  final Widget? extra;
  final Alignment glowAlign;
  final List<DocsLink> docs;

  const ProjectSection({
    super.key,
    required this.role,
    required this.name,
    required this.tagline,
    required this.description,
    required this.points,
    required this.repo,
    required this.color,
    required this.example,
    this.color2,
    this.reversed = false,
    this.extra,
    this.glowAlign = Alignment.topLeft,
    this.docs = const [],
  });

  @override
  Widget build(BuildContext context) {
    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RoleTag(label: role, color: color2 ?? color),
        const SizedBox(height: 16),
        CTitle(
          text: name,
          color: color,
          color2: color2,
          fontSize: 54,
          fontWeight: FontWeight.bold,
        ),
        CTitle(
          text: tagline,
          color: softWhite,
          fontSize: 26,
          fontWeight: FontWeight.bold,
        ),
        const SizedBox(height: 16),
        CDescription(text: description, size: 17),
        const SizedBox(height: 24),
        for (final p in points) _PointRow(text: p, color: color2 ?? color),
        const SizedBox(height: 14),
        _RepoPill(repo: repo, color: color2 ?? color),
        if (docs.isNotEmpty) ...[
          const SizedBox(height: 22),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final d in docs)
                DocsButton(
                  label: d.label,
                  color: color2 ?? color,
                  onTap: () => openDocs(context, d.bookId),
                ),
            ],
          ),
        ],
      ],
    );

    final aside = CodeView(
      code: example.code,
      lang: example.lang,
      fileName: example.fileName,
    );

    final wide = isWide(context);
    final body = wide
        ? Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: reversed
                ? [
                    Expanded(flex: 6, child: aside),
                    const SizedBox(width: 56),
                    Expanded(flex: 5, child: text),
                  ]
                : [
                    Expanded(flex: 5, child: text),
                    const SizedBox(width: 56),
                    Expanded(flex: 6, child: aside),
                  ],
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [text, const SizedBox(height: 32), aside],
          );

    return PageSection(
      glow: color,
      glowAlign: glowAlign,
      topBorder: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          body,
          if (extra != null) ...[const SizedBox(height: 48), extra!],
        ],
      ),
    );
  }
}

/// Norn is white and is shown together with Carla.
class NornCard extends StatelessWidget {
  const NornCard({super.key});

  Widget _chip(String t) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    decoration: BoxDecoration(
      color: Colors.black,
      borderRadius: BorderRadius.circular(8),
    ),
    child: Text(
      t,
      style: GoogleFonts.jetBrainsMono(color: Colors.white, fontSize: 13),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final info = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const RoleTag(
          label: 'Precompiler, ships with Carla',
          color: Colors.black87,
        ),
        const SizedBox(height: 14),
        CTitle(
          text: 'Norn',
          color: Colors.black,
          fontSize: 44,
          fontWeight: FontWeight.bold,
        ),
        const SizedBox(height: 8),
        Text(
          "Carla's default precompiler. Directives that are not runtime "
          "features, like @import and @outside, are processed by Norn before "
          "code generation, so the compiler only sees resolved source.",
          style: GoogleFonts.poppins(
            color: Colors.black87,
            fontSize: 16,
            height: 1.5,
          ),
        ),
        const SizedBox(height: 10),
        SelectableText(
          'github.com/devlucasfs/norn',
          style: GoogleFonts.jetBrainsMono(fontSize: 13, color: Colors.black54),
        ),
      ],
    );

    final chips = Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [_chip('@import'), _chip('@outside'), _chip('..@import')],
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: nornWhite,
        borderRadius: BorderRadius.circular(16),
      ),
      child: isWide(context)
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(child: info),
                const SizedBox(width: 40),
                chips,
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [info, const SizedBox(height: 20), chips],
            ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Hero + ecosystem overview
// ─────────────────────────────────────────────────────────────
class HeroSection extends StatelessWidget {
  const HeroSection({super.key});

  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);

    final intro = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CTitle(
          text: 'Carla',
          color: carlaPurple,
          color2: carlaPink,
          fontSize: 54,
          fontWeight: FontWeight.bold,
        ),
        CTitle(
          text: 'Carla programming language & Ecosystem',
          color: softWhite,
          fontSize: 29,
          fontWeight: FontWeight.bold,
        ),
        const SizedBox(height: 8),
        const CDescription(
          text:
              "A complete, embeddable, multi-paradigm systems programming language with extensible code generation",
        ),
      ],
    );

    final download = SizedBox(
      width: wide ? 367 : double.infinity,
      child: Column(
        spacing: 10,
        children: [
          const DownloadButton(),
          CDescription(text: "Version $version", size: 14),
        ],
      ),
    );

    return PageSection(
      glow: carlaPurple,
      glowAlign: Alignment.topRight,
      child: wide
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(flex: 5, child: intro),
                const SizedBox(width: 48),
                download,
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [intro, const SizedBox(height: 32), download],
            ),
    );
  }
}

class _EcoChip extends StatelessWidget {
  final String name;
  final String role;
  final Color color;
  const _EcoChip({required this.name, required this.role, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: .6)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 10),
          Text(
            name,
            style: GoogleFonts.josefinSans(
              color: color,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(width: 10),
          Text(
            role,
            style: GoogleFonts.poppins(color: mutedColor, fontSize: 13),
          ),
        ],
      ),
    );
  }
}

class EcosystemSection extends StatelessWidget {
  const EcosystemSection({super.key});

  @override
  Widget build(BuildContext context) {
    return PageSection(
      topBorder: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CTitle(text: 'The ecosystem', color: softWhite, fontSize: 36),
          const SizedBox(height: 8),
          const CDescription(
            text:
                "Carla is the language. Around it sit a backend, a compile-time runtime, a configuration language, a build language and a precompiler.",
          ),
          const SizedBox(height: 28),
          const Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _EcoChip(name: 'Carla', role: 'language', color: carlaPurple),
              _EcoChip(name: 'Norn', role: 'precompiler', color: nornWhite),
              _EcoChip(name: 'Morgana', role: 'backend', color: carlaPink),
              _EcoChip(
                name: 'Runa',
                role: 'compile-time runtime',
                color: runaPurple,
              ),
              _EcoChip(name: 'Eva', role: 'configuration', color: evaOrange),
              _EcoChip(name: 'Sake', role: 'build language', color: sakeRed),
            ],
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Page
// ─────────────────────────────────────────────────────────────
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _scroll = ScrollController();
  final _ecoKey = GlobalKey();
  final _communityKey = GlobalKey();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _toTop() => _scroll.animateTo(
    0,
    duration: const Duration(milliseconds: 500),
    curve: Curves.easeOutCubic,
  );

  void _to(GlobalKey k) {
    final c = k.currentContext;
    if (c != null) {
      Scrollable.ensureVisible(
        c,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          SingleChildScrollView(
            controller: _scroll,
            child: Column(
              children: [
                const SizedBox(height: 68), // room for the fixed header
                const HeroSection(),
                KeyedSubtree(key: _ecoKey, child: const EcosystemSection()),
                ProjectSection(
                  role: 'Language',
                  name: 'Carla',
                  tagline: 'Explicit by design',
                  description:
                      "A complete, embeddable, multi-paradigm systems language. It pairs low-level control with deliberate syntax and a lightweight abstraction model, and it is built to be integrated into other systems without losing its identity.",
                  points: const [
                    "Tuples instead of structs, with behavior attached through extend.",
                    "One keyword, one meaning.",
                    "Procedural, object-oriented and data-oriented styles, alone or combined.",
                    "constexpr selects target-specific code at compile time.",
                    "No runtime global variables: state belongs to an instance.",
                  ],
                  repo: 'github.com/devlucasfs/carla',
                  color: carlaPurple,
                  example: exCarlaPrintUntil,
                  extra: const NornCard(),
                  docs: const [
                    DocsLink('View docs', 'carla'),
                    DocsLink('Stdlib docs', 'stdlib'),
                  ],
                ),
                ProjectSection(
                  role: 'Backend',
                  name: 'Morgana',
                  tagline: 'Code generation without LLVM',
                  description:
                      "Carla's machine-code generation backend. It turns the compiler's target-specific representation into machine-level output, so Carla keeps control of how programs are lowered instead of depending on LLVM or QBE.",
                  points: const [
                    "Target-specific code generation for each architecture.",
                    "New architectures and instruction sets plug in without redesigning the compiler.",
                    "Open to community contributions to code generation.",
                  ],
                  repo: 'github.com/devlucasfs/morgana',
                  color: carlaPurple,
                  color2: carlaPink,
                  example: exMorgana,
                  reversed: true,
                  glowAlign: Alignment.topRight,
                  docs: const [DocsLink('View docs', 'morgana')],
                ),
                ProjectSection(
                  role: 'Compile-time runtime',
                  name: 'Runa',
                  tagline: 'Lua at compile time',
                  description:
                      "A Lua-based runtime that manages project-level compile-time definitions. Carla can inspect, read, modify and generate them, so language behavior is configured by the workspace instead of being hardcoded in the compiler.",
                  points: const [
                    "Definitions are scoped to the project, never global runtime state.",
                    "Powers conditions such as constexpr(runa: ...).",
                    "Each workspace keeps its own core/constexpr.lua.",
                  ],
                  repo: 'github.com/devlucasfs/runa',
                  color: runaPurple,
                  example: exRuna,
                ),
                ProjectSection(
                  role: 'Configuration',
                  name: 'Eva',
                  tagline: 'Declarative project config',
                  description:
                      "Eva describes structured data with namespaces, nested values, lists and references. Carla reads target.eva to learn the selected architecture, operating system and other target settings.",
                  points: const [
                    "Values resolve at runtime through functions such as env().",
                    "Each workspace describes its own environment instead of changing the language.",
                  ],
                  repo: 'github.com/carla-repos/eva',
                  color: evaOrange,
                  example: exEva,
                  reversed: true,
                  glowAlign: Alignment.topRight,
                  docs: const [DocsLink('View docs', 'eva')],
                ),
                ProjectSection(
                  role: 'Build language',
                  name: 'Sake',
                  tagline: 'Portable builds, one Sake file',
                  description:
                      "Sake is a portable build language. A project's Sake file declares dependencies, runners and conditions, and connects Carla and Morgana to the tools a target needs.",
                  points: const [
                    "Checks that tools like as and ld are installed, per architecture and OS.",
                    "Runners execute shell commands with the project's files.",
                    "Projects can override the default SDK build behavior.",
                  ],
                  repo: 'github.com/devlucasfs/sake',
                  color: sakeRed,
                  example: exSake,
                  docs: const [DocsLink('View docs', 'sake')],
                ),
                PageSection(
                  topBorder: true,
                  glow: carlaPurple,
                  glowAlign: Alignment.bottomLeft,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CTitle(
                        text: 'Code examples',
                        color: carlaPurple,
                        color2: carlaPink,
                        fontSize: 44,
                        fontWeight: FontWeight.bold,
                      ),
                      const SizedBox(height: 8),
                      const CDescription(
                        text:
                            "Pick a language, then an example. Each language has its own highlighting.",
                      ),
                      const SizedBox(height: 28),
                      CodeExamples(examples: codeExamples),
                    ],
                  ),
                ),
                KeyedSubtree(
                  key: _communityKey,
                  child: PageSection(
                    topBorder: true,
                    glow: discordBlurple,
                    glowAlign: Alignment.bottomRight,
                    child: const DiscordCard(),
                  ),
                ),
                PageSection(
                  topBorder: true,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: CDescription(
                      text: "Carla ecosystem, $version",
                      size: 14,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SiteHeader(
              onHome: _toTop,
              onEcosystem: () => _to(_ecoKey),
              onCommunity: () => _to(_communityKey),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Examples. Add yours here: CodeExample(lang:, title:, code:).
// Raw strings (r'''...''') keep $ and \ exactly as written.
// ─────────────────────────────────────────────────────────────
final exCarlaPrintUntil = CodeExample(
  lang: carlaSyntax,
  title: 'Print until % printf implementation',
  fileName: 'std/stdio.crl',
  code:
      r'''
void print_until_mark = fn(string s, ulong* i) {
    if var size, ptr := s; false {}
    let start := i.*;

    while i.* < size && ptr[i.*] != 0 {
        if ptr[i.*] == 37 {
            if ptr[i.* + 1] != 37 : break;
            write(1, ptr + start, i.* - start);
            write(1, ptr + i.*, 1);
            i.* += 2;
            start = i.*;
        } else { i.*++; }
    }

    write(1, ptr + start, i.* - start);
}'''
          .trim(),
);

final exCarlaTuples = CodeExample(
  lang: carlaSyntax,
  title: 'Tuples + extend',
  fileName: 'src/person.crl',
  code:
      r'''
using Person = |int, string|;

extend Person {
    void make = fn(int age, cstr_z name) {
        return age, name.to_string();
    }

    void show_name = fn(self) {
        if var age, name = self.*; false {};
        stdio.println("%", name);
    }
}

@_start
int main = fn() {
    let p := Person.make(14, "Lucas");
    p.show_name();          -- Lucas
    Person.show_name(&p);
}'''
          .trim(),
);

final exCarlaConstexpr = CodeExample(
  lang: carlaSyntax,
  title: 'constexpr',
  fileName: 'src/sys.crl',
  code:
      r'''
int read = fn(int fd, byte* buf, uint size) {
    constexpr(runa: os == Linux and arch == x86_64)
    {
        return syscall! 0x0(fd, buf, size);
    }
}'''
          .trim(),
);

final exCarlaImports = CodeExample(
  lang: carlaSyntax,
  title: 'Imports',
  fileName: 'src/imports.crl',
  code:
      r'''
const opa := @import("stdlib");   -- namespace import: opa.something
..@import("stdlib");              -- direct include, like C #include

@pragma always                    -- first line of a file: allow repeated imports'''
          .trim(),
);

// TODO: replace with real Morgana syntax (illustrative only).
final exMorgana = CodeExample(
  lang: morganaSyntax,
  title: 'IR basics',
  fileName: 'main.morg',
  code:
      r'''
unfold int main();

void _start() {
  main_output = call main();
}

# C:
# int *var = (int*)malloc(sizeof(int));
# *var = 14;
# int val = *var;
# return val;

int main() {
  var = alloc i32
  store var 14
  val = load var
  ret val
}
'''
          .trim(),
);

final exRuna = CodeExample(
  lang: runaSyntax,
  title: 'constexpr.lua',
  fileName: 'core/constexpr.lua',
  code:
      r'''
function fibonacci(n)
    if n <= 1 then
        return n
    end

    local a, b = 0, 1
    for i = 2, n do
        a, b = b, a + b
    end

    return b
end

fibonacci(80)
'''
          .trim(),
);

final exEva = CodeExample(
  lang: evaSyntax,
  title: 'target.eva',
  fileName: 'target.eva',
  code:
      r'''@project
name: "project name"
description: "that is an awesome project"
version: "3.20"

@author
name: "Jane Doe"
contact: {
    phone: "00 999 000000"
    email: "xxx@xxx.com"
}'''
          .trim(),
);

final exSake = CodeExample(
  lang: sakeSyntax,
  title: 'Sake file',
  fileName: 'Sake',
  code:
      r'''
// {@} is the package name
rule package {
    die "{@} is not installed."
}

architecture x86_64

x86_64::linux {
    dependencies {
        as => package
        ld => package
    }

    runner native_bin {
        log "Building Carla project..."
        `as {file} -o {object}`
        `ld {object} -o {elf}`
    }
}'''
          .trim(),
);

final codeExamples = <CodeExample>[
  exCarlaPrintUntil,
  exCarlaTuples,
  exCarlaConstexpr,
  exCarlaImports,
  exMorgana,
  exRuna,
  exEva,
  exSake,
];
