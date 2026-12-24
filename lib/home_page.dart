import 'dart:async';

import 'package:flutter/material.dart';

import 'base_widgets.dart';
import 'home_benchmarks.dart';
import 'home_examples.dart';
import 'home_sections.dart';
import 'home_targets.dart';
import 'site_widgets.dart';
import 'theme.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _scroll = ScrollController();

  /// The sections that the header links to.
  final _keys = {
    for (final name in [
      'Language',
      'Benchmarks',
      'Targets',
      'Tools',
      'Community',
    ])
      name: GlobalKey(),
  };

  /// How many sections exist. The first screen doesn't wait for the others:
  /// they come after it, one at a time, so that no frame is long.
  int _shown = 1;
  Timer? _next;

  late final _sections = <Widget>[
    const HeroSection(),
    _section('Language', _carla),
    _section('Benchmarks', const BenchmarksSection()),
    _section('Targets', const TargetsSection()),
    _section('Tools', _morgana),
    _runa,
    _eva,
    _sake,
    _section(
      'Community',
      const PageSection(
        topBorder: true,
        glow: discordBlurple,
        glowAlign: Alignment.bottomRight,
        child: DiscordCard(),
      ),
    ),
    PageSection(
      topBorder: true,
      child: Align(
        alignment: Alignment.centerLeft,
        child: VersionText(
          text: (v) =>
              'Carla $v. Every example of this site is '
              'compiled and compared with the output that you see.',
          size: 14,
        ),
      ),
    ),
  ];

  @override
  void initState() {
    super.initState();
    _showNext();
  }

  void _showNext() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _shown >= _sections.length) return;
      // a pause, for the touches and the scroll
      _next = Timer(const Duration(milliseconds: 24), () {
        setState(() => _shown++);
        _showNext();
      });
    });
  }

  @override
  void dispose() {
    _next?.cancel();
    _scroll.dispose();
    super.dispose();
  }

  void _toTop() => _scroll.animateTo(
    0,
    duration: const Duration(milliseconds: 500),
    curve: Curves.easeOutCubic,
  );

  void _to(GlobalKey k) {
    if (k.currentContext == null) {
      _next?.cancel();
      setState(() => _shown = _sections.length);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (k.currentContext != null) _to(k);
      });
      return;
    }
    final c = k.currentContext;
    if (c != null) {
      Scrollable.ensureVisible(
        c,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeOutCubic,
      );
    }
  }

  Widget _section(String name, Widget child) =>
      KeyedSubtree(key: _keys[name], child: child);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          SelectionArea(
            child: SingleChildScrollView(
              controller: _scroll,
              child: Column(
                children: [
                  const SizedBox(height: 68), // room for the fixed header
                  for (final s in _sections.take(_shown))
                    RepaintBoundary(child: s),
                ],
              ),
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SiteHeader(
              onHome: _toTop,
              links: [
                for (final e in _keys.entries) (e.key, () => _to(e.value)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

final _carla = ProjectSection(
  role: 'Carla',
  name: 'The language',
  tagline: 'What you read is what runs',
  description:
      'A multi-paradigm systems language. The layout of your data, the calls '
      'to the kernel and what happens at compile time are all in the source.',
  advantages: const [
    (
      'Nothing implicit',
      'No silent conversion, no hidden allocation. A number that gets '
          'narrower says so with `as`, and an `if` only takes a bool.',
    ),
    (
      'Data first, methods later',
      'A tuple is just its bytes. `extend` adds functions to it, and to int, '
          'and to any array, without changing the layout.',
    ),
    (
      'It knows its own types',
      'Names, offsets and notes of a type are values at compile time. JSON is '
          'one call, and there is no reflection at run time to pay for.',
    ),
    (
      'Errors where you made them',
      'A concept checks a generic call at the call. You read about your type, '
          "and not about line 40 of somebody's template.",
    ),
    (
      'The kernel is one keyword away',
      '`syscall!`, `reg[...]` and `fn_ref` are part of the language. No '
          'inline assembly and no vendor header.',
    ),
    (
      'It never drags a runtime',
      'No garbage collector and no libc by default. The binary has what you '
          'wrote and the little that it needs to start.',
    ),
  ],
  caution:
      'Carla is in alpha. The docs have a page with what is missing, and it is '
      'worth reading before a serious project.',
  repo: 'github.com/devlucasfs/carla',
  color: carlaPurple,
  color2: carlaPink,
  logo: 'carla',
  examples: carlaExamples,
  extra: const NornCard(),
  docs: const [
    DocsLink('Read the docs', 'carla'),
    DocsLink('Standard library', 'stdlib'),
  ],
);

final _morgana = ProjectSection(
  role: 'Backend',
  name: 'Morgana',
  tagline: 'Machine code without a mountain of LLVM',
  description:
      'A small text language that becomes a binary. Carla uses it, and your '
      'own compiler can too: write a file, call one function.',
  advantages: const [
    (
      'You learn it in an afternoon',
      'About 50 instructions with one shape. No phi nodes, no metadata, no '
          'builder API that changes in every version.',
    ),
    (
      'One library, one function',
      'Give it a .morg file and a target. It assembles, links and leaves a '
          'binary, called from C or from anything that calls C.',
    ),
    (
      'It does the hard part',
      'Tuple layout, stack, calling conventions and register allocation belong '
          'to it. You only say what the program does.',
    ),
    (
      'Made for hardware too',
      'A bit of a register is one instruction. AVR and Xtensa are backends of '
          'its own, and LLVM is an optional one for the rest.',
    ),
  ],
  repo: 'github.com/devlucasfs/morgana',
  color: carlaPurple,
  color2: carlaPink,
  logo: 'morgana',
  reversed: true,
  examples: morganaExamples,
  docs: const [
    DocsLink('Read the docs', 'morgana'),
    DocsLink('Use it in your compiler', 'morgana', 'c-api'),
    DocsLink('All the instructions', 'morgana', 'instructions'),
  ],
);

final _runa = ProjectSection(
  role: 'Compile-time runtime',
  name: 'Runa',
  tagline: 'Lua where your program needs a brain',
  description:
      'It runs Lua inside a program. In Carla it answers one question for each '
      'block of code: does this target need it?',
  advantages: const [
    (
      'Build rules that you can read',
      'A condition is `os == Linux and debug == 1`. It lives in a script of '
          'your project, and not in flags of the compiler.',
    ),
    (
      'What is false disappears',
      'The block of another target is gone before the compiler looks at it. '
          'It costs nothing, not even a branch.',
    ),
    (
      'A header of 95 lines',
      'Your C function goes in as a plain pointer. No bindings to generate and '
          'no stack to count by hand.',
    ),
    (
      'Clear ownership',
      'Each value that crosses the border is yours to free, or belongs to '
          'Runa. The header says which.',
    ),
  ],
  caution:
      'Runa runs a subset of Lua. `else`, nested loops and the standard library '
      'of Lua are not there yet, and the docs list what else is missing.',
  repo: 'github.com/devlucasfs/runa',
  color: runaPurple,
  color2: const Color(0xFFB39DFF),
  logo: 'runa',
  examples: runaExamples,
  docs: const [
    DocsLink('Read the docs', 'runa'),
    DocsLink('Embed it in C', 'runa', 'embedding'),
    DocsLink('What is missing', 'runa', 'limitations'),
  ],
);

final _eva = ProjectSection(
  role: 'Configuration',
  name: 'Eva',
  tagline: 'A config file that does its homework',
  description:
      'Defaults, environment and repeated values are solved inside the file. '
      'Your program opens it and finds everything ready.',
  advantages: const [
    (
      'Less code around your config',
      'A default is `else(env("PORT"), 8080)`. That is one line in the file, '
          'and not a ladder of ifs in each program that reads it.',
    ),
    (
      'Write a value once',
      '`ref(host)` uses it again. The address, the health check and the log '
          'line never disagree about the port.',
    ),
    (
      'It is not a programming language',
      'No loops and no user functions. A file always ends, and anyone on the '
          'team can change it without fear.',
    ),
    (
      'Indentation means nothing',
      'Sections start with @ and maps have braces. Two spaces too many never '
          'took a server down.',
    ),
  ],
  repo: 'github.com/carla-repos/eva',
  color: evaOrange,
  logo: 'eva',
  reversed: true,
  examples: evaExamples,
  docs: const [
    DocsLink('Read the docs', 'eva'),
    DocsLink('The functions', 'eva', 'choosing'),
    DocsLink('Read it from C', 'eva', 'c'),
  ],
);

final _sake = ProjectSection(
  role: 'Build language',
  name: 'Sake',
  tagline: 'If it runs in a terminal, it fits here',
  description:
      'The file that says how the output of the compiler becomes a program. '
      'Shell commands, with names, conditions and good error messages.',
  advantages: const [
    (
      'No plugins',
      'A step is the command that you would type, between backticks. What you '
          'already know is all that you need.',
    ),
    (
      'It tells you what is missing',
      'Tools are checked before the build. The message is yours, so it can say '
          'how to install them.',
    ),
  ],
  repo: 'github.com/devlucasfs/samar',
  color: sakeRed,
  logo: 'sake',
  examples: sakeExamples,
  docs: const [DocsLink('Read the docs', 'sake')],
);
