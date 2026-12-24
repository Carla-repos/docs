import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'base_widgets.dart';
import 'code_view.dart';
import 'docs_page.dart' show openDocs;
import 'docs_text.dart';
import 'home_examples.dart' show heroExample;
import 'links.dart';
import 'site_widgets.dart';
import 'theme.dart';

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
          fontSize: wide ? 112 : 76,
          fontWeight: FontWeight.bold,
        ),
        CTitle(
          text: 'A systems language that hides nothing from you.',
          color: Colors.white,
          fontSize: wide ? 38 : 28,
          fontWeight: FontWeight.bold,
        ),
        const SizedBox(height: 14),
        const CDescription(
          text:
              'Low level when you want it, comfortable when you need it. With '
              'its own backend, no libc and no LLVM in the way.',
        ),
        const SizedBox(height: 28),
        Wrap(
          spacing: 14,
          runSpacing: 14,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            const DownloadButton(),
            DocsButton(
              label: 'Get started',
              color: carlaPink,
              onTap: () =>
                  openDocs(context, 'carla', entryId: 'getting-started'),
            ),
          ],
        ),
        const SizedBox(height: 14),
        const CDescription(text: 'Version $version', size: 13),
      ],
    );
    final code = CodeView.of(heroExample);
    return PageSection(
      glow: carlaPurple,
      glowAlign: Alignment.topRight,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (wide)
            Row(
              children: [
                Expanded(flex: 6, child: intro),
                const SizedBox(width: 48),
                Expanded(flex: 6, child: code),
              ],
            )
          else ...[
            intro,
            const SizedBox(height: 32),
            code,
          ],
          SizedBox(height: wide ? 56 : 32),
          const _Facts(),
        ],
      ),
    );
  }
}

class _Facts extends StatelessWidget {
  const _Facts();

  static const _facts = [
    ('14 KiB', 'a static hello world'),
    ('2048 bits', 'in an ordinary integer'),
    ('0', 'libraries to link'),
    ('2 KiB', 'of RAM in its smallest target'),
  ];

  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    return LayoutBuilder(
      builder: (_, box) => Wrap(
        runSpacing: 22,
        children: [
          for (final (value, text) in _facts)
            SizedBox(
              width: box.maxWidth / (wide ? 4 : 2) - .01,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    value,
                    style: GoogleFonts.josefinSans(
                      color: Colors.white,
                      fontSize: wide ? 34 : 26,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: CDescription(text: text, size: 14),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Everything about one project: what it is, why it is worth it, examples and
/// docs.
class ProjectSection extends StatelessWidget {
  final String role;
  final String name;
  final String tagline;
  final String description;

  /// What it is good for: a title and a sentence.
  final List<(String, String)> advantages;

  /// An honest warning, shown after the advantages.
  final String? caution;
  final List<CodeExample> examples;
  final String? logo; // assets/brand/<logo>.webp
  final String repo;
  final Color color;
  final Color? color2;
  final bool reversed;
  final Widget? extra;
  final List<DocsLink> docs;

  const ProjectSection({
    super.key,
    required this.role,
    required this.name,
    required this.tagline,
    required this.description,
    required this.advantages,
    required this.examples,
    required this.repo,
    required this.color,
    this.color2,
    this.logo,
    this.caution,
    this.reversed = false,
    this.extra,
    this.docs = const [],
  });

  Color get _accent => color2 ?? color;

  Widget _advantage(String title, String text) => Container(
    padding: const EdgeInsets.only(top: 14, bottom: 8),
    decoration: BoxDecoration(
      border: Border(top: BorderSide(color: _accent.withValues(alpha: .35))),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title,
          style: GoogleFonts.josefinSans(
            color: Colors.white,
            fontSize: 21,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        DocText(text: text, accent: _accent, size: 15),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RoleTag(label: role, color: _accent),
        const SizedBox(height: 16),
        CTitle(
          text: name,
          color: color,
          color2: color2,
          fontSize: wide ? 72 : 54,
          fontWeight: FontWeight.bold,
        ),
        CTitle(
          text: tagline,
          color: Colors.white,
          fontSize: wide ? 30 : 25,
          fontWeight: FontWeight.bold,
        ),
        const SizedBox(height: 14),
        CDescription(text: description, size: 17),
        const SizedBox(height: 22),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final d in docs)
              DocsButton(
                label: d.label,
                color: _accent,
                onTap: () => openDocs(context, d.bookId, entryId: d.entryId),
              ),
            TextButton.icon(
              onPressed: () => openUrl('https://$repo'),
              style: TextButton.styleFrom(
                foregroundColor: mutedColor,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 14,
                ),
              ),
              icon: const Icon(Icons.code, size: 18),
              label: Text(repo, style: GoogleFonts.jetBrainsMono(fontSize: 13)),
            ),
          ],
        ),
      ],
    );
    final picture = logo == null
        ? null
        : Image.asset(
            'assets/brand/$logo.webp',
            height: wide ? 270 : 130,
            fit: BoxFit.contain,
            semanticLabel: 'Logo of $name',
          );
    return PageSection(
      glow: color,
      glowAlign: reversed ? Alignment.topRight : Alignment.topLeft,
      topBorder: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (picture == null)
            text
          else if (wide)
            Row(
              children: [
                if (reversed) ...[
                  Expanded(flex: 4, child: picture),
                  const SizedBox(width: 40),
                ],
                Expanded(flex: 8, child: text),
                if (!reversed) ...[
                  const SizedBox(width: 40),
                  Expanded(flex: 4, child: picture),
                ],
              ],
            )
          else ...[
            Align(alignment: Alignment.centerLeft, child: picture),
            const SizedBox(height: 20),
            text,
          ],
          SizedBox(height: wide ? 48 : 32),
          LayoutBuilder(
            builder: (_, box) => Wrap(
              spacing: 40,
              children: [
                for (final (title, text) in advantages)
                  SizedBox(
                    width: wide ? (box.maxWidth - 40) / 2 - .01 : box.maxWidth,
                    child: _advantage(title, text),
                  ),
              ],
            ),
          ),
          if (caution != null)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 2, right: 10),
                  child: Icon(Icons.info_outline, size: 18, color: _accent),
                ),
                Expanded(
                  child: DocText(text: caution!, accent: _accent, size: 14),
                ),
              ],
            ),
          SizedBox(height: wide ? 48 : 32),
          CodeExamples(examples: examples, accent: _accent),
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
          "The precompiler. It joins the files of your project and expands the "
          "macros before the compiler sees them, so @for can write the same "
          "method for ten types and you write it once.",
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
      children: [
        for (final d in ['@import', '@define', '@for', '@match', '@embed'])
          _chip(d),
      ],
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
