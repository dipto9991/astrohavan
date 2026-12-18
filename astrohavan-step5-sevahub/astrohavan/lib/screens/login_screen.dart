import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../api.dart';
import '../l10n.dart';
import '../widgets.dart';
import 'home_screen.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _code = TextEditingController();
  final _password = TextEditingController();
  bool _otpMode = false; // default is password login (test mode)
  bool _sent = false;
  bool _busy = false;

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } on ApiError catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(tr(context, e.code))));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _passwordLogin() {
    if (!_form.currentState!.validate()) return;
    _run(() async {
      await passwordLogin(_email.text.trim(), _password.text);
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const HomeScreen()));
    });
  }

  void _createAccount() {
    // Only the email needs to be valid to move on to Register; the password
    // (if any) is entered on the register screen itself, so this must not
    // reuse the login form's password validation.
    final email = _email.text.trim();
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(tr(context, 'invalid_email'))));
      return;
    }
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => RegisterScreen(email: email),
    ));
  }

  void _sendCode() {
    if (!_form.currentState!.validate()) return;
    _run(() async {
      await requestOtp(_email.text.trim());
      if (mounted) setState(() => _sent = true);
    });
  }

  void _verify() {
    if (!_form.currentState!.validate()) return;
    _run(() async {
      final email = _email.text.trim();
      final signupToken = await verifyOtp(email, _code.text);
      if (!mounted) return;
      Navigator.of(context).pushReplacement(MaterialPageRoute(
        builder: (_) => signupToken == null
            ? const HomeScreen()
            : RegisterScreen(signupToken: signupToken),
      ));
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: PageBackground(
        child: Form(
          key: _form,
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              const Center(child: LanguageSwitcher()),
              const SizedBox(height: 48),
              const Text('AstroHavan',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 34, fontWeight: FontWeight.bold)),
              Text(tr(context, 'welcome'), textAlign: TextAlign.center),
              const SizedBox(height: 32),
              TextFormField(
                controller: _email,
                enabled: !(_otpMode && _sent),
                keyboardType: TextInputType.emailAddress,
                autocorrect: false,
                decoration: InputDecoration(labelText: tr(context, 'email')),
                validator: (v) => RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$')
                        .hasMatch((v ?? '').trim())
                    ? null
                    : tr(context, 'invalid_email'),
              ),
              if (!_otpMode) ...[
                const SizedBox(height: 14),
                TextFormField(
                  controller: _password,
                  obscureText: true,
                  decoration: InputDecoration(labelText: tr(context, 'password')),
                  validator: (v) => (v ?? '').length >= 6 && (v ?? '').length <= 100
                      ? null
                      : tr(context, 'weak_password'),
                ),
              ],
              if (_otpMode && _sent) ...[
                const SizedBox(height: 14),
                TextFormField(
                  controller: _code,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(6),
                  ],
                  decoration: InputDecoration(labelText: tr(context, 'code')),
                  validator: (v) => (v ?? '').length == 6
                      ? null
                      : tr(context, 'invalid_code'),
                ),
              ],
              const SizedBox(height: 20),
              if (_busy)
                const Center(child: CircularProgressIndicator())
              else if (!_otpMode) ...[
                GradientButton(
                  label: tr(context, 'login'),
                  onTap: _passwordLogin,
                ),
                TextButton(
                  onPressed: _createAccount,
                  child: Text(tr(context, 'register')),
                ),
              ] else
                GradientButton(
                  label: tr(context, _sent ? 'login' : 'sendOtp'),
                  onTap: _sent ? _verify : _sendCode,
                ),
              if (_otpMode && _sent)
                TextButton(
                  onPressed: () => setState(() {
                    _sent = false;
                    _code.clear();
                  }),
                  child: Text(tr(context, 'changeEmail')),
                ),
              TextButton(
                onPressed: () => setState(() {
                  _otpMode = !_otpMode;
                  _sent = false;
                  _code.clear();
                }),
                child: Text(tr(context, _otpMode ? 'usePassword' : 'useOtp')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
