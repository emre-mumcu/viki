import 'package:material_ui/material_ui.dart';

import '../core/store.dart';
import '../widgets/common.dart';
import 'body_form.dart';

void _openForm(BuildContext context, BodyFormMode mode, [Person? p]) =>
    Navigator.push(context,
        MaterialPageRoute(builder: (_) => BodyFormPage(mode, person: p)));

/// App bar title that switches between people once there are several.
class PersonTitle extends StatelessWidget {
  const PersonTitle(this.title, {super.key});
  final String title;

  @override
  Widget build(BuildContext context) {
    final s = context.store;
    if (s.people.length < 2) return Text(title);
    return PopupMenuButton<Person>(
      tooltip: context.l.people,
      onSelected: s.selectPerson,
      itemBuilder: (_) => [
        for (final p in s.people)
          CheckedPopupMenuItem(
              value: p,
              checked: p == s.person,
              child: Text(displayName(context, p))),
      ],
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Flexible(
            child: Text(displayName(context, s.person),
                overflow: TextOverflow.ellipsis)),
        const Icon(Icons.arrow_drop_down),
      ]),
    );
  }
}

class PeoplePage extends StatelessWidget {
  const PeoplePage({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.l, s = context.store;
    return Scaffold(
      appBar: AppBar(title: Text(l.people), actions: [
        AddAction(l.add, onPressed: () => _openForm(context, BodyFormMode.add)),
      ]),
      body: PageList(children: [
        Card(
          child: Column(children: [
            for (final p in s.people)
              ListTile(
                leading: Icon(p == s.person
                    ? Icons.radio_button_checked
                    : Icons.radio_button_off),
                title: Text(displayName(context, p)),
                subtitle: p.bmi == null
                    ? null
                    : Text('${l.years(p.bmi!.ageYears)} · '
                        '${l.bmi} ${l.num(p.bmi!.bmi)}'),
                selected: p == s.person,
                onTap: () => s.selectPerson(p),
                trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                  IconButton(
                      tooltip: l.profile,
                      onPressed: () => _openForm(context, BodyFormMode.edit, p),
                      icon: const Icon(Icons.edit_outlined)),
                  if (s.people.length > 1)
                    IconButton(
                        tooltip: l.delete,
                        onPressed: () async {
                          if (await confirm(
                              context,
                              l.deletePerson(displayName(context, p)),
                              l.deletePersonSub)) {
                            s.removePerson(p);
                          }
                        },
                        icon: const Icon(Icons.delete_outline)),
                ]),
              ),
          ]),
        ),
      ]),
    );
  }
}
