import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../core/formatters.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _hide = true, _busy = false, _initialized = false;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      if (AppScope.of(context).isDemo) {
        _email.text = 'hr@talentara.demo';
        _password.text = 'Demo123!';
      }
    }
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: AppColors.ink,
                      child: Icon(Icons.spa_outlined, color: AppColors.lime),
                    ),
                    SizedBox(width: 12),
                    Text(
                      'talentara',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -1,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 40),
                const Pill('PEOPLE • LEARNING • GROWTH'),
                const SizedBox(height: 20),
                Text(
                  'Potensi bertumbuh.\nTim melangkah maju.',
                  style: Theme.of(context).textTheme.headlineLarge,
                ),
                const SizedBox(height: 14),
                const Text(
                  'Kenali kebutuhan tim dan rancang pelatihan yang tepat, dalam satu ruang.',
                  style: TextStyle(
                    color: AppColors.muted,
                    fontSize: 16,
                    height: 1.6,
                  ),
                ),
                const SizedBox(height: 32),
                if (AppScope.of(context).sessionError != null) ...[
                  Panel(
                    color: const Color(0xFFFFF4E8),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.info_outline, color: AppColors.orange),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(AppScope.of(context).sessionError!),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                Form(
                  key: _form,
                  child: Panel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Selamat datang, HR!',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Masuk untuk mengelola pengembangan tim.',
                          style: TextStyle(
                            color: AppColors.muted,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 24),
                        TextFormField(
                          controller: _email,
                          keyboardType: TextInputType.emailAddress,
                          autocorrect: false,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            labelText: 'Email',
                            prefixIcon: Icon(Icons.mail_outline),
                          ),
                          validator: emailValidator,
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _password,
                          autocorrect: false,
                          enableSuggestions: false,
                          textInputAction: TextInputAction.done,
                          obscureText: _hide,
                          decoration: InputDecoration(
                            labelText: 'Kata sandi',
                            prefixIcon: const Icon(Icons.lock_outline),
                            suffixIcon: IconButton(
                              tooltip: _hide
                                  ? 'Tampilkan kata sandi'
                                  : 'Sembunyikan kata sandi',
                              onPressed: () => setState(() => _hide = !_hide),
                              icon: Icon(
                                _hide
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                              ),
                            ),
                          ),
                          validator: requiredText,
                          onFieldSubmitted: (_) => _login(),
                        ),
                        if (!AppScope.of(context).isDemo)
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: _busy ? null : _resetPassword,
                              child: const Text('Lupa kata sandi?'),
                            ),
                          ),
                        const SizedBox(height: 22),
                        FilledButton.icon(
                          onPressed: _busy ? null : _login,
                          icon: const Icon(Icons.arrow_forward_rounded),
                          label: Text(
                            _busy ? 'Menghubungkan…' : 'Masuk ke workspace',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  AppScope.of(context).isDemo
                      ? 'MODE DEMO\nhr@talentara.demo / Demo123!\nData sementara; tidak terhubung ke Firebase.'
                      : 'Gunakan akun HR yang telah dibuat oleh administrator.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.6,
                    color: AppColors.muted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
  Future<void> _login() async {
    if (_busy || !_form.currentState!.validate()) return;
    final state = AppScope.of(context);
    setState(() => _busy = true);
    try {
      await state.login(_email.text.trim(), _password.text);
    } catch (e) {
      if (mounted) toast(context, e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resetPassword() async {
    if (emailValidator(_email.text) != null) {
      toast(context, 'Isi email yang valid terlebih dahulu.');
      return;
    }
    final state = AppScope.of(context);
    setState(() => _busy = true);
    try {
      await state.resetPassword(_email.text.trim());
      if (mounted)
        toast(
          context,
          'Jika akun tersedia, petunjuk pemulihan akan dikirim ke email tersebut.',
        );
    } catch (e) {
      if (mounted) toast(context, e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}
