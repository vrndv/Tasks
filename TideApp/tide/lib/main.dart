import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:tide/pages/auth/auth.dart';
import 'firebase_options.dart';
class TideColors {
  static const primary = Color(0xFF5A8FB0);
  static const ink = Color(0xFF1A1A1A);
  static const inkMuted = Color(0xFF6B6B6B);
  static const surface = Color(0xFFFCFAF3);
  static const card = Color(0xFFFFFFFF);
  static const border = Color(0xFFEFE9D8);
  static const priHigh = Color(0xFFC76A55);
  static const priMed = Color(0xFFC9A23A);
  static const priLow = Color(0xFF7A9165);

  static const catWork = Color(0xFF5C6BC0);
  static const catPersonal = Color(0xFF66BB6A);
  static const catStudy = Color(0xFFFFA726);
}
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const TideApp());
}

class TideApp extends StatelessWidget {
  const TideApp({super.key});
  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: AuthGate(),   // the gate decides login vs home
    );
  }
}
