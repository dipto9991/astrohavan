import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'api.dart';
import 'l10n.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  sessionToken = prefs.getString('token');
  runApp(AstroHavanApp(language: prefs.getString('lang') ?? 'en'));
}

class AstroHavanApp extends StatefulWidget {
  const AstroHavanApp({super.key, this.language = 'en'});
  final String language;

  @override
  State<AstroHavanApp> createState() => _AstroHavanAppState();
}

class _AstroHavanAppState extends State<AstroHavanApp> {
  late final ValueNotifier<String> _lang = ValueNotifier(widget.language);

  @override
  void initState() {
    super.initState();
    _lang.addListener(() async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('lang', _lang.value);
    });
  }

  @override
  void dispose() {
    _lang.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LangScope(
      notifier: _lang,
      child: MaterialApp(
        title: 'AstroHavan',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        home: sessionToken == null ? const LoginScreen() : const HomeScreen(),
      ),
    );
  }
}
