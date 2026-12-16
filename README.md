# Viki

A visual body mass index (BMI), weight and medication tracker for Android and iOS, built with Flutter.

- **BMI by age and sex**: WHO adult classes, and the WHO 2007 BMI-for-age reference (boys/girls) for ages 5-19
- **Weight tracking**: chart, goal and history
- **Medication tracking**: daily schedule, adherence and local reminders
- **Languages**: Turkish, English, German. Follows the device language, English otherwise
- **Private**: all data stays on the device

No third-party packages are used; storage and notifications go through a small native bridge.

## Screenshots

| Overview | Weight | Medicines |
|:---:|:---:|:---:|
| <img src="docs/screenshots/overview.png" width="240" alt="BMI gauge, body figure and today's medicines"> | <img src="docs/screenshots/weight.png" width="240" alt="Weight chart with goal and healthy range"> | <img src="docs/screenshots/medicines.png" width="240" alt="Daily medicine list with weekly progress"> |
| **BMI calculator** | **Dark theme, Turkish** | **Dark theme, German** |
| <img src="docs/screenshots/calculator.png" width="240" alt="BMI calculator with sex, age, height and weight"> | <img src="docs/screenshots/dark_tr.png" width="240" alt="Overview in Turkish, dark theme"> | <img src="docs/screenshots/dark_de.png" width="240" alt="Weight page in German, dark theme"> |

The screenshots show made-up sample data.

## Run

```
flutter pub get
flutter run
flutter build apk --release
```

For a Google Play release, create the upload key once with `tool/make_keystore.ps1`, then run
`flutter build appbundle --release`. Without a key, release builds use the debug key.

The app icons are drawn by `tool/make_icons.ps1`.

## Medical note

Viki is for information only and does not replace professional medical advice.

## Privacy

All data stays on the device. See the [privacy policy](PRIVACY.md).

## License

[MIT](LICENSE) © 2026 Emre Mumcu
