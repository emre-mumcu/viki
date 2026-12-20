import 'package:material_ui/material_ui.dart';

import '../core/models.dart';
import '../core/native.dart';
import '../core/report.dart';
import '../core/store.dart';
import '../widgets/common.dart';

Future<void> _save(BuildContext context, Future<bool> Function() save) async {
  final l = context.l;
  try {
    if (await save() && context.mounted) showMessage(context, l.saved);
  } catch (e) {
    debugPrint('File not saved: $e');
    if (context.mounted) showMessage(context, l.fileError);
  }
}

Future<void> saveBackup(BuildContext context) async {
  final s = context.store, l = context.l;
  if (!await confirm(context, l.backup, l.backupWarning,
          action: l.continueAction) ||
      !context.mounted) {
    return;
  }
  await _save(
      context,
      () => Native.saveText('viki-${dayKey(DateTime.now())}.json',
          'application/json', s.backup()));
}

Future<void> saveReport(BuildContext context) {
  final p = context.store.person, l = context.l;
  final material = MaterialLocalizations.of(context);
  return _save(
      context,
      () => Native.savePdf(
          'viki-${dayKey(DateTime.now())}.pdf',
          buildReport(p, l,
              date: material.formatShortDate,
              time: (minutes) => material.formatTimeOfDay(
                  TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60),
                  alwaysUse24HourFormat:
                      MediaQuery.alwaysUse24HourFormatOf(context)))));
}

Future<void> restoreBackup(BuildContext context) async {
  final s = context.store, l = context.l;
  final messenger = ScaffoldMessenger.of(context);
  void say(String text) =>
      messenger.showSnackBar(SnackBar(content: Text(text)));
  String? data;
  try {
    data = await Native.openText();
  } catch (e) {
    debugPrint('File not read: $e');
    say(l.fileError);
  }
  if (data == null || !context.mounted) return;
  if (s.people.isNotEmpty &&
      !await confirm(context, l.restore, l.restoreWarning,
          action: l.continueAction)) {
    return;
  }
  try {
    s.restore(data);
    say(l.restored);
  } catch (e) {
    debugPrint('Not a backup: $e');
    say(l.badBackup);
  }
}

/// Switch for the encrypted backup that Android makes by itself.
class CloudBackupTile extends StatelessWidget {
  const CloudBackupTile({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.l, s = context.store;
    return SwitchListTile(
        secondary: const Icon(Icons.cloud_upload_outlined),
        title: Text(l.cloud),
        subtitle: Text(l.cloudSub),
        value: s.cloud,
        onChanged: (on) async {
          s.set((s) => s.cloud = on);
          final possible = !on || await Native.canBackUp();
          if (!context.mounted) return;
          showMessage(
              context,
              !on
                  ? l.cloudOff
                  : possible
                      ? l.cloudOn
                      : l.cloudNotPossible);
        });
  }
}
