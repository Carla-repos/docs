import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'carla_version.dart';
import 'theme.dart';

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
  final double? size;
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

/// A [CDescription] with the current version of Carla in it.
class VersionText extends StatelessWidget {
  final String Function(String version) text;
  final double size;
  const VersionText({super.key, required this.text, required this.size});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: carlaVersion,
    builder: (_, version, _) => CDescription(text: text(version), size: size),
  );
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
