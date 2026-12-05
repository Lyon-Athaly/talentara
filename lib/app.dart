import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/theme.dart';
import 'screens/email_verification_screen.dart';
import 'screens/login_screen.dart';
import 'screens/shell_screen.dart';
import 'state/app_state.dart';

class MyApp extends StatefulWidget {
  const MyApp({super.key, required this.state});
  final AppState state;
  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  @override
  void dispose() {
    widget.state.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppScope(
    state: widget.state,
    child: AnimatedBuilder(
      animation: widget.state,
      builder: (context, _) {
        final state = widget.state;
        return MaterialApp(
          // Menghapus route detail/form beserta datanya saat UID berganti/logout.
          key: ValueKey(
            '${state.user?.uid ?? 'signed-out'}:'
            '${state.user?.emailVerified ?? false}',
          ),
          title: 'Talentara HR',
          debugShowCheckedModeBanner: false,
          theme: buildTheme(),
          locale: const Locale('id', 'ID'),
          supportedLocales: const [Locale('id', 'ID'), Locale('en', 'US')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: !state.authReady
              ? const _LoadingPage(message: 'Memulihkan sesi…')
              : !state.signedIn
              ? const LoginScreen()
              : state.requiresEmailVerification
              ? const EmailVerificationScreen()
              : state.isLoading
              ? state.syncError == null
                    ? const _LoadingPage(message: 'Memuat data pengembangan…')
                    : _LoadError(state: state)
              : const ShellScreen(),
        );
      },
    ),
  );
}

class _LoadingPage extends StatelessWidget {
  const _LoadingPage({required this.message});
  final String message;
  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(),
          const SizedBox(height: 20),
          Text(message),
        ],
      ),
    ),
  );
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.state});
  final AppState state;
  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off_outlined, size: 48),
              const SizedBox(height: 16),
              Text(state.syncError!, textAlign: TextAlign.center),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: state.reload,
                child: const Text('Coba muat ulang'),
              ),
              TextButton(
                onPressed: () async {
                  try {
                    await state.logout();
                  } catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context)
                          .showSnackBar(SnackBar(content: Text('$e')));
                    }
                  }
                },
                child: const Text('Keluar'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
