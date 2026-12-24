import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'base_widgets.dart';
import 'code_view.dart' show Pill;
import 'links.dart';
import 'theme.dart';

// Milliseconds, median of 10 runs: Carla, Go, Rust, Zig. From the README of
// Carla (`benchmarks/run.py`); update them together.
const _times = <String, List<int>>{
  'sum': [65, 260, 65, 257],
  'ackermann': [110, 269, 110, 160],
  'collatz': [216, 496, 274, 214],
  'fib': [301, 461, 284, 285],
  'floyd': [64, 95, 84, 65],
  'matmul': [38, 56, 48, 38],
  'life': [396, 575, 416, 419],
  'insertion': [153, 216, 157, 157],
  'tak': [664, 897, 819, 954],
  'strsearch': [183, 228, 176, 179],
  'bsearch': [471, 585, 591, 470],
  'heapsort': [384, 424, 428, 399],
  'nqueens': [177, 188, 175, 168],
  'quicksort': [315, 333, 323, 305],
  'hashtable': [434, 456, 430, 440],
  'knapsack': [211, 219, 194, 224],
  'chase': [581, 590, 564, 579],
  'lcs': [390, 395, 416, 383],
  'nbody': [85, 86, 78, 57],
  'spectral': [111, 112, 111, 110],
  'primes': [414, 417, 415, 414],
  'fnv': [300, 302, 299, 299],
  'gcd': [165, 166, 166, 165],
  'crc32': [402, 404, 401, 405],
  'mandelbrot': [135, 134, 138, 138],
  'sieve': [460, 469, 465, 461],
  'modpow': [70, 68, 69, 69],
};

const _languages = ['Carla', 'Go', 'Rust', 'Zig'];

/// Requests per second, all answered well, and peak memory in MB. Median of 5
/// rounds of `bench/run.py --rounds 5 --seconds 3 --tests h1 h2 h3` of
/// carla-http.
const _protocols = [
  _Protocol('HTTP/1.1', '512 connections, one request at a time in each.', [
    ('Rust', 'axum', 309695, 11.1),
    ('Carla', 'carla-http', 287693, 13.6),
    ('Go', 'net/http', 168372, 30.7),
    ('Bun', 'Bun.serve, 6 processes', 232081, 106.9),
    ('Node', 'node:http, 6 processes', 145411, 252.0),
  ]),
  _Protocol('HTTP/2 + TLS', '24 connections, 64 requests at a time in each.', [
    ('Rust', 'axum', 700198, 10.3),
    ('Carla', 'carla-http', 615445, 14.4),
    ('Go', 'net/http', 119773, 44.4),
    ('Bun', 'node:http2, 6 processes', 84930, 252.7),
    ('Node', 'node:http2, 6 processes', 147227, 786.1),
  ]),
  _Protocol(
    'HTTP/3',
    '24 connections, 16 requests at a time in each. Node has no HTTP/3 '
        'server. axum has none of its own: here quinn receives the requests.',
    [
      ('Rust', 'axum + quinn', 194588, 10.6),
      ('Carla', 'carla-http', 179281, 12.9),
      ('Go', 'quic-go', 109948, 28.1),
      ('Bun', 'Bun.serve, 6 processes', 247806, 124.8),
    ],
  ),
];

class _Protocol {
  final String name;
  final String load;
  final List<(String, String, int, double)> servers;
  const _Protocol(this.name, this.load, this.servers);
}

/// Speed compared with Carla, which is 1: less is slower. In all the programs
/// it is the geometric mean.
double averageSpeed(int column) => math.exp(
  _times.values.map((t) => math.log(t[0] / t[column])).reduce((a, b) => a + b) /
      _times.length,
);

String _thousands(num n) => n.round().toString().replaceAllMapped(
  RegExp(r'(?<=\d)(?=(?:\d{3})+$)'),
  (_) => ',',
);

class BenchmarksSection extends StatelessWidget {
  const BenchmarksSection({super.key});

  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    const charts = [_Programs(), _Servers()];
    return PageSection(
      topBorder: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CTitle(
            text: 'Fast, and the numbers are here',
            color: carlaPink,
            color2: const Color(0xFFFFD6EC),
            fontSize: wide ? 48 : 36,
            fontWeight: FontWeight.bold,
          ),
          const SizedBox(height: 10),
          const CDescription(
            text:
                'Carla has its own backend, and runs next to the languages that '
                'have LLVM behind them. Where it loses, you see it here too.',
            size: 17,
          ),
          const SizedBox(height: 34),
          if (wide)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: charts[0]),
                const SizedBox(width: 24),
                Expanded(child: charts[1]),
              ],
            )
          else ...[
            charts[0],
            const SizedBox(height: 20),
            charts[1],
          ],
        ],
      ),
    );
  }
}

class _Panel extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget? control;
  final Widget chart;
  final String notes;
  final String link;
  final String url;
  const _Panel({
    required this.title,
    required this.subtitle,
    required this.chart,
    required this.notes,
    required this.link,
    required this.url,
    this.control,
  });

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.all(isWide(context) ? 28 : 18),
    decoration: BoxDecoration(
      color: panelColor,
      borderRadius: BorderRadius.circular(14),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title,
          style: GoogleFonts.josefinSans(
            color: Colors.white,
            fontSize: 26,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 2),
        CDescription(text: subtitle, size: 14),
        if (control != null) ...[const SizedBox(height: 14), control!],
        const SizedBox(height: 20),
        chart,
        const SizedBox(height: 14),
        CDescription(text: notes, size: 13),
        const SizedBox(height: 4),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => openUrl(url),
            style: TextButton.styleFrom(
              foregroundColor: carlaPink,
              padding: EdgeInsets.zero,
            ),
            icon: const Icon(Icons.code, size: 18),
            label: Text(link),
          ),
        ),
      ],
    ),
  );
}

/// One language: its name, a bar and its number.
class _Bar extends StatelessWidget {
  final String name;
  final String? detail;
  final double part; // of the longest bar, from 0 to 1
  final String value;
  final String? under;
  const _Bar({
    super.key,
    required this.name,
    required this.part,
    required this.value,
    this.detail,
    this.under,
  });

  @override
  Widget build(BuildContext context) {
    final carla = name == 'Carla';
    final small = GoogleFonts.poppins(color: mutedColor, fontSize: 13);
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Expanded(
                child: Text.rich(
                  TextSpan(
                    text: name,
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: carla ? FontWeight.w700 : FontWeight.w500,
                    ),
                    children: [
                      if (detail != null)
                        TextSpan(text: '  $detail', style: small),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                value,
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerLeft,
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: part),
              duration: const Duration(milliseconds: 350),
              curve: Curves.easeOutCubic,
              builder: (_, part, _) => FractionallySizedBox(
                widthFactor: part.clamp(.004, 1),
                child: Container(
                  height: 14,
                  decoration: BoxDecoration(
                    color: carla ? carlaPink : const Color(0xFF6F6480),
                    borderRadius: const BorderRadius.horizontal(
                      right: Radius.circular(4),
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (under != null) ...[
            const SizedBox(height: 5),
            Text(under!, style: small),
          ],
        ],
      ),
    );
  }
}

/// The 27 programs: their average, or one of them.
class _Programs extends StatefulWidget {
  const _Programs();

  @override
  State<_Programs> createState() => _ProgramsState();
}

class _ProgramsState extends State<_Programs> {
  String? _program; // null: the average

  @override
  Widget build(BuildContext context) {
    final times = _times[_program];
    final values = [
      for (var i = 0; i < _languages.length; i++)
        times == null ? averageSpeed(i) : times[0] / times[i],
    ];
    final best = values.reduce(math.max);
    final order = [for (var i = 0; i < values.length; i++) i]
      ..sort((a, b) => values[b].compareTo(values[a]));
    final text = GoogleFonts.poppins(color: Colors.white, fontSize: 14);
    return _Panel(
      title: 'Pure computing',
      subtitle: 'Speed compared with Carla. A longer bar is better.',
      control: Align(
        alignment: Alignment.centerLeft,
        child: DropdownButtonHideUnderline(
          child: Container(
            width: 260,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.white.withValues(alpha: .18)),
            ),
            child: DropdownButton<String?>(
              isExpanded: true,
              value: _program,
              style: text,
              dropdownColor: const Color(0xFF1B1323),
              menuMaxHeight: 420,
              onChanged: (p) => setState(() => _program = p),
              items: [
                DropdownMenuItem(
                  child: Text('Average of ${_times.length} programs'),
                ),
                for (final p in _times.keys)
                  DropdownMenuItem(value: p, child: Text(p)),
              ],
            ),
          ),
        ),
      ),
      chart: Column(
        children: [
          for (final i in order)
            _Bar(
              key: ValueKey(i),
              name: _languages[i],
              part: values[i] / best,
              value: i == 0 ? '1×' : '${values[i].toStringAsFixed(2)}×',
              under: times == null ? null : '${times[i]} ms',
            ),
        ],
      ),
      notes:
          'Carla is 1×: a lower number is slower, a higher one is faster. '
          'Carla loses in some programs, such as fib, knapsack and nbody. '
          'Median of 10 runs on a Ryzen 5 4600G with Linux, on one core.',
      link: 'The 27 programs',
      url: benchmarksUrl,
    );
  }
}

/// HTTP servers, by what they answer for each MB that they use.
class _Servers extends StatefulWidget {
  const _Servers();

  @override
  State<_Servers> createState() => _ServersState();
}

class _ServersState extends State<_Servers> {
  _Protocol _protocol = _protocols.first;

  @override
  Widget build(BuildContext context) {
    final servers = _protocol.servers;
    final best = servers.map((s) => s.$3 / s.$4).reduce(math.max);
    return _Panel(
      title: 'HTTP server',
      subtitle:
          'Requests per second for each MB of RAM. A longer bar is better.',
      control: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final p in _protocols)
            Pill(
              label: p.name,
              color: carlaPink,
              selected: p == _protocol,
              onTap: () => setState(() => _protocol = p),
            ),
        ],
      ),
      chart: Column(
        children: [
          for (final (name, server, requests, memory) in servers)
            _Bar(
              key: ValueKey(name),
              name: name,
              detail: server,
              part: requests / memory / best,
              value: _thousands(requests / memory),
              under:
                  '${_thousands(requests)} requests/s with '
                  '${memory.toStringAsFixed(0)} MB',
            ),
        ],
      ),
      notes:
          '${_protocol.load} Not one request failed in any of them. A route '
          'with parameters, 6 CPU threads for the server, RAM at its peak.',
      link: 'The servers and the script',
      url: httpBenchmarksUrl,
    );
  }
}
