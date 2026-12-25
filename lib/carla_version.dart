import 'package:flutter/foundation.dart' show ValueNotifier;
import 'package:http/http.dart' as http;

/// The file of the `carla version` command: the version of the site is the one
/// that is there, so that a push to Carla is enough to update it.
const carlaVersionUrl =
    'https://raw.githubusercontent.com/devlucasfs/carla/main/src/commands/version.rs';

/// The version that the site shows. Until GitHub answers, or if it doesn't,
/// it is this one.
final carlaVersion = ValueNotifier('26.5 patch 1 (alpha)');

final _declaration = RegExp(
  r'^\s*(?:pub\s+)?const\s+CARLA_VERSION\s*:[^=\n]*=\s*'
  r'"(\d+(?:\.\d+)+)(?:\+patch-(\d+))?"\s*;',
  multiLine: true,
);

/// The version in the source of the command, as the site writes it:
/// `26.4+patch-4` is "26.4 patch 4 (alpha)" and `26.4` is "26.4 (alpha)".
/// Null if there is none.
String? parseCarlaVersion(String source) {
  final m = _declaration.firstMatch(source);
  if (m == null) return null;
  final patch = m.group(2);
  return [
    m.group(1)!,
    if (patch != null) 'patch ${int.parse(patch)}',
    '(alpha)',
  ].join(' ');
}

/// Reads the newest version; never throws.
Future<void> loadCarlaVersion() async {
  try {
    final r = await http
        .get(Uri.parse(carlaVersionUrl))
        .timeout(const Duration(seconds: 8));
    if (r.statusCode != 200) return;
    carlaVersion.value = parseCarlaVersion(r.body) ?? carlaVersion.value;
  } catch (_) {}
}
