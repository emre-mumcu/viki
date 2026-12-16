import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'bmi.dart';
import 'models.dart';

/// App texts in Turkish, English and German, side by side so that a text can
/// never be missing in one language.
class L10n {
  const L10n(this.lang);
  final String lang;

  static const languages = {'tr': 'Türkçe', 'en': 'English', 'de': 'Deutsch'};
  static const supported = [Locale('en'), Locale('tr'), Locale('de')];
  static const LocalizationsDelegate<L10n> delegate = _Delegate();

  static L10n of(BuildContext c) => Localizations.of<L10n>(c, L10n)!;

  /// The device language if it is supported, English otherwise.
  static Locale resolve(List<Locale>? device) {
    final code =
        device == null || device.isEmpty ? 'en' : device.first.languageCode;
    return Locale(languages.containsKey(code) ? code : 'en');
  }

  String _t(String tr, String en, String de) =>
      switch (lang) { 'tr' => tr, 'de' => de, _ => en };

  String num(double v, [int digits = 1]) {
    final s = v.toStringAsFixed(digits);
    return lang == 'en' ? s : s.replaceAll('.', ',');
  }

  String kg(double v) => '${num(v)} kg';
  String percent(double v) => _t('%${num(v, 0)}', '${num(v, 0)}%', '${num(v, 0)} %');

  // General
  String get save => _t('Kaydet', 'Save', 'Speichern');
  String get cancel => _t('Vazgeç', 'Cancel', 'Abbrechen');
  String get delete => _t('Sil', 'Delete', 'Löschen');
  String get remove => _t('Kaldır', 'Remove', 'Entfernen');
  String get decrease => _t('Azalt', 'Decrease', 'Verringern');
  String get increase => _t('Artır', 'Increase', 'Erhöhen');
  String get today => _t('Bugün', 'Today', 'Heute');
  String get tabHome => _t('Özet', 'Overview', 'Übersicht');
  String get tabWeight => _t('Kilo', 'Weight', 'Gewicht');
  String get tabMeds => _t('İlaçlar', 'Medicines', 'Medikamente');
  String get tabMore => _t('Diğer', 'More', 'Mehr');
  String get storageError => _t(
      'Veriler kaydedilemedi. Cihazda boş alan olduğundan emin olun.',
      'Your data could not be saved. Check that the device has free space.',
      'Daten konnten nicht gespeichert werden. Bitte freien Speicher prüfen.');

  // Profile and calculator
  String get welcome =>
      _t('Viki\'ye hoş geldiniz', 'Welcome to Viki', 'Willkommen bei Viki');
  String get welcomeSub => _t(
      'Vücut kitle endeksiniz yaşınıza ve cinsiyetinize göre değerlendirilir.',
      'Your body mass index is assessed for your age and sex.',
      'Dein Body-Mass-Index wird nach Alter und Geschlecht bewertet.');
  String get start => _t('Başla', 'Get started', 'Los geht\'s');
  String get profile => _t('Profil', 'Profile', 'Profil');
  String get calculator => _t('VKİ hesaplayıcı', 'BMI calculator', 'BMI-Rechner');
  String get calculatorSub => _t(
      'Başka biri için hesaplayın, kaydedilmez',
      'Calculate for someone else, nothing is saved',
      'Für andere berechnen, ohne zu speichern');
  String get male => _t('Erkek', 'Male', 'Männlich');
  String get female => _t('Kadın', 'Female', 'Weiblich');
  String get birthDate => _t('Doğum tarihi', 'Date of birth', 'Geburtsdatum');
  String get age => _t('Yaş', 'Age', 'Alter');
  String years(int n) => _t('$n yaş', '$n years', '$n Jahre');
  String get height => _t('Boy', 'Height', 'Größe');
  String get weight => _t('Kilo', 'Weight', 'Gewicht');

  // BMI
  String get bmi => _t('VKİ', 'BMI', 'BMI');
  String zone(BmiZone z, {required bool child}) => switch (z) {
        BmiZone.severeThin =>
          _t('Aşırı zayıf', 'Severely underweight', 'Starkes Untergewicht'),
        BmiZone.thin => _t('Zayıf', 'Underweight', 'Untergewicht'),
        BmiZone.normal => _t('Sağlıklı kilo', 'Healthy weight', 'Normalgewicht'),
        BmiZone.overweight => _t('Fazla kilolu', 'Overweight', 'Übergewicht'),
        BmiZone.obese1 => child
            ? _t('Obezite', 'Obesity', 'Adipositas')
            : _t('Obezite (1. derece)', 'Obesity class I', 'Adipositas Grad I'),
        BmiZone.obese2 =>
          _t('Obezite (2. derece)', 'Obesity class II', 'Adipositas Grad II'),
        BmiZone.obese3 =>
          _t('Obezite (3. derece)', 'Obesity class III', 'Adipositas Grad III'),
      };
  String get healthyRange =>
      _t('Sağlıklı aralık', 'Healthy range', 'Gesunder Bereich');
  String get toHealthy => _t(
      'Sağlıklı aralığa fark', 'To healthy range', 'Bis zum gesunden Bereich');
  String get inRange => _t('Aralıkta', 'In range', 'Im Bereich');
  String get bodyFat =>
      _t('Tahmini vücut yağı', 'Estimated body fat', 'Geschätzter Körperfettanteil');
  String get bmr => _t('Bazal metabolizma', 'Resting energy', 'Grundumsatz');
  String get perDay => _t('kcal/gün', 'kcal/day', 'kcal/Tag');
  String get percentile => _t('Persentil', 'Percentile', 'Perzentile');
  String get childNote => _t(
      'Değerlendirme, WHO 5-19 yaş büyüme referansına göre yaşa ve cinsiyete özeldir.',
      'Assessed for age and sex with the WHO growth reference for 5-19 years.',
      'Nach Alter und Geschlecht bewertet, gemäß WHO-Wachstumsreferenz für 5-19 Jahre.');
  String get adultNote => _t(
      'Yetişkinlerde WHO sınırları her iki cinsiyet için aynıdır. Yağ oranı ve bazal metabolizma yaşa ve cinsiyete göre hesaplanır.',
      'WHO limits for adults are the same for both sexes. Body fat and resting energy are calculated for age and sex.',
      'Die WHO-Grenzen für Erwachsene gelten für beide Geschlechter. Körperfett und Grundumsatz werden nach Alter und Geschlecht berechnet.');
  String get seniorNote => _t(
      '65 yaş üstünde biraz daha yüksek bir VKİ genellikle kabul edilebilir. Hedefinizi doktorunuzla belirleyin.',
      'Over 65, a slightly higher BMI is often acceptable. Set your goal with your doctor.',
      'Ab 65 ist ein etwas höherer BMI oft akzeptabel. Lege dein Ziel ärztlich fest.');
  String get disclaimer => _t(
      'Viki bilgilendirme amaçlıdır, tıbbi tavsiye yerine geçmez. VKİ hamilelikte ve yoğun kas kütlesinde yanıltıcı olabilir.',
      'Viki is for information only and does not replace medical advice. BMI can mislead during pregnancy or with high muscle mass.',
      'Viki dient nur zur Information und ersetzt keine ärztliche Beratung. In der Schwangerschaft oder bei viel Muskelmasse kann der BMI täuschen.');

  // Weight
  String get addWeight => _t('Kilo ekle', 'Add weight', 'Gewicht eintragen');
  String get date => _t('Tarih', 'Date', 'Datum');
  String get history => _t('Geçmiş', 'History', 'Verlauf');
  String get goal => _t('Hedef', 'Goal', 'Ziel');
  String get setGoal => _t('Hedef belirle', 'Set a goal', 'Ziel festlegen');
  String get goalReached =>
      _t('Hedefe ulaştınız!', 'Goal reached!', 'Ziel erreicht!');
  String toGoal(String kg) =>
      _t('Hedefe $kg kaldı', '$kg to go', 'Noch $kg bis zum Ziel');
  String get change => _t('Değişim', 'Change', 'Veränderung');
  String get lowest => _t('En düşük', 'Lowest', 'Niedrigstes');
  String get highest => _t('En yüksek', 'Highest', 'Höchstes');
  String get month1 => _t('1 ay', '1 month', '1 Monat');
  String get month3 => _t('3 ay', '3 months', '3 Monate');
  String get year1 => _t('1 yıl', '1 year', '1 Jahr');
  String get all => _t('Tümü', 'All', 'Alle');
  String get noWeightInRange => _t('Bu dönemde kayıt yok',
      'No entries in this period', 'Keine Einträge in diesem Zeitraum');

  // Medicines
  String get addMed => _t('İlaç ekle', 'Add medicine', 'Medikament hinzufügen');
  String get editMed =>
      _t('İlacı düzenle', 'Edit medicine', 'Medikament bearbeiten');
  String get noMeds =>
      _t('Henüz ilaç eklemediniz', 'No medicines yet', 'Noch keine Medikamente');
  String get noMedsSub => _t(
      'İlaçlarınızı ekleyin, saati gelince hatırlatalım.',
      'Add your medicines and get a reminder when they are due.',
      'Füge deine Medikamente hinzu und lass dich rechtzeitig erinnern.');
  String get noDoses => _t('Bu gün için ilaç yok',
      'Nothing scheduled for this day', 'Für diesen Tag ist nichts geplant');
  String get allTaken => _t('Hepsi alındı', 'All taken', 'Alles eingenommen');
  String taken(int a, int b) =>
      _t('$a / $b alındı', '$a of $b taken', '$a von $b eingenommen');
  String get myMeds => _t('İlaç listem', 'My medicines', 'Meine Medikamente');
  String get medName => _t('İlaç adı', 'Medicine name', 'Name des Medikaments');
  String get medDose => _t('Doz (örn. 1 tablet, 500 mg)',
      'Dose (e.g. 1 tablet, 500 mg)', 'Dosis (z. B. 1 Tablette, 500 mg)');
  String get medForm => _t('Tür', 'Form', 'Form');
  String form(MedForm f) => switch (f) {
        MedForm.pill => _t('Tablet', 'Tablet', 'Tablette'),
        MedForm.syrup => _t('Şurup', 'Syrup', 'Saft'),
        MedForm.injection => _t('İğne', 'Injection', 'Spritze'),
        MedForm.drops => _t('Damla', 'Drops', 'Tropfen'),
        MedForm.other => _t('Diğer', 'Other', 'Andere'),
      };
  String get color => _t('Renk', 'Color', 'Farbe');
  String get times => _t('Saatler', 'Times', 'Uhrzeiten');
  String get addTime => _t('Saat ekle', 'Add time', 'Uhrzeit hinzufügen');
  String get days => _t('Günler', 'Days', 'Tage');
  String get everyDay => _t('Her gün', 'Every day', 'Täglich');
  String weekday(int d) => switch (lang) {
        'tr' => const ['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'],
        'de' => const ['Mo', 'Di', 'Mi', 'Do', 'Fr', 'Sa', 'So'],
        _ => const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'],
      }[d - 1];
  String get needName =>
      _t('İlaç adını yazın', 'Enter a name', 'Bitte einen Namen eingeben');
  String deleteMed(String n) => _t('$n silinsin mi?', 'Delete $n?', '$n löschen?');
  String get deleteMedSub => _t('Alım geçmişi de silinir.',
      'Its intake history is deleted too.', 'Der Einnahmeverlauf wird ebenfalls gelöscht.');
  String reminderTitle(String n) =>
      _t('İlaç zamanı: $n', 'Time for $n', 'Zeit für $n');
  String get reminderBody => _t('Aldığınızda Viki\'de işaretleyin.',
      'Mark it in Viki once taken.', 'Nach der Einnahme in Viki abhaken.');

  // More
  String get reminders =>
      _t('İlaç hatırlatıcıları', 'Medicine reminders', 'Medikamenten-Erinnerungen');
  String get remindersDenied => _t(
      'Bildirim izni kapalı. Cihaz ayarlarından açabilirsiniz.',
      'Notifications are blocked. You can allow them in the device settings.',
      'Mitteilungen sind blockiert. Du kannst sie in den Geräteeinstellungen erlauben.');
  String get exactAlarm =>
      _t('Tam saatinde hatırlat', 'Remind exactly on time', 'Pünktlich erinnern');
  String get exactAlarmSub => _t(
      'İzin verilmezse hatırlatmalar gecikebilir. İzin vermek için dokunun.',
      'Without this permission reminders can be late. Tap to allow.',
      'Ohne diese Berechtigung können Erinnerungen verspätet kommen. Zum Erlauben tippen.');
  String get language => _t('Dil', 'Language', 'Sprache');
  String get system => _t('Cihaz ayarı', 'Device setting', 'Geräteeinstellung');
  String get theme => _t('Tema', 'Theme', 'Design');
  String get light => _t('Açık', 'Light', 'Hell');
  String get dark => _t('Koyu', 'Dark', 'Dunkel');
  String get wipe => _t('Tüm verileri sil', 'Delete all data', 'Alle Daten löschen');
  String get wipeSub => _t(
      'Profil, kilo ve ilaç kayıtlarınız kalıcı olarak silinir. Bu işlem geri alınamaz.',
      'Your profile, weight and medicine records are permanently deleted. This cannot be undone.',
      'Profil, Gewichts- und Medikamentendaten werden dauerhaft gelöscht. Das kann nicht rückgängig gemacht werden.');
  String get privacy => _t('Verileriniz yalnızca bu cihazda saklanır.',
      'Your data stays on this device only.', 'Deine Daten bleiben nur auf diesem Gerät.');
  String get privacyPolicy =>
      _t('Gizlilik politikası', 'Privacy policy', 'Datenschutzerklärung');
  String get about => _t('Hakkında', 'About', 'Über');
  String get license => _t('MIT Lisansı', 'MIT License', 'MIT-Lizenz');
  String get licenseNote => _t(
      'Viki açık kaynaklıdır. Lisansın geçerli metni İngilizcedir.',
      'Viki is open source under the following license.',
      'Viki ist Open Source. Maßgeblich ist der englische Lizenztext.');
  String get otherLicenses => _t('Açık kaynak bileşenler',
      'Open source components', 'Open-Source-Komponenten');

  // About (from emre-mumcu.github.io)
  String get aboutRole =>
      _t('tasarım & geliştirme', 'design & development', 'design & entwicklung');
  String get aboutHello => _t('Herkese merhaba, benim adım Emre.',
      'Hello everyone, I am Emre.', 'Hallo zusammen, ich bin Emre.');
  String get aboutBio => _t(
      'Ben serbest çalışan, full-stack yazılım tasarımcısı ve geliştiricisiyim ve endüstride yirmi yıldan fazla deneyime sahibim. Temel hedefim, son teknolojilerin öncüsü olmak ve kişiselleştirilmiş, özel çözümler oluşturmaktır.',
      'I am a freelance, full-stack software designer and developer, boasting over two decades of industry experience. My core emphasis is on staying at the forefront of cutting-edge technologies and crafting personalized, bespoke solutions.',
      'Ich bin freiberuflich tätig als Full-Stack Software Designer und Entwickler mit über zwei Jahrzehnten Branchenerfahrung. Mein Hauptaugenmerk liegt darauf, stets auf dem neuesten Stand der Technik zu bleiben und maßgeschneiderte Lösungen zu entwickeln.');
  String get consulting => _t('IT Danışmanlığı', 'IT Consulting', 'IT-Beratung');
  String get development =>
      _t('Yazılım Geliştirme', 'Software Development', 'Softwareentwicklung');
  String get analytics => _t('Veri Analizi', 'Data Analytics', 'Datenanalyse');
  String get website => _t('Web sitesi', 'Website', 'Webseite');
  String get sourceCode => _t('Kaynak kod', 'Source code', 'Quellcode');
  String get version => _t('Sürüm', 'Version', 'Version');
  String get references =>
      _t('Hesaplama kaynakları', 'Calculation sources', 'Berechnungsgrundlagen');
}

class _Delegate extends LocalizationsDelegate<L10n> {
  const _Delegate();
  @override
  bool isSupported(Locale locale) =>
      L10n.languages.containsKey(locale.languageCode);
  @override
  Future<L10n> load(Locale locale) =>
      SynchronousFuture(L10n(locale.languageCode));
  @override
  bool shouldReload(_Delegate old) => false;
}
