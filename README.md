# Viki

A visual body mass index (BMI), weight and medication tracker for Android and iOS, built with Flutter.

- **BMI by age and sex**: WHO adult classes, and the WHO 2007 BMI-for-age reference (boys/girls) for ages 5-19
- **Weight tracking**: chart, goal and history
- **Medication tracking**: daily schedule, adherence and local reminders
- **Languages**: Turkish, English, German. Follows the device language, English otherwise
- **Private**: all data stays on the device

No third-party packages are used; storage and notifications go through a small native bridge.

## Screenshots

| | | |
|:---:|:---:|:---:|
| <img src="store/play/en-US/kurumsal/en_1_overview.png" width="260" alt="BMI gauge, body figure and today's medicines"> | <img src="store/play/en-US/kurumsal/en_2_weight.png" width="260" alt="Weight chart with goal and healthy range"> | <img src="store/play/en-US/kurumsal/en_3_medicines.png" width="260" alt="Daily medicine list with weekly progress"> |
| <img src="store/play/en-US/kurumsal/en_5_calculator.png" width="260" alt="BMI calculator with sex, age, height and weight"> | <img src="store/play/tr-TR/kurumsal/tr_6_dark_theme.png" width="260" alt="Overview in Turkish, dark theme"> | <img src="store/play/de-DE/kurumsal/de_2_weight.png" width="260" alt="Weight page in German"> |

The screenshots show made-up sample data.

## Run

```
flutter pub get
flutter run
flutter build apk --release
```

Release builds are signed with the debug key. For Google Play, the bundle is signed with the upload
key outside this project; see [dev-note.md](dev-note.md) (Turkish).

The app icons are drawn by `tool/make_icons.ps1`.

## Medical note

Viki is for information only and does not replace professional medical advice.

## Privacy

All data stays on the device. See the [privacy policy](PRIVACY.md).

## License

[MIT](LICENSE) © 2026 Emre Mumcu
