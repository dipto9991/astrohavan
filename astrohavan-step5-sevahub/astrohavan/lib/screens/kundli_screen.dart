import 'package:flutter/material.dart';
import '../api.dart';
import '../astro_names.dart';
import '../l10n.dart';
import '../widgets.dart';
import 'experts_screen.dart';
import 'kundli_chart.dart';

class KundliScreen extends StatefulWidget {
  const KundliScreen({super.key});

  @override
  State<KundliScreen> createState() => _KundliScreenState();
}

class _KundliScreenState extends State<KundliScreen> {
  final _name = TextEditingController();
  final _query = TextEditingController();
  DateTime? _date;
  TimeOfDay? _time;
  Place? _place;
  List<Place> _places = [];
  Map<String, dynamic>? _chart;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _query.dispose();
    super.dispose();
  }

  String _two(int n) => n.toString().padLeft(2, '0');

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } on ApiError catch (e) {
      if (mounted) showMessage(context, e.code);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _search() => _run(() async {
        final found = await searchPlaces(_query.text.trim());
        if (!mounted) return;
        setState(() {
          _places = found;
          _place = null;
        });
        if (found.isEmpty) showMessage(context, 'noPlace');
      });

  void _create() {
    final date = _date, time = _time, place = _place;
    if (date == null || time == null || place == null) {
      showMessage(context, 'required');
      return;
    }
    _run(() async {
      final chart = await fetchKundli(
          '${date.year}-${_two(date.month)}-${_two(date.day)}',
          '${_two(time.hour)}:${_two(time.minute)}',
          place);
      if (mounted) setState(() => _chart = chart);
    });
  }

  // A result must not stay on screen after the birth details change.
  void _change(VoidCallback update) => setState(() {
        update();
        _chart = null;
      });

  Future<void> _pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _date ?? DateTime(2000),
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
    );
    if (date != null && mounted) _change(() => _date = date);
  }

  Future<void> _pickTime() async {
    final time = await showTimePicker(
        context: context,
        initialTime: _time ?? const TimeOfDay(hour: 12, minute: 0));
    if (time != null && mounted) _change(() => _time = time);
  }

  List<Widget> _result(Map<String, dynamic> chart) {
    final planets = (chart['planets'] as List).cast<Map<String, dynamic>>();
    final ascendant = chart['ascendant'] as Map<String, dynamic>;
    final lagna = ascendant['sign'] as int;
    final moon = planets.firstWhere((p) => p['name'] == 'Moon');
    String sign(int i) => pick(context, signNames[i]);
    String star(Map<String, dynamic> p) =>
        '${pick(context, nakshatraNames[p['nakshatra'] as int])} (${p['pada']})';
    String day(String iso) => MaterialLocalizations.of(context)
        .formatCompactDate(DateTime.parse(iso).toLocal());
    final houses = [
      for (var h = 1; h <= 12; h++)
        [
          for (final p in planets)
            if (p['house'] == h) planetShort[p['name']]!
        ]
    ];

    return [
      const SizedBox(height: 20),
      Text(_name.text.trim(),
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
      Text('${tr(context, 'lagna')}: ${sign(lagna)}'),
      Text('${tr(context, 'rashi')}: ${sign(moon['sign'] as int)}'),
      Text('${tr(context, 'nakshatra')}: ${star(moon)}'),
      Text(tr(context, chart['manglik'] == true ? 'manglikYes' : 'manglikNo')),
      const SizedBox(height: 12),
      KundliChart(lagnaSign: lagna, houses: houses),
      const SizedBox(height: 12),
      for (final p in planets)
        ListTile(
          dense: true,
          title: Text(
              '${pick(context, planetNames[p['name']]!)}${p['retrograde'] == true ? ' (R)' : ''}'),
          subtitle: Text(
              '${sign(p['sign'] as int)} ${(p['degree'] as num).toStringAsFixed(2)}° · ${star(p)}'),
          trailing: Text('${tr(context, 'house')} ${p['house']}'),
        ),
      Text(tr(context, 'dasha'),
          style: const TextStyle(fontWeight: FontWeight.bold)),
      for (final d in (chart['dashas'] as List).cast<Map<String, dynamic>>())
        ListTile(
          dense: true,
          title: Text(pick(context, planetNames[d['lord']]!)),
          trailing:
              Text('${day(d['from'] as String)} - ${day(d['to'] as String)}'),
        ),
      GradientButton(
        label: tr(context, 'askAstrologer'),
        onTap: () => Navigator.of(context).push(MaterialPageRoute(
            builder: (_) => const ExpertsScreen(topic: 'horoscope'))),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final chart = _chart;
    return Scaffold(
      appBar: AppBar(title: Text(tr(context, 'horoscope'))),
      body: PageBackground(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: _name,
                decoration: InputDecoration(labelText: tr(context, 'name')),
              ),
              const SizedBox(height: 10),
              OutlinedButton(
                onPressed: _pickDate,
                child: Text(_date == null
                    ? tr(context, 'pickBirth')
                    : MaterialLocalizations.of(context)
                        .formatMediumDate(_date!)),
              ),
              OutlinedButton(
                onPressed: _pickTime,
                child: Text(_time == null
                    ? tr(context, 'birthTime')
                    : _time!.format(context)),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _query,
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => _search(),
                onChanged: (_) => _change(() {
                  _place = null;
                  _places = [];
                }),
                decoration: InputDecoration(
                  labelText: tr(context, 'birthPlace'),
                  suffixIcon: IconButton(
                      onPressed: _search, icon: const Icon(Icons.search)),
                ),
              ),
              for (final p in _places)
                ListTile(
                  dense: true,
                  title: Text('${p.name}, ${p.country}'),
                  subtitle: Text(
                      '${p.lat.toStringAsFixed(2)}, ${p.lon.toStringAsFixed(2)}'),
                  onTap: () => _change(() {
                    _place = p;
                    _places = [];
                    _query.text = '${p.name}, ${p.country}';
                  }),
                ),
              const SizedBox(height: 14),
              if (_busy)
                const Center(child: CircularProgressIndicator())
              else
                GradientButton(
                    label: tr(context, 'createKundli'), onTap: _create),
              if (chart != null) ..._result(chart),
              const SizedBox(height: 16),
              const Text('Places: GeoNames (CC BY 4.0)',
                  textAlign: TextAlign.center, style: TextStyle(fontSize: 11)),
            ],
          ),
        ),
      ),
    );
  }
}
