import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';

class EmailVerificationScreen extends StatefulWidget {
  const EmailVerificationScreen({super.key});

  @override
  State<EmailVerificationScreen> createState() =>
      _EmailVerificationScreenState();
}

class _EmailVerificationScreenState extends State<EmailVerificationScreen> {
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Panel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const CircleAvatar(
                      radius: 30,
                      backgroundColor: AppColors.mint,
                      child: Icon(
                        Icons.mark_email_unread_outlined,
                        color: AppColors.teal,
                        size: 30,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Verifikasi email Anda',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Tautan verifikasi telah dikirim ke\n'
                      '${state.user?.email ?? ''}\n\n'
                      'Buka email tersebut, tekan tautan verifikasi, lalu '
                      'kembali ke aplikasi.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.muted, height: 1.5),
                    ),
                    const SizedBox(height: 24),
                    FilledButton.icon(
                      onPressed: _busy ? null : _refresh,
                      icon: const Icon(Icons.refresh),
                      label: Text(
                        _busy ? 'Memeriksa…' : 'Saya sudah verifikasi',
                      ),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton(
                      onPressed: _busy ? null : _resend,
                      child: const Text('Kirim ulang email verifikasi'),
                    ),
                    TextButton(
                      onPressed: _busy ? null : state.logout,
                      child: const Text('Keluar dan gunakan akun lain'),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Jika email tidak terlihat, periksa folder Spam atau Promosi.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 11, color: AppColors.muted),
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

  Future<void> _refresh() async {
    setState(() => _busy = true);
    try {
      await AppScope.of(context).refreshAccount();
      if (mounted && AppScope.of(context).requiresEmailVerification) {
        toast(context, 'Email belum terverifikasi. Coba lagi setelah membuka tautan.');
      }
    } catch (error) {
      if (mounted) toast(context, error.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resend() async {
    setState(() => _busy = true);
    try {
      await AppScope.of(context).sendEmailVerification();
      if (mounted) toast(context, 'Email verifikasi telah dikirim ulang.');
    } catch (error) {
      if (mounted) toast(context, error.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}
