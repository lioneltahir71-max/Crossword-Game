import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'screens/start_screens.dart';
import 'services/audio_service.dart';
import 'state/app_state.dart';
import 'ui/theme.dart';
import 'ui/widgets.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(statusBarColor: Colors.transparent, systemNavigationBarColor: Colors.transparent));
  await AppState.instance.load();
  await AudioService.instance.init();
  runApp(const WhoAskedThatApp());
}

class WhoAskedThatApp extends StatelessWidget {
  const WhoAskedThatApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Who Asked That Armaan?',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        // Keep text sizes sane even with large system font scaling (layouts are game-sized already).
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: MediaQuery.textScalerOf(context).clamp(minScaleFactor: 0.9, maxScaleFactor: 1.15)),
          child: Stack(children: [child!, Positioned.fill(child: FxLayer(key: fxKey))]),
        ),
        home: const SplashScreen(),
      );
}
