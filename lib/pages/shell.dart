import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../core/models.dart';
import '../core/store.dart';
import 'home_page.dart';
import 'measures_page.dart';
import 'meds_page.dart';
import 'more_page.dart';

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _tab = 0;
  late final AppLifecycleListener _lifecycle;
  late final Timer _clock;
  ValueNotifier<bool>? _saveFailed;

  @override
  void initState() {
    super.initState();
    // "Today" may have changed while the app was in the background.
    _lifecycle = AppLifecycleListener(onResume: () {
      setState(() {});
      context.store.drainInbox();
    });
    // Moves on to the next dose and the next day while the app stays open.
    _clock =
        Timer.periodic(const Duration(minutes: 1), (_) => setState(() {}));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _saveFailed ??= context.store.saveFailed..addListener(_reportSave);
  }

  @override
  void dispose() {
    _clock.cancel();
    _lifecycle.dispose();
    _saveFailed?.removeListener(_reportSave);
    super.dispose();
  }

  void _reportSave() {
    if (_saveFailed!.value) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(context.l.storageError)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    void open(int i) => setState(() => _tab = i);
    NavigationDestination tab(IconData icon, IconData active, String label) =>
        NavigationDestination(
            icon: Icon(icon), selectedIcon: Icon(active), label: label);
    return Scaffold(
      // Pages that show "today" are not const, so they rebuild on resume.
      body: switch (_tab) {
        0 => HomePage(openTab: open),
        1 => const MeasuresPage(),
        2 => MedsPage(key: ValueKey(dayOf(DateTime.now()))),
        _ => const MorePage(),
      },
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: open,
        destinations: [
          tab(Icons.speed_outlined, Icons.speed, l.tabHome),
          tab(Icons.show_chart, Icons.show_chart, l.tabWeight),
          tab(Icons.medication_outlined, Icons.medication, l.tabMeds),
          tab(Icons.settings_outlined, Icons.settings, l.tabMore),
        ],
      ),
    );
  }
}
