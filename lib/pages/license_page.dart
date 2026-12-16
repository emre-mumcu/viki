import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/store.dart';
import '../widgets/common.dart';
import 'about_page.dart';

/// Shows the bundled LICENSE file of the repository.
class MitLicensePage extends StatelessWidget {
  const MitLicensePage({super.key});

  static final _text = rootBundle.loadString('LICENSE').then((s) => s
      .replaceAll('\r\n', '\n')
      // Join the fixed-width lines, keep the paragraphs.
      .split('\n\n')
      .map((p) => p.replaceAll('\n', ' ').trim())
      .join('\n\n'));

  @override
  Widget build(BuildContext context) {
    final l = context.l, t = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.license)),
      body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            Panel(
              child: Row(children: [
                Icon(Icons.balance, size: 40, color: t.colorScheme.primary),
                const SizedBox(width: 16),
                Expanded(child: Text(l.licenseNote)),
              ]),
            ),
            const SizedBox(height: 12),
            Panel(
              child: FutureBuilder(
                  future: _text,
                  builder: (_, s) => SelectableText(s.data ?? '',
                      style: t.textTheme.bodyMedium)),
            ),
            const SizedBox(height: 12),
            Card(
              child: ListTile(
                  leading: const Icon(Icons.widgets_outlined),
                  title: Text(l.otherLicenses),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => showLicensePage(
                      context: context,
                      applicationName: 'Viki',
                      applicationVersion: appVersion)),
            ),
          ]),
    );
  }
}
