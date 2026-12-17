import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../api.dart';
import '../l10n.dart';
import '../widgets.dart';
import 'login_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _editFee(
      BuildContext context, int current, VoidCallback reload) async {
    var text = '$current';
    final fee = await showDialog<int>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(tr(context, 'fee')),
        content: TextFormField(
          initialValue: text,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(5),
          ],
          onChanged: (v) => text = v,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, int.tryParse(text)),
            child: const Text('OK'),
          ),
        ],
      ),
    );
    if (fee == null || !context.mounted) return;
    try {
      await updateFee(fee);
      reload();
    } on ApiError catch (e) {
      if (context.mounted) showMessage(context, e.code);
    }
  }

  Future<void> _logout(BuildContext context) async {
    await logout();
    if (!context.mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Padding(
            padding: EdgeInsets.only(top: 12), child: LanguageSwitcher()),
        Expanded(
          child: Loader<Me>(
            load: fetchMe,
            builder: (context, me, reload) => [
              ListTile(title: Text(me.name), subtitle: Text(me.email)),
              if (me.isConsultant) ...[
                ListTile(title: Text(tr(context, me.status ?? 'requested'))),
                ListTile(
                  title: Text('₹${me.fee} / min'),
                  trailing: const Icon(Icons.edit),
                  onTap: () => _editFee(context, me.fee ?? 0, reload),
                ),
              ],
            ],
          ),
        ),
        TextButton(
            onPressed: () => _logout(context),
            child: Text(tr(context, 'logout'))),
      ],
    );
  }
}
