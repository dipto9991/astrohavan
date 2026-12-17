import 'package:flutter/material.dart';
import '../l10n.dart';
import '../numerology.dart';
import '../widgets.dart';

class NumerologyScreen extends StatefulWidget {
  const NumerologyScreen({super.key});

  @override
  State<NumerologyScreen> createState() => _NumerologyScreenState();
}

class _NumerologyScreenState extends State<NumerologyScreen> {
  int? _number;

  Future<void> _pick() async {
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime(2000),
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
    );
    if (date != null && mounted) {
      setState(() => _number = lifePathNumber(date));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tr(context, 'lifePath'))),
      body: PageBackground(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_number != null)
                Text('$_number',
                    style: const TextStyle(
                        fontSize: 96, fontWeight: FontWeight.bold)),
              GradientButton(label: tr(context, 'pickBirth'), onTap: _pick),
            ],
          ),
        ),
      ),
    );
  }
}
