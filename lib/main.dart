import 'package:material_ui/material_ui.dart';

import 'core/l10n.dart';
import 'core/store.dart';
import 'core/theme.dart';
import 'pages/body_form.dart';
import 'pages/shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = AppStore();
  await store.load();
  runApp(VikiApp(store));
}

class VikiApp extends StatelessWidget {
  const VikiApp(this.store, {super.key});
  final AppStore store;

  @override
  Widget build(BuildContext context) => StoreScope(
        store: store,
        child: ListenableBuilder(
          listenable: store,
          builder: (context, _) => MaterialApp(
            title: 'Viki',
            debugShowCheckedModeBanner: false,
            theme: buildTheme(Brightness.light),
            darkTheme: buildTheme(Brightness.dark),
            themeMode: ThemeMode.values.byName(store.theme),
            locale: store.language == null ? null : Locale(store.language!),
            supportedLocales: L10n.supported,
            localeListResolutionCallback: (device, _) => L10n.resolve(device),
            localizationsDelegates: const [
              L10n.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            home: store.profile == null
                ? const BodyFormPage(BodyFormMode.onboarding)
                : const Shell(),
          ),
        ),
      );
}
