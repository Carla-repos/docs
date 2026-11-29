import 'package:url_launcher/url_launcher.dart';

const discordInvite = 'https://discord.gg/Vwm9EWJpqV';

const downloadUrl = '';

Future<void> openUrl(String url) async {
  await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
}

String docsPath(String bookId, [String? entryId]) =>
    entryId == null ? '/docs/$bookId' : '/docs/$bookId/$entryId';
