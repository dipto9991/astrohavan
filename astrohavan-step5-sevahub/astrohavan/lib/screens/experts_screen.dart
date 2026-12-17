import 'package:flutter/material.dart';
import '../api.dart';
import '../l10n.dart';
import '../theme.dart';
import '../widgets.dart';
import 'numerology_screen.dart';

class ExpertsScreen extends StatelessWidget {
  const ExpertsScreen({super.key, required this.topic});
  final String topic;

  Future<void> _book(BuildContext context, Expert expert) async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: now,
      lastDate: now.add(const Duration(days: 45)),
    );
    if (date == null || !context.mounted) return;
    final time = await showTimePicker(
        context: context, initialTime: TimeOfDay.fromDateTime(now));
    if (time == null || !context.mounted) return;
    final startsAt =
        DateTime(date.year, date.month, date.day, time.hour, time.minute);
    if (!startsAt.isAfter(DateTime.now())) {
      showMessage(context, 'pastTime');
      return;
    }
    try {
      await createBooking(expert.id, topic, startsAt);
      if (context.mounted) showMessage(context, 'booked');
    } on ApiError catch (e) {
      if (context.mounted) showMessage(context, e.code);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
          title: Text('${tr(context, topic)} · ${tr(context, 'experts')}')),
      body: PageBackground(
        child: Loader<List<Expert>>(
          load: () => fetchExperts(topic),
          builder: (context, experts, _) => [
            if (topic == 'numerology')
              OutlinedButton(
                onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => const NumerologyScreen())),
                child: Text(tr(context, 'lifePath')),
              ),
            if (experts.isEmpty)
              Padding(
                padding: const EdgeInsets.all(32),
                child: Center(child: Text(tr(context, 'noExperts'))),
              ),
            for (final e in experts)
              Card(
                color: Colors.white,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(e.name,
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold)),
                      Text(
                          '${tr(context, e.speciality)} · ${tr(context, 'experience')}: ${e.experience}',
                          style: const TextStyle(color: kMuted)),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(child: Text('₹${e.feePerMinute} / min')),
                          GradientButton(
                              label: tr(context, 'book'),
                              onTap: () => _book(context, e)),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
