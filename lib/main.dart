import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_router.dart';
import 'carla_version.dart';
import 'docs_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  usePathUrlStrategy();
  // The menu of the browser needs an HTML element over the selectable text,
  // moved in every frame of a scroll. A phone gets the menu of Flutter.
  if (kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS)) {
    BrowserContextMenu.disableContextMenu();
  }
  loadCarlaVersion(); // nobody waits for it
  await _loadFonts();
  runApp(const CarlaApp());
  // So that the docs are ready when somebody opens them.
  DocsRepository.ensureLoaded();
}

/// The fonts of the first screen, so that the text doesn't change after it
/// shows. They come with the site and web/index.html preloads them.
Future<void> _loadFonts() async {
  try {
    await GoogleFonts.pendingFonts([
      GoogleFonts.poppins(),
      for (final w in [FontWeight.w500, FontWeight.w600, FontWeight.w700])
        GoogleFonts.poppins(fontWeight: w),
      for (final w in [FontWeight.w600, FontWeight.w700])
        GoogleFonts.josefinSans(fontWeight: w),
      GoogleFonts.jetBrainsMono(),
    ]).timeout(const Duration(seconds: 2));
  } catch (_) {} // a slow font must not hold the site
}

class CarlaApp extends StatelessWidget {
  const CarlaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Carla',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(brightness: Brightness.dark, useMaterial3: true),
      routerConfig: router,
    );
  }
}
