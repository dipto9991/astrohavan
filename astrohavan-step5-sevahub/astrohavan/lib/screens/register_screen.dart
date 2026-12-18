import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../api.dart';
import '../l10n.dart';
import '../widgets.dart';
import 'home_screen.dart';

class RegisterScreen extends StatefulWidget {
  /// [signupToken] is set for email-code sign up; otherwise this is
  /// password/test mode and the user types their email and password here.
  const RegisterScreen({super.key, this.signupToken});
  final String? signupToken;

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _form = GlobalKey<FormState>();
  bool _consultant = false;
  String _speciality = 'horoscope';
  bool _busy = false;
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _values = <String, String>{};

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Widget _field(String key, {bool number = false, int? maxLength}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        keyboardType: number ? TextInputType.number : TextInputType.name,
        inputFormatters: [
          if (number) FilteringTextInputFormatter.digitsOnly,
          if (maxLength != null) LengthLimitingTextInputFormatter(maxLength),
        ],
        decoration: InputDecoration(labelText: tr(context, key)),
        onChanged: (v) => _values[key] = v.trim(),
        validator: (v) {
          final value = (v ?? '').trim();
          if (value.isEmpty) return tr(context, 'required');
          if (key == 'mobile' && value.length != 10) {
            return tr(context, 'mobileError');
          }
          return null;
        },
      ),
    );
  }

  Future<void> _submit() async {
    if (_busy || !_form.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      final details = <String, Object?>{
        'name': _values['name'],
        'mobile': _values['mobile'],
        'role': _consultant ? 'consultant' : 'user',
        if (_consultant) ...{
          'speciality': _speciality,
          'experience': int.parse(_values['experience']!),
          'fee': int.parse(_values['fee']!),
        },
      };
      if (widget.signupToken != null) {
        await register({...details, 'signupToken': widget.signupToken});
      } else {
        await passwordRegister({
          ...details,
          'email': _email.text.trim(),
          'password': _password.text,
        });
      }
      if (!mounted) return;
      if (_consultant) {
        await showDialog<void>(
          context: context,
          builder: (dialog) => AlertDialog(
            content: Text(tr(context, 'pending')),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialog),
                child: const Text('OK'),
              ),
            ],
          ),
        );
      }
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const HomeScreen()),
        (_) => false,
      );
    } on ApiError catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(tr(context, e.code))));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tr(context, 'register'))),
      body: PageBackground(
        child: Form(
          key: _form,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SegmentedButton<bool>(
                  segments: [
                    ButtonSegment(value: false, label: Text(tr(context, 'user'))),
                    ButtonSegment(value: true, label: Text(tr(context, 'consultant'))),
                  ],
                  selected: {_consultant},
                  onSelectionChanged: (v) => setState(() => _consultant = v.first),
                ),
                const SizedBox(height: 18),
                if (widget.signupToken == null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: TextFormField(
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      autocorrect: false,
                      decoration: InputDecoration(labelText: tr(context, 'email')),
                      validator: (v) => RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$')
                              .hasMatch((v ?? '').trim())
                          ? null
                          : tr(context, 'invalid_email'),
                    ),
                  ),
                _field('name'),
                _field('mobile', number: true, maxLength: 10),
                if (widget.signupToken == null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: TextFormField(
                      controller: _password,
                      obscureText: true,
                      decoration: InputDecoration(labelText: tr(context, 'password')),
                      validator: (v) => (v ?? '').length >= 6 && (v ?? '').length <= 100
                          ? null
                          : tr(context, 'weak_password'),
                    ),
                  ),
                if (_consultant) ...[
                  Text(tr(context, 'speciality')),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final key in const [
                        'horoscope', 'numerology', 'palmistry', 'vastu', 'tantra',
                        'rentcar', 'gardener', 'maid', 'electrician', 'plumber', 'painter'
                      ])
                        ChoiceChip(
                          label: Text(tr(context, key)),
                          selected: _speciality == key,
                          onSelected: (_) => setState(() => _speciality = key),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _field('experience', number: true, maxLength: 2),
                  _field('fee', number: true, maxLength: 5),
                ],
                GradientButton(label: tr(context, 'submit'), onTap: _submit),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
