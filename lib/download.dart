import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, TargetPlatform;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;

import 'base_widgets.dart';
import 'code_view.dart';
import 'docs_syntax.dart';
import 'links.dart';
import 'save_file.dart' if (dart.library.js_interop) 'save_file_web.dart';
import 'theme.dart';

/// Windows has an installer. The other systems have a script.
void startDownload(BuildContext context) {
  if (defaultTargetPlatform == TargetPlatform.windows) {
    openUrl(windowsInstallerUrl);
  } else {
    showDialog<void>(context: context, builder: (_) => const _ScriptDialog());
  }
}

class _ScriptDialog extends StatefulWidget {
  const _ScriptDialog();

  @override
  State<_ScriptDialog> createState() => _ScriptDialogState();
}

class _ScriptDialogState extends State<_ScriptDialog> {
  bool _loading = false;

  Future<void> _download() async {
    setState(() => _loading = true);
    var saved = false;
    try {
      final r = await http
          .get(Uri.parse(installScriptUrl))
          .timeout(const Duration(seconds: 10));
      saved = r.statusCode == 200 && saveFile('install.sh', r.body);
    } catch (_) {} // the browser opens it instead
    if (!saved) await openUrl(installScriptUrl);
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) => Dialog(
    backgroundColor: const Color(0xFF140D1B),
    insetPadding: const EdgeInsets.all(16),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 640),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(28, 20, 28, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Expanded(
                  child: CTitle(
                    text: 'Download the .sh?',
                    color: Colors.white,
                    fontSize: 30,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                IconButton(
                  tooltip: 'Close',
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close, color: mutedColor),
                ),
              ],
            ),
            const SizedBox(height: 6),
            const CDescription(
              text:
                  'The script compiles Carla and its tools from source, and '
                  'installs them in ~/.carla. It needs git, gcc, g++, cargo, '
                  'go, ocaml and perl.',
              size: 15,
            ),
            const SizedBox(height: 18),
            Align(
              alignment: Alignment.centerLeft,
              child: FilledButton.icon(
                onPressed: _loading ? null : _download,
                style: FilledButton.styleFrom(
                  backgroundColor: carlaPink,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 22,
                    vertical: 16,
                  ),
                ),
                icon: const Icon(Icons.download_rounded, size: 20),
                label: Text(
                  'Download install.sh',
                  style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
                ),
              ),
            ),
            const SizedBox(height: 26),
            const CDescription(
              text: 'Or download and run it with one command:',
              size: 15,
            ),
            const SizedBox(height: 10),
            CodeView(
              code: installCommand,
              lang: shellSyntax,
              fileName: 'Terminal',
            ),
            const SizedBox(height: 14),
            TextButton(
              onPressed: () => openUrl(windowsInstallerUrl),
              style: TextButton.styleFrom(
                foregroundColor: mutedColor,
                padding: EdgeInsets.zero,
                alignment: Alignment.centerLeft,
              ),
              child: const Text('Looking for the Windows installer?'),
            ),
          ],
        ),
      ),
    ),
  );
}
