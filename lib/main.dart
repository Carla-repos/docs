import 'package:flutter/material.dart';
import 'package:flutter_web_plugins/url_strategy.dart';

import 'app_router.dart';

void main() {
  usePathUrlStrategy();
  runApp(const CarlaApp());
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
