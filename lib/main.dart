import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/theme.dart';
import 'screens/login_screen.dart';
import 'screens/shell_screen.dart';
import 'state/app_state.dart';

void main() => runApp(const MyApp());

/// Frontend HRIS dengan data demo di memori, tanpa koneksi Firebase.
/// Tambahkan flutter_localizations (sdk: flutter) pada dependencies proyek.
/// Komponen antarmuka menggunakan API Flutter 3.35 atau lebih baru.
class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  final _state = AppState();

  @override
  void dispose() {
    _state.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppScope(
    state: _state,
    child: MaterialApp(
      title: 'Talentara HR',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      locale: const Locale('id', 'ID'),
      supportedLocales: const [Locale('id', 'ID'), Locale('en', 'US')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: ListenableBuilder(
        listenable: _state,
        builder: (context, _) =>
            _state.signedIn ? const ShellScreen() : const LoginScreen(),
      ),
    ),
  );
}
