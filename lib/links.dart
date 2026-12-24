import 'package:url_launcher/url_launcher.dart';

const discordInvite = 'https://discord.gg/Vwm9EWJpqV';

const installScriptUrl =
    'https://raw.githubusercontent.com/devlucasfs/carla/main/install.sh';

const installCommand = 'bash <(curl -fsSL $installScriptUrl)';

const windowsInstallerUrl =
    'https://github.com/devlucasfs/carla-windows-installer/releases';

const httpBenchmarksUrl =
    'https://github.com/devlucasfs/carla-http/tree/main/bench';

const benchmarksUrl =
    'https://github.com/devlucasfs/carla/tree/main/benchmarks';

const chipCreditsUrl =
    'https://github.com/carla-repos/docs/blob/main/tool/chips/CREDITS.md';

Future<void> openUrl(String url) async {
  await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
}

String docsPath(String bookId, [String? entryId]) =>
    entryId == null ? '/docs/$bookId' : '/docs/$bookId/$entryId';
