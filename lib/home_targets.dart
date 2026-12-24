import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'base_widgets.dart';
import 'code_view.dart';
import 'docs_page.dart' show openDocs;
import 'docs_syntax.dart';
import 'links.dart';
import 'pressable.dart';
import 'site_widgets.dart' show DocsButton;
import 'theme.dart';

class _Target {
  final String? chip; // assets/chips/<chip>.webp
  final String name;
  final String systems;
  final String text;
  final String command;
  const _Target(this.chip, this.name, this.systems, this.text, this.command);
}

const _targets = [
  _Target(
    'x86_64',
    'x86_64',
    'Linux, Windows',
    "Morgana's own optimizer and register allocator. The benchmarks above are "
        'this target.',
    'carla build -t x86_64-linux',
  ),
  _Target(
    'apple',
    'Apple Silicon',
    'macOS',
    'A Mach-O binary, also when the build machine is Linux. Needs clang and '
        'ld64.lld, or Xcode.',
    'carla build -t aarch64-darwin',
  ),
  _Target(
    'aarch64',
    'AArch64',
    'Linux, Android, Windows',
    'From a server to the phone in your pocket. On Android you can compile '
        'inside Termux.',
    'carla build -t aarch64-android',
  ),
  _Target(
    'stm32',
    'STM32',
    'Bare metal',
    'F103, F205 and F405. You get the whole firmware: startup, linker script, '
        '.elf, .bin and .hex.',
    'carla build -t llvm --larch:stm32f405',
  ),
  _Target(
    'esp32',
    'ESP32',
    'ESP-IDF',
    'The Xtensa backend is made by Morgana, and the result goes inside a '
        'project of ESP-IDF.',
    'carla build -t xtensa_lx7 -M esp32',
  ),
  _Target(
    'riscv',
    'RISC-V',
    'Linux, bare metal, ESP32-C3',
    'RV64 with Linux, the ESP32-C3, or any RV32 core with the extensions that '
        'you choose.',
    'carla build -t llvm --larch:riscv32imac -o static-archive',
  ),
  _Target(
    'atmega328p',
    'ATmega328P',
    'Bare metal, Arduino Uno',
    '2 KiB of RAM and 64-bit integers anyway. The build needs an override in '
        'the Sake file: see the Sake docs.',
    'carla build -t avr_atmega328p -M arduino',
  ),
  _Target(
    null,
    'Your chip',
    'Any Cortex-M, any RV32',
    'Choose the core and get a static archive. The startup and the HAL are the '
        'ones of your vendor.',
    'carla build -t llvm --larch:armv8m.main+fp -o static-archive',
  ),
];

/// The processors that Carla compiles for, as one picture.
class TargetsSection extends StatefulWidget {
  const TargetsSection({super.key});

  @override
  State<TargetsSection> createState() => _TargetsSectionState();
}

class _TargetsSectionState extends State<TargetsSection> {
  int _index = 3;

  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    final target = _targets[_index];
    final about = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          target.name,
          style: GoogleFonts.josefinSans(
            color: Colors.white,
            fontSize: 30,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          target.systems,
          style: GoogleFonts.poppins(color: carlaPink, fontSize: 14),
        ),
        const SizedBox(height: 8),
        CDescription(text: target.text, size: 15),
      ],
    );
    final command = CodeView(
      key: ValueKey(target.command),
      code: target.command,
      lang: shellSyntax,
      fileName: 'Terminal',
    );
    return PageSection(
      topBorder: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CTitle(
            text: 'It runs on these',
            color: carlaPurple,
            color2: carlaPink,
            fontSize: wide ? 48 : 36,
            fontWeight: FontWeight.bold,
          ),
          const SizedBox(height: 10),
          const CDescription(
            text:
                'The same language from a desktop to a chip with 2 KiB '
                'of RAM. Pick a processor to see its command.',
            size: 17,
          ),
          const SizedBox(height: 30),
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: LayoutBuilder(
              builder: (_, box) {
                final columns = wide ? 4 : 2;
                final side = box.maxWidth / columns;
                return Wrap(
                  children: [
                    for (var i = 0; i < _targets.length; i++)
                      SizedBox.square(
                        // a hair less, so that rounding never wraps a tile
                        dimension: side - .01,
                        child: _Tile(
                          target: _targets[i],
                          selected: i == _index,
                          onTap: () => setState(() => _index = i),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: 28),
          if (wide)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 5, child: about),
                const SizedBox(width: 48),
                Expanded(flex: 6, child: command),
              ],
            )
          else ...[
            about,
            const SizedBox(height: 18),
            command,
          ],
          const SizedBox(height: 26),
          Wrap(
            spacing: 20,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              DocsButton(
                label: 'All the targets',
                color: carlaPink,
                onTap: () => openDocs(context, 'carla', entryId: 'targets'),
              ),
              DocsButton(
                label: 'Microcontrollers',
                color: carlaPink,
                onTap: () =>
                    openDocs(context, 'morgana', entryId: 'microcontrollers'),
              ),
              Pressable(
                onTap: () => openUrl(chipCreditsUrl),
                child: const CDescription(
                  text:
                      'Photos: Golonlutoj (STM32, CC BY-SA 3.0), BugWarp, '
                      'Henriok, Ubahnverleih. Recolored.',
                  size: 12,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Tile extends StatefulWidget {
  final _Target target;
  final bool selected;
  final VoidCallback onTap;
  const _Tile({
    required this.target,
    required this.selected,
    required this.onTap,
  });

  @override
  State<_Tile> createState() => _TileState();
}

class _TileState extends State<_Tile> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final t = widget.target;
    final lit = widget.selected || _hover;
    return Semantics(
      button: true,
      selected: widget.selected,
      label: t.name,
      child: Pressable(
        onTap: widget.onTap,
        onHover: (h) => setState(() => _hover = h),
        child: Stack(
          fit: StackFit.expand,
          children: [
            AnimatedOpacity(
              duration: const Duration(milliseconds: 180),
              opacity: lit ? 1 : .62,
              child: t.chip == null
                  ? const _YourChip()
                  : Image.asset(
                      'assets/chips/${t.chip}.webp',
                      fit: BoxFit.cover,
                      excludeFromSemantics: true,
                    ),
            ),
            Align(
              alignment: Alignment.bottomLeft,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(14, 34, 14, 10),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0x00090510), Color(0xF2090510)],
                  ),
                ),
                child: Text(
                  t.name,
                  style: GoogleFonts.josefinSans(
                    color: Colors.white,
                    fontSize: isWide(context) ? 22 : 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            if (widget.selected)
              DecoratedBox(
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.white, width: 2),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// The tile without a photo: the bat of Carla on an empty package.
class _YourChip extends StatelessWidget {
  const _YourChip();

  @override
  Widget build(BuildContext context) => Container(
    color: const Color(0xFF2C0E3A),
    alignment: const Alignment(0, -.25),
    child: FractionallySizedBox(
      widthFactor: .5,
      child: Image.asset(
        'assets/brand/bat.webp',
        color: const Color(0xFFFF5CAA),
        excludeFromSemantics: true,
      ),
    ),
  );
}
