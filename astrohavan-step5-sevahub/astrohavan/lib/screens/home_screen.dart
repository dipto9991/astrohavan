import 'package:flutter/material.dart';
import '../data.dart';
import '../l10n.dart';
import '../theme.dart';
import '../widgets.dart';
import 'bookings_screen.dart';
import 'experts_screen.dart';
import 'kundli_screen.dart';
import 'profile_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tab = 0;

  void _open(String topic) {
    Navigator.of(context).push(
      MaterialPageRoute(
          builder: (_) => topic == 'horoscope'
              ? const KundliScreen()
              : ExpertsScreen(topic: topic)),
    );
  }

  Widget _home() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Row(
          children: [
            Expanded(
              child: Text('AstroHavan',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            ),
            LanguageSwitcher(),
          ],
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: kSunGradient,
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(tr(context, 'today'),
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              Text(tr(context, 'todaySub')),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Text(tr(context, 'services'),
            style: const TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        GridView.count(
          crossAxisCount: 3,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 0.95,
          children: [
            for (final (key, icon) in services)
              Material(
                color: Colors.white,
                shape: RoundedRectangleBorder(
                  side: const BorderSide(color: kBorder),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () => _open(key),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CircleAvatar(
                        backgroundColor: const Color(0xFFFFC233),
                        foregroundColor: kInk,
                        child: Text('$icon︎'),
                      ),
                      const SizedBox(height: 6),
                      Text(tr(context, key),
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          style: const TextStyle(fontSize: 12)),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _consult() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(tr(context, 'consult'),
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        for (final (key, icon) in services)
          Card(
            color: Colors.white,
            child: ListTile(
              leading: Text('$icon︎', style: const TextStyle(fontSize: 22)),
              title: Text(tr(context, key)),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => key == 'horoscope'
                  ? Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => ExpertsScreen(topic: key)))
                  : _open(key),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: PageBackground(
        child: switch (_tab) {
          0 => _home(),
          1 => _consult(),
          2 => const BookingsScreen(),
          _ => const ProfileScreen(),
        },
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: [
          NavigationDestination(
              icon: const Icon(Icons.home_outlined), label: tr(context, 'home')),
          NavigationDestination(
              icon: const Icon(Icons.forum_outlined),
              label: tr(context, 'consultNav')),
          NavigationDestination(
              icon: const Icon(Icons.event_outlined),
              label: tr(context, 'bookings')),
          NavigationDestination(
              icon: const Icon(Icons.person_outline),
              label: tr(context, 'profile')),
        ],
      ),
    );
  }
}
