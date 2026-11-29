import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'docs_content.dart';
import 'docs_page.dart';
import 'home_page.dart';
import 'links.dart';

const discordBlurple = Color(0xFF5865F2);

class DocsLink {
  final String label;
  final String bookId;
  const DocsLink(this.label, this.bookId);
}

class DocsButton extends StatelessWidget {
  final String label;
  final Color color;
  final VoidCallback onTap;
  const DocsButton({
    super.key,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: color.withValues(alpha: .7)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: GoogleFonts.poppins(
                  color: color,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: 8),
              Icon(Icons.arrow_forward_rounded, size: 16, color: color),
            ],
          ),
        ),
      ),
    );
  }
}

class DownloadButton extends StatelessWidget {
  final bool compact;
  const DownloadButton({super.key, this.compact = false});

  void _tap(BuildContext context) {
    if (downloadUrl.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Downloads are not available yet.')),
      );
    } else {
      openUrl(downloadUrl);
    }
  }

  @override
  Widget build(BuildContext context) {
    final label = Text(
      'Download',
      style: GoogleFonts.josefinSans(
        color: Colors.white,
        fontSize: compact ? 16 : 18,
        fontWeight: FontWeight.w600,
      ),
    );
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _tap(context),
        child: Container(
          width: compact ? null : double.infinity,
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 18 : 12,
            vertical: compact ? 8 : 8,
          ),
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [carlaPurple, carlaPink],
            ),
          ),
          child: compact ? label : Center(child: label),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Fixed header
// ─────────────────────────────────────────────────────────────
class SiteHeader extends StatelessWidget {
  final VoidCallback onHome;
  final VoidCallback onEcosystem;
  final VoidCallback onCommunity;

  const SiteHeader({
    super.key,
    required this.onHome,
    required this.onEcosystem,
    required this.onCommunity,
  });

  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          height: 68,
          padding: EdgeInsets.symmetric(horizontal: wide ? 56 : 16),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: .6),
            border: Border(
              bottom: BorderSide(color: Colors.white.withValues(alpha: .08)),
            ),
          ),
          child: Row(
            children: [
              InkWell(
                onTap: onHome,
                child: const CTitle(
                  text: 'Carla',
                  color: carlaPurple,
                  color2: carlaPink,
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Spacer(),
              if (wide) ...[
                _NavLink(label: 'Ecosystem', onTap: onEcosystem),
                _NavLink(label: 'Community', onTap: onCommunity),
              ],
              const _DocsMenu(),
              const SizedBox(width: 12),
              const DownloadButton(compact: true),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavLink extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _NavLink({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: onTap,
    style: TextButton.styleFrom(foregroundColor: softWhite),
    child: Text(label, style: GoogleFonts.poppins(fontSize: 14)),
  );
}

class _DocsMenu extends StatelessWidget {
  const _DocsMenu();

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      tooltip: '',
      color: const Color(0xFF111114),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.white.withValues(alpha: .1)),
      ),
      onSelected: (id) => openDocs(context, id),
      itemBuilder: (_) => [
        for (final b in allBooks)
          PopupMenuItem<String>(
            value: b.id,
            child: Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: b.color2 ?? b.color,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  b.name,
                  style: GoogleFonts.poppins(color: softWhite, fontSize: 14),
                ),
              ],
            ),
          ),
      ],
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Docs',
              style: GoogleFonts.poppins(color: softWhite, fontSize: 14),
            ),
            const Icon(Icons.keyboard_arrow_down, size: 18, color: softWhite),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Discord card (same vibe as NornCard)
// ─────────────────────────────────────────────────────────────
class DiscordCard extends StatelessWidget {
  const DiscordCard({super.key});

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
        const RoleTag(label: 'Community', color: Colors.white),
        const SizedBox(height: 14),
        CTitle(
          text: 'Join our Discord',
          color: Colors.white,
          fontSize: 44,
          fontWeight: FontWeight.bold,
        ),
        const SizedBox(height: 8),
        Text(
          "This is where I share what's new in the language: project status, "
          "updates on related projects, the open-source community and more. "
          "Come follow the ecosystem, ask questions and help shape it.",
          style: GoogleFonts.poppins(
            color: Colors.white,
            fontSize: 16,
            height: 1.5,
          ),
        ),
        const SizedBox(height: 20),
        Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () => openUrl(discordInvite),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Join the server',
                    style: GoogleFonts.poppins(
                      color: discordBlurple,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(
                    Icons.arrow_outward_rounded,
                    size: 18,
                    color: discordBlurple,
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        SelectableText(
          'discord.gg/Vwm9EWJpqV',
          style: GoogleFonts.jetBrainsMono(fontSize: 13, color: Colors.white70),
        ),
      ],
    );

    final chips = SizedBox(
      width: 300,
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          _chip('language news'),
          _chip('project status'),
          _chip('related projects'),
          _chip('open source'),
          _chip('questions & help'),
        ],
      ),
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: discordBlurple,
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
