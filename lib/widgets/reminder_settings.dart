import 'package:material_ui/material_ui.dart';

import '../core/native.dart';
import '../core/store.dart';

/// Reminder switch, plus the exact alarm permission where it is missing.
class ReminderSettings extends StatefulWidget {
  const ReminderSettings({super.key});
  @override
  State<ReminderSettings> createState() => _ReminderSettingsState();
}

class _ReminderSettingsState extends State<ReminderSettings> {
  late final AppLifecycleListener _lifecycle;
  bool _exact = true;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _check);
    _check();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _check() async {
    final exact = await Native.canRemindExactly();
    if (mounted) setState(() => _exact = exact);
  }

  Future<void> _toggle(bool on) async {
    final messenger = ScaffoldMessenger.of(context), l = context.l;
    context.store.setReminders(on);
    if (on && !await Native.requestNotifications()) {
      messenger.showSnackBar(SnackBar(content: Text(l.remindersDenied)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l, on = context.store.reminders;
    return Card(
      child: Column(children: [
        SwitchListTile(
            secondary: const Icon(Icons.notifications_outlined),
            title: Text(l.reminders),
            value: on,
            onChanged: _toggle),
        if (on && !_exact)
          ListTile(
              leading: const Icon(Icons.alarm),
              title: Text(l.exactAlarm),
              subtitle: Text(l.exactAlarmSub),
              onTap: Native.openExactSettings),
      ]),
    );
  }
}
