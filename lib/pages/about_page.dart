import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/native.dart';
import '../core/store.dart';
import '../widgets/common.dart';

const appVersion = '1.0.0';

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.l, t = Theme.of(context), c = t.colorScheme;
    Widget link(IconData icon, String title, String address) => ListTile(
        leading: Icon(icon),
        title: Text(title),
        subtitle: Text(address),
        trailing: const Icon(Icons.open_in_new, size: 20),
        onTap: () async {
          final messenger = ScaffoldMessenger.of(context);
          try {
            await Native.openUrl('https://$address');
          } on PlatformException {
            // No browser: show the address instead.
            messenger.showSnackBar(SnackBar(content: Text(address)));
          }
        });
    return Scaffold(
      appBar: AppBar(title: Text(l.about)),
      body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            Panel(
              child: Column(children: [
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                      shape: BoxShape.circle, color: c.primary),
                  child: const CircleAvatar(
                      radius: 68,
                      backgroundColor: Colors.white,
                      backgroundImage: AssetImage('assets/profile.jpg')),
                ),
                const SizedBox(height: 16),
                Text('Emre Mumcu',
                    style: t.textTheme.headlineSmall
                        ?.copyWith(fontWeight: FontWeight.w700)),
                Text(l.aboutRole,
                    style:
                        t.textTheme.titleSmall?.copyWith(color: c.primary)),
                const SizedBox(height: 16),
                Text(l.aboutHello, textAlign: TextAlign.center),
                const SizedBox(height: 8),
                Text(l.aboutBio, textAlign: TextAlign.center),
              ]),
            ),
            const SizedBox(height: 12),
            Card(
              child: Column(children: [
                for (final (icon, name) in [
                  (Icons.lan_outlined, l.consulting),
                  (Icons.code, l.development),
                  (Icons.insights, l.analytics),
                ])
                  ListTile(
                      leading: Icon(icon, color: c.primary),
                      title: Text(name)),
              ]),
            ),
            const SizedBox(height: 12),
            Card(
              child: Column(children: [
                link(Icons.public, l.website, 'emre-mumcu.github.io'),
                link(Icons.folder_open, l.sourceCode,
                    'github.com/emre-mumcu/viki'),
              ]),
            ),
            const SizedBox(height: 12),
            Panel(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 4,
                  children: [
                    Text(l.references, style: t.textTheme.titleMedium),
                    const Text('WHO BMI classification (adults)'),
                    const Text('WHO Growth Reference 2007 (5-19)'),
                    const Text('Deurenberg et al. 1991 (body fat)'),
                    const Text('Mifflin-St Jeor 1990 (resting energy)'),
                  ]),
            ),
            const SizedBox(height: 16),
            Text('Viki · ${l.version} $appVersion\n© 2026 Emre Mumcu',
                textAlign: TextAlign.center, style: t.textTheme.bodySmall),
          ]),
    );
  }
}
