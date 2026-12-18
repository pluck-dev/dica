import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'home.dart';
import 'ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const DicaApp());
}

class DicaApp extends StatelessWidget {
  const DicaApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: '디카',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          scaffoldBackgroundColor: kPaper,
          colorSchemeSeed: kTeal,
          fontFamily: kFont,
          useMaterial3: true,
          splashFactory: NoSplash.splashFactory,
          snackBarTheme: const SnackBarThemeData(backgroundColor: kInk, behavior: SnackBarBehavior.floating),
        ),
        home: const HomeScreen(),
      );
}
