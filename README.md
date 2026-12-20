# Viki

A visual medication, body mass index (BMI) and measurement tracker for Android and iOS, built with Flutter.

- **Medicines**: reminders with "Taken" and "Snooze" buttons, flexible plans (weekdays, every few days, as needed), end date, pause, supply tracking and a home screen widget
- **BMI**: WHO adult classes, and the WHO 2007 BMI-for-age reference (boys/girls) for ages 5-19, with a plain explanation
- **Measurements**: weight with goal and healthy range, waist, blood pressure, glucose; metric or imperial
- **Family**: separate profiles on one device
- **Files**: PDF report for the doctor, backup and restore
- **Languages**: Turkish, English, German. Follows the device language, English otherwise
- **Private**: data stays on the device; an end-to-end encrypted Google backup is optional and off by default

No third-party packages are used; storage, notifications, files and the widget go through a small
native bridge. Notification buttons, files and the widget are Android only so far.

## Screenshots

| | | |
|:---:|:---:|:---:|
| <img src="store/play/en-US/kurumsal/en_1_overview.png" width="260" alt="Next medicine, low supply and BMI gauge"> | <img src="store/play/en-US/kurumsal/en_2_weight.png" width="260" alt="Weight chart with goal and healthy range"> | <img src="store/play/en-US/kurumsal/en_3_medicines.png" width="260" alt="Daily medicine list grouped by time of day"> |
| <img src="store/play/en-US/kurumsal/en_5_blood_pressure.png" width="260" alt="Blood pressure chart"> | <img src="store/play/tr-TR/kurumsal/tr_7_dark_theme.png" width="260" alt="Overview in Turkish, dark theme"> | <img src="store/play/de-DE/kurumsal/de_6_child.png" width="260" alt="Overview of a child in German"> |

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

Data stays on the device unless the user switches on the encrypted Google backup or saves a file. See the [privacy policy](PRIVACY.md).

## License

[MIT](LICENSE) © 2026 Emre Mumcu
