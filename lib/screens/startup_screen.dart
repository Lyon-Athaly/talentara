import 'package:flutter/material.dart';

import '../core/theme.dart';

class StartupScreen extends StatefulWidget {
  const StartupScreen({super.key, required this.onRetry});
  final Future<void> Function() onRetry;
  @override
  State<StartupScreen> createState() => _StartupScreenState();
}

class _StartupScreenState extends State<StartupScreen> {
  bool _busy = false;
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: buildTheme(),
    home: Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.cloud_off_outlined,
                    size: 64,
                    color: AppColors.teal,
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'Aplikasi belum terhubung',
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Penyiapan layanan belum lengkap atau layanan belum tersedia. Hubungi administrator aplikasi, lalu coba kembali.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: _busy
                        ? null
                        : () async {
                            setState(() => _busy = true);
                            await widget.onRetry();
                            if (mounted) setState(() => _busy = false);
                          },
                    child: Text(_busy ? 'Menghubungkan…' : 'Coba kembali'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
