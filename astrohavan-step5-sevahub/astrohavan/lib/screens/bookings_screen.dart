import 'package:flutter/material.dart';
import '../api.dart';
import '../l10n.dart';
import '../widgets.dart';
import 'call_screen.dart';

class BookingsScreen extends StatelessWidget {
  const BookingsScreen({super.key});

  Future<(Me, List<Booking>)> _load() async =>
      (await fetchMe(), await fetchBookings());

  Future<void> _answer(
      BuildContext context, int id, bool accept, VoidCallback reload) async {
    try {
      await answerBooking(id, accept);
      reload();
    } on ApiError catch (e) {
      if (context.mounted) showMessage(context, e.code);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Loader<(Me, List<Booking>)>(
      load: _load,
      builder: (context, data, reload) {
        final (me, bookings) = data;
        final format = MaterialLocalizations.of(context);
        return [
          Text(tr(context, 'bookings'),
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          if (bookings.isEmpty)
            Padding(
              padding: const EdgeInsets.all(32),
              child: Center(child: Text(tr(context, 'noBookings'))),
            ),
          for (final b in bookings)
            Card(
              color: Colors.white,
              child: Column(
                children: [
                  ListTile(
                    title: Text('${b.name} · ${tr(context, b.topic)}'),
                    subtitle: Text(
                        '${format.formatMediumDate(b.startsAt)}, ${TimeOfDay.fromDateTime(b.startsAt).format(context)}'),
                    trailing: Text(tr(context, b.status)),
                  ),
                  if (b.status == 'accepted')
                    Padding(
                      padding: const EdgeInsets.all(8),
                      child: GradientButton(
                        label: tr(context, 'call'),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                              builder: (_) =>
                                  CallScreen(bookingId: b.id, name: b.name)),
                        ),
                      ),
                    ),
                  if (me.isConsultant && b.status == 'requested')
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                            onPressed: () =>
                                _answer(context, b.id, false, reload),
                            child: Text(tr(context, 'decline'))),
                        TextButton(
                            onPressed: () =>
                                _answer(context, b.id, true, reload),
                            child: Text(tr(context, 'accept'))),
                      ],
                    ),
                ],
              ),
            ),
        ];
      },
    );
  }
}
