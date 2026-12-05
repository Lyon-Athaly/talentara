import 'package:flutter/material.dart';

import '../core/formatters.dart';
import '../core/theme.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();
  bool _hide = true;
  bool _busy = false;
  bool _registering = false;
  bool _initialized = false;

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
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return Scaffold(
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
                  const SizedBox(height: 34),
                  const Pill('PEOPLE • LEARNING • GROWTH'),
                  const SizedBox(height: 18),
                  Text(
                    _registering
                        ? 'Mulai ruang tumbuh tim Anda.'
                        : 'Potensi bertumbuh.\nTim melangkah maju.',
                    style: Theme.of(context).textTheme.headlineLarge,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _registering
                        ? 'Daftar sebagai HR Administrator dan verifikasi email untuk mengaktifkan workspace.'
                        : 'Kenali kebutuhan tim dan rancang pelatihan yang tepat, dalam satu ruang.',
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 15,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 26),
                  if (state.sessionError != null) ...[
                    Panel(
                      color: const Color(0xFFFFF4E8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.info_outline,
                            color: AppColors.orange,
                          ),
                          const SizedBox(width: 12),
                          Expanded(child: Text(state.sessionError!)),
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
                            _registering ? 'Daftar akun HR' : 'Selamat datang, HR!',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 20),
                          if (_registering) ...[
                            TextFormField(
                              controller: _name,
                              textCapitalization: TextCapitalization.words,
                              textInputAction: TextInputAction.next,
                              autofillHints: const [AutofillHints.name],
                              decoration: const InputDecoration(
                                labelText: 'Nama lengkap',
                                prefixIcon: Icon(Icons.person_outline),
                              ),
                              validator: requiredText,
                            ),
                            const SizedBox(height: 14),
                          ],
                          TextFormField(
                            controller: _email,
                            keyboardType: TextInputType.emailAddress,
                            autocorrect: false,
                            textInputAction: TextInputAction.next,
                            autofillHints: const [AutofillHints.email],
                            decoration: const InputDecoration(
                              labelText: 'Email',
                              prefixIcon: Icon(Icons.mail_outline),
                            ),
                            validator: emailValidator,
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _password,
                            autocorrect: false,
                            enableSuggestions: false,
                            textInputAction: _registering
                                ? TextInputAction.next
                                : TextInputAction.done,
                            autofillHints: [
                              _registering
                                  ? AutofillHints.newPassword
                                  : AutofillHints.password,
                            ],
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
                            validator: _passwordValidator,
                            onFieldSubmitted: _registering
                                ? null
                                : (_) => _submit(),
                          ),
                          if (_registering) ...[
                            const SizedBox(height: 14),
                            TextFormField(
                              controller: _confirmation,
                              obscureText: _hide,
                              textInputAction: TextInputAction.done,
                              decoration: const InputDecoration(
                                labelText: 'Ulangi kata sandi',
                                prefixIcon: Icon(Icons.lock_reset_outlined),
                              ),
                              validator: (value) => value != _password.text
                                  ? 'Konfirmasi kata sandi tidak sama'
                                  : null,
                              onFieldSubmitted: (_) => _submit(),
                            ),
                          ],
                          if (!_registering && !state.isDemo)
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton(
                                onPressed: _busy ? null : _resetPassword,
                                child: const Text('Lupa kata sandi?'),
                              ),
                            ),
                          const SizedBox(height: 18),
                          FilledButton.icon(
                            onPressed: _busy ? null : _submit,
                            icon: Icon(
                              _registering
                                  ? Icons.person_add_alt_1
                                  : Icons.arrow_forward_rounded,
                            ),
                            label: Text(
                              _busy
                                  ? 'Menghubungkan…'
                                  : _registering
                                  ? 'Daftar dan verifikasi email'
                                  : 'Masuk ke workspace',
                            ),
                          ),
                          if (!state.isDemo) ...[
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 14),
                              child: Row(
                                children: [
                                  Expanded(child: Divider()),
                                  Padding(
                                    padding: EdgeInsets.symmetric(horizontal: 12),
                                    child: Text(
                                      'atau',
                                      style: TextStyle(color: AppColors.muted),
                                    ),
                                  ),
                                  Expanded(child: Divider()),
                                ],
                              ),
                            ),
                            OutlinedButton.icon(
                              onPressed: _busy ? null : _googleLogin,
                              icon: const Icon(Icons.g_mobiledata, size: 28),
                              label: const Text('Lanjutkan dengan Google'),
                            ),
                            const SizedBox(height: 8),
                            TextButton(
                              onPressed: _busy
                                  ? null
                                  : () => setState(() {
                                      _registering = !_registering;
                                      _form.currentState?.reset();
                                    }),
                              child: Text(
                                _registering
                                    ? 'Sudah memiliki akun? Masuk'
                                    : 'Belum memiliki akun? Daftar',
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  if (state.isDemo)
                    const Center(
                      child: Text(
                        'MODE DEMO\nhr@talentara.demo / Demo123!\nData sementara; tidak terhubung ke Firebase.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          height: 1.6,
                          color: AppColors.muted,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  String? _passwordValidator(String? value) {
    if (value == null || value.isEmpty) return 'Wajib diisi';
    if (_registering && value.length < 8) return 'Minimal 8 karakter';
    return null;
  }

  Future<void> _submit() async {
    if (_busy || !_form.currentState!.validate()) return;
    final state = AppScope.of(context);
    setState(() => _busy = true);
    try {
      if (_registering) {
        await state.signUp(
          _name.text.trim(),
          _email.text.trim(),
          _password.text,
        );
      } else {
        await state.login(_email.text.trim(), _password.text);
      }
    } catch (error) {
      if (mounted) toast(context, error.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _googleLogin() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await AppScope.of(context).loginWithGoogle();
    } catch (error) {
      if (mounted) toast(context, error.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resetPassword() async {
    if (emailValidator(_email.text) != null) {
      toast(context, 'Isi email yang valid terlebih dahulu.');
      return;
    }
    setState(() => _busy = true);
    try {
      await AppScope.of(context).resetPassword(_email.text.trim());
      if (mounted) {
        toast(
          context,
          'Jika akun tersedia, petunjuk pemulihan akan dikirim ke email tersebut.',
        );
      }
    } catch (error) {
      if (mounted) toast(context, error.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}
