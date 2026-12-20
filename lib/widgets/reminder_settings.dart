import 'package:material_ui/material_ui.dart';

import '../core/native.dart';
import '../core/store.dart';
import 'common.dart';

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
    context.store.set((s) => s.reminders = on);
    if (on && !await Native.requestNotifications()) {
      messenger.showSnackBar(SnackBar(content: Text(l.remindersDenied)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l, s = context.store, on = s.reminders;
    return Card(
      child: Column(children: [
        SwitchListTile(
            secondary: const Icon(Icons.notifications_outlined),
            title: Text(l.reminders),
            value: on,
            onChanged: _toggle),
        if (on && Native.hasFiles)
          SwitchListTile(
              secondary: const Icon(Icons.repeat),
              title: Text(l.repeatReminders),
              subtitle: Text(l.repeatRemindersSub),
              value: s.repeat,
              onChanged: (v) => s.set((s) => s.repeat = v)),
        if (on && !_exact)
          ListTile(
              leading: const Icon(Icons.alarm),
              title: Text(l.exactAlarm),
              subtitle: Text(l.exactAlarmSub),
              onTap: Native.openExactSettings),
        if (Native.hasFiles)
          ListTile(
              leading: const Icon(Icons.widgets_outlined),
              title: Text(l.widget),
              subtitle: Text(l.widgetSub),
              onTap: () async {
                if (!await Native.pinWidget() && context.mounted) {
                  showMessage(context, l.widgetManual);
                }
              }),
      ]),
    );
  }
}
