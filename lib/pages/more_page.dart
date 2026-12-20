import 'package:material_ui/material_ui.dart';

import '../core/l10n.dart';
import '../core/models.dart';
import '../core/native.dart';
import '../core/store.dart';
import '../widgets/common.dart';
import '../widgets/reminder_settings.dart';
import 'about_page.dart';
import 'backup.dart';
import 'body_form.dart';
import 'license_page.dart';
import 'people_page.dart';

class MorePage extends StatelessWidget {
  const MorePage({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.l, s = context.store;
    void open(Widget page) =>
        Navigator.push(context, MaterialPageRoute(builder: (_) => page));

    Widget choice<T>(IconData icon, String title, T value,
            Map<T, String> options, ValueChanged<T> onPick) =>
        ListTile(
          leading: Icon(icon),
          title: Text(title),
          subtitle: Text(options[value]!),
          onTap: () async {
            // A record, because null ("device setting") is a valid choice.
            final picked = await showDialog<(T,)>(
                context: context,
                builder: (c) => SimpleDialog(title: Text(title), children: [
                      for (final o in options.entries)
                        ListTile(
                            contentPadding:
                                const EdgeInsets.symmetric(horizontal: 24),
                            title: Text(o.value),
                            selected: o.key == value,
                            trailing: o.key == value
                                ? const Icon(Icons.check)
                                : null,
                            onTap: () => Navigator.pop(c, (o.key,))),
                    ]));
            if (picked != null) onPick(picked.$1);
          },
        );

    return Scaffold(
      appBar: AppBar(title: Text(l.tabMore)),
      body: PageList(
          children: [
            Card(
              child: Column(children: [
                ListTile(
                    leading: const Icon(Icons.person_outline),
                    title: Text(l.profile),
                    onTap: () => open(const BodyFormPage(BodyFormMode.edit))),
                ListTile(
                    leading: const Icon(Icons.group_outlined),
                    title: Text(l.people),
                    subtitle: Text(l.peopleSub),
                    onTap: () => open(const PeoplePage())),
                ListTile(
                    leading: const Icon(Icons.calculate_outlined),
                    title: Text(l.calculator),
                    subtitle: Text(l.calculatorSub),
                    onTap: () =>
                        open(const BodyFormPage(BodyFormMode.calculator))),
              ]),
            ),
            const SizedBox(height: 12),
            Card(
              child: Column(children: [
                choice<String?>(Icons.language, l.language, s.language,
                    {null: l.system, ...L10n.languages}, (v) => s.set((s) => s.language = v)),
                choice<String>(
                    Icons.brightness_6_outlined,
                    l.theme,
                    s.theme,
                    {'system': l.system, 'light': l.light, 'dark': l.dark},
                    (v) => s.set((s) => s.theme = v)),
                choice<bool?>(
                    Icons.square_foot,
                    l.units,
                    s.imperial,
                    {null: l.system, false: l.metric, true: l.imperialUnits},
                    (v) => s.set((s) => s.imperial = v)),
                choice<bool>(
                    Icons.bloodtype_outlined,
                    l.vital(VitalKind.glucose),
                    s.mmol,
                    const {false: 'mg/dL', true: 'mmol/L'},
                    (v) => s.set((s) => s.mmol = v)),
              ]),
            ),
            const SizedBox(height: 12),
            const ReminderSettings(),
            const SizedBox(height: 12),
            if (Native.hasFiles) ...[
              Card(
                child: Column(children: [
                  ListTile(
                      leading: const Icon(Icons.picture_as_pdf_outlined),
                      title: Text(l.report),
                      subtitle: Text(l.reportSub),
                      onTap: () => saveReport(context)),
                  const CloudBackupTile(),
                  ListTile(
                      leading: const Icon(Icons.save_alt),
                      title: Text(l.backup),
                      subtitle: Text(l.backupSub),
                      onTap: () => saveBackup(context)),
                  ListTile(
                      leading: const Icon(Icons.settings_backup_restore),
                      title: Text(l.restore),
                      onTap: () => restoreBackup(context)),
                ]),
              ),
              const SizedBox(height: 12),
            ],
            Card(
              child: Column(children: [
                ListTile(
                    leading: const Icon(Icons.info_outline),
                    title: Text(l.about),
                    onTap: () => open(const AboutPage())),
                ListTile(
                    leading: const Icon(Icons.privacy_tip_outlined),
                    title: Text(l.privacyPolicy),
                    trailing: const Icon(Icons.open_in_new, size: 20),
                    onTap: () => openLink(context,
                        'github.com/emre-mumcu/viki/blob/main/PRIVACY.md')),
                ListTile(
                    leading: const Icon(Icons.balance),
                    title: Text(l.license),
                    onTap: () => open(const MitLicensePage())),
              ]),
            ),
            const SizedBox(height: 12),
            Card(
              child: ListTile(
                  leading: Icon(Icons.delete_outline,
                      color: Theme.of(context).colorScheme.error),
                  title: Text(l.wipe),
                  onTap: () async {
                    if (await confirm(context, l.wipe, l.wipeSub)) s.wipe();
                  }),
            ),
            const SizedBox(height: 16),
            Text('${l.privacy}\n${l.disclaimer}',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall),
          ]),
    );
  }
}
