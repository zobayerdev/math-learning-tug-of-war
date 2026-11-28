// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:math_learning/features/play_mode_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  //* Hive Init
  await Hive.initFlutter();
  await Hive.openBox('gameProgress');

  SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

  runApp(const TugOfWarMathApp());
}

class TugOfWarMathApp extends StatelessWidget {
  const TugOfWarMathApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Tug of War: Mathematics',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(fontFamily: 'Sniglet', useMaterial3: true),
      home: const PlayModeScreen(),
    );
  }
}
