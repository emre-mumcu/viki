import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'bmi.dart';
import 'models.dart';

/// App texts in Turkish, English and German, side by side so that a text can
/// never be missing in one language.
class L10n {
  const L10n(this.lang, {this.imperial = false, this.mmol = false});
  final String lang;

  /// Pounds and inches instead of kilograms and centimetres.
  final bool imperial;

  /// Blood glucose in mmol/L instead of mg/dL.
  final bool mmol;

  static const languages = {'tr': 'Türkçe', 'en': 'English', 'de': 'Deutsch'};
  static const supported = [Locale('en'), Locale('tr'), Locale('de')];
  static LocalizationsDelegate<L10n> delegate(
          {required bool imperial, required bool mmol}) =>
      _Delegate(imperial, mmol);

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

  // Units. Records are always kept in kg, cm and mg/dL.
  String get massUnit => imperial ? 'lb' : 'kg';
  double toMass(double kg) => imperial ? kg / .45359237 : kg;
  double fromMass(double v) => imperial ? v * .45359237 : v;
  String mass(double kg) => '${num(toMass(kg))} $massUnit';

  String get lengthUnit => imperial ? 'in' : 'cm';
  double toLength(double cm) => imperial ? cm / 2.54 : cm;
  double fromLength(double v) => imperial ? v * 2.54 : v;
  String length(double cm) => '${num(toLength(cm))} $lengthUnit';
  String feet(double inches) => '${inches.round() ~/ 12}′ ${inches.round() % 12}″';
  String bodyHeight(double cm) =>
      imperial ? feet(cm / 2.54) : '${num(cm, 0)} cm';

  String get glucoseUnit => mmol ? 'mmol/L' : 'mg/dL';
  double toGlucose(double mg) => mmol ? mg / 18.016 : mg;
  double fromGlucose(double v) => mmol ? v * 18.016 : v;
  String glucose(double mg) => '${num(toGlucose(mg), mmol ? 1 : 0)} $glucoseUnit';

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
  String get tabWeight => _t('Ölçümler', 'Measurements', 'Messwerte');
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
      'VKİ, ölçümler ve ilaçlar tek yerde. Hesap gerekmez.',
      'BMI, measurements and medicines in one place. No account needed.',
      'BMI, Messwerte und Medikamente an einem Ort. Ohne Konto.');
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
      'Yetişkinlerde WHO sınırları her yaşta ve iki cinsiyette aynıdır. Yağ oranı ve bazal metabolizma yaşa ve cinsiyete göre hesaplanır.',
      'WHO limits are the same for adults of every age and sex. Body fat and resting energy are calculated for age and sex.',
      'Die WHO-Grenzen sind für Erwachsene jeden Alters und Geschlechts gleich. Körperfett und Grundumsatz werden nach Alter und Geschlecht berechnet.');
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
  String get allDays =>
      _t('Haftanın her günü', 'Every day of the week', 'Jeden Tag der Woche');
  String get clearDays =>
      _t('Seçimi temizle', 'Clear selection', 'Auswahl aufheben');
  String get needDays => _t('En az bir gün seçin', 'Choose at least one day',
      'Mindestens einen Tag wählen');
  String get needName =>
      _t('İlaç adını yazın', 'Enter a name', 'Bitte einen Namen eingeben');
  String deleteMed(String n) => _t('$n silinsin mi?', 'Delete $n?', '$n löschen?');
  String get deleteMedSub => _t(
      'Alım geçmişi de silinir. Geçmişi korumak için ilacı duraklatın.',
      'Its intake history is deleted too. Pause the medicine to keep it.',
      'Der Einnahmeverlauf wird ebenfalls gelöscht. Pausiere das Medikament, um ihn zu behalten.');
  String reminderTitle(String n) =>
      _t('İlaç zamanı: $n', 'Time for $n', 'Zeit für $n');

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
      'Bütün kişilerin profil, ölçüm ve ilaç kayıtları kalıcı olarak silinir. Bu işlem geri alınamaz.',
      'All profiles, measurements and medicine records are permanently deleted. This cannot be undone.',
      'Alle Profile, Messwerte und Medikamentendaten werden dauerhaft gelöscht. Das kann nicht rückgängig gemacht werden.');
  String get privacy => _t(
      'Verileriniz bu cihazda saklanır ve geliştiriciye gönderilmez.',
      'Your data is stored on this device and never sent to the developer.',
      'Deine Daten werden auf diesem Gerät gespeichert und nie an den Entwickler gesendet.');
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

  // Values and units
  String get notSet => _t('Seçilmedi', 'Not set', 'Nicht gewählt');
  String get typeValue =>
      _t('Değeri yazmak için dokunun', 'Tap to type a value', 'Zum Eingeben tippen');
  String outOfRange(String a, String b) => _t('$a ile $b arasında olmalı',
      'Must be between $a and $b', 'Muss zwischen $a und $b liegen');
  String get ok => _t('Tamam', 'OK', 'OK');
  String get undo => _t('Geri al', 'Undo', 'Rückgängig');
  String get deleted => _t('Kayıt silindi', 'Entry deleted', 'Eintrag gelöscht');
  String get units => _t('Ölçü birimi', 'Units', 'Einheiten');
  String get metric => _t('Metrik (kg, cm)', 'Metric (kg, cm)', 'Metrisch (kg, cm)');
  String get imperialUnits =>
      _t('İngiliz (lb, inç)', 'Imperial (lb, in)', 'Imperial (lb, in)');

  // People
  String get me => _t('Ben', 'Me', 'Ich');
  String get people => _t('Kişiler', 'People', 'Personen');
  String get peopleSub => _t('Aile üyelerini ayrı ayrı takip edin',
      'Track family members separately', 'Familienmitglieder getrennt erfassen');
  String get addPerson => _t('Kişi ekle', 'Add person', 'Person hinzufügen');
  String get personName => _t('Ad', 'Name', 'Name');
  String deletePerson(String n) => _t('$n silinsin mi?', 'Delete $n?', '$n löschen?');
  String get deletePersonSub => _t('Bu kişinin bütün kayıtları kalıcı olarak silinir.',
      'All records of this person are permanently deleted.',
      'Alle Einträge dieser Person werden dauerhaft gelöscht.');
  String get skipProfile => _t('Yalnızca ilaç takibi için atla',
      'Skip, track medicines only', 'Überspringen, nur Medikamente');
  String get completeProfile =>
      _t('Profili tamamla', 'Complete the profile', 'Profil vervollständigen');
  String get completeProfileSub => _t(
      'VKİ ve kilo takibi için cinsiyet, doğum tarihi, boy ve kilo gerekir.',
      'BMI and weight tracking need sex, date of birth, height and weight.',
      'Für BMI und Gewicht werden Geschlecht, Geburtsdatum, Größe und Gewicht benötigt.');

  // Explanation of the result
  String get whatNow => _t('Bu ne demek?', 'What does it mean?', 'Was heißt das?');
  String explain(BmiZone z, {required bool child}) => switch (z) {
        BmiZone.normal => child
            ? _t(
                'Sonuç, bu yaş ve cinsiyet için beklenen aralıkta. Büyüme çağında değerler hızlı değişir; birkaç ayda bir ölçmek yeterlidir.',
                'The result is within the range expected for this age and sex. Values change quickly while growing; measuring every few months is enough.',
                'Das Ergebnis liegt im erwarteten Bereich für dieses Alter und Geschlecht. Im Wachstum ändern sich die Werte schnell; alle paar Monate zu messen genügt.')
            : _t(
                'Sonuç sağlıklı aralıkta. Düzenli hareket, dengeli beslenme ve yeterli uyku bunu korumaya yardımcı olur.',
                'The result is within the healthy range. Regular exercise, a balanced diet and enough sleep help to keep it there.',
                'Das Ergebnis liegt im gesunden Bereich. Regelmäßige Bewegung, ausgewogene Ernährung und genug Schlaf helfen, das zu halten.'),
        _ when child => _t(
            'Sonuç, bu yaş ve cinsiyet için beklenen aralığın dışında. Büyüme çağında tek bir ölçüm yeterli değildir. Sonucu doktorla değerlendirin ve doktora danışmadan diyet uygulamayın.',
            'The result is outside the range expected for this age and sex. A single measurement says little while growing. Discuss it with a doctor and do not start a diet without medical advice.',
            'Das Ergebnis liegt außerhalb des erwarteten Bereichs für dieses Alter und Geschlecht. Im Wachstum sagt eine einzelne Messung wenig aus. Besprich es ärztlich und beginne keine Diät ohne ärztlichen Rat.'),
        BmiZone.severeThin || BmiZone.thin => _t(
            'Sonuç sağlıklı aralığın altında. Yetersiz beslenme veya bir sağlık sorunu buna yol açabilir. Özellikle istemeden kilo verdiyseniz doktorunuzla görüşün.',
            'The result is below the healthy range. Eating too little or a health problem can be the cause. See your doctor, especially if you lost weight without meaning to.',
            'Das Ergebnis liegt unter dem gesunden Bereich. Zu wenig Nahrung oder ein gesundheitliches Problem kann die Ursache sein. Lass dich ärztlich beraten, besonders wenn du ungewollt abgenommen hast.'),
        BmiZone.overweight => _t(
            'Sonuç sağlıklı aralığın biraz üzerinde. Küçük ve kalıcı değişiklikler işe yarar: Mevcut kilonun %5\'ini vermek bile tansiyona ve kan şekerine iyi gelebilir.',
            'The result is a little above the healthy range. Small, lasting changes work: losing even 5% of your weight can be good for blood pressure and blood glucose.',
            'Das Ergebnis liegt etwas über dem gesunden Bereich. Kleine, dauerhafte Änderungen wirken: Schon 5 % weniger Gewicht können Blutdruck und Blutzucker guttun.'),
        _ => _t(
            'Sonuç sağlıklı aralığın üzerinde. Bu, tip 2 diyabet ve kalp hastalığı riskini artırabilir. Kilonun %5-10\'unu vermek bile fark yaratabilir. Size uygun bir plan için doktorunuza veya bir diyetisyene danışın.',
            'The result is above the healthy range. This can raise the risk of type 2 diabetes and heart disease. Losing even 5-10% of your weight can make a difference. Ask your doctor or a dietitian for a plan that suits you.',
            'Das Ergebnis liegt über dem gesunden Bereich. Das kann das Risiko für Typ-2-Diabetes und Herzkrankheiten erhöhen. Schon 5-10 % weniger Gewicht können viel bewirken. Lass dich ärztlich oder in einer Ernährungsberatung beraten.'),
      };
  String get bmiLimits => _t(
      'VKİ yağ ile kası ayırt etmez ve yağın nerede olduğunu göstermez. Bel ölçünüzü de eklerseniz karın bölgesi hakkında fikir edinirsiniz.',
      'BMI cannot tell fat from muscle or show where fat is stored. Add your waist measurement to learn more about the belly area.',
      'Der BMI unterscheidet nicht zwischen Fett und Muskeln und zeigt nicht, wo Fett sitzt. Mit deinem Taillenumfang erfährst du mehr über den Bauchbereich.');

  // Goal
  String get goalOutside => _t(
      'Bu hedef sağlıklı aralığın dışında. Önce doktorunuza danışın.',
      'This goal is outside the healthy range. Talk to your doctor first.',
      'Dieses Ziel liegt außerhalb des gesunden Bereichs. Sprich zuerst ärztlich darüber.');
  String get goalChild => _t(
      'Büyüme çağında kilo hedefini yalnızca doktorla birlikte belirleyin.',
      'While growing, set a weight goal only together with a doctor.',
      'Lege im Wachstum ein Gewichtsziel nur ärztlich begleitet fest.');

  // Other measurements
  String vital(VitalKind k) => switch (k) {
        VitalKind.waist => _t('Bel', 'Waist', 'Taille'),
        VitalKind.pressure => _t('Tansiyon', 'Blood pressure', 'Blutdruck'),
        VitalKind.glucose => _t('Kan şekeri', 'Glucose', 'Blutzucker'),
      };
  String vitalValue(Vital v) => switch (v.kind) {
        VitalKind.waist => length(v.a),
        VitalKind.pressure => '${num(v.a, 0)}/${num(v.b ?? 0, 0)} mmHg',
        VitalKind.glucose => glucose(v.a),
      };
  String vitalNote(VitalKind k) => switch (k) {
        VitalKind.waist => _t(
            'En alt kaburga ile kalça kemiğinin ortasından, nefes verdikten sonra ölçün. Belin boyun yarısından az olması önerilir.',
            'Measure midway between the lowest rib and the hip bone, after breathing out. The waist should be less than half the height.',
            'Miss in der Mitte zwischen unterster Rippe und Hüftknochen, nach dem Ausatmen. Die Taille sollte weniger als die halbe Körpergröße betragen.'),
        VitalKind.pressure => _t(
            'Beş dakika oturup dinlendikten sonra ölçün. Evde ölçülen değerler genellikle 135/85 ve üzerinde yüksek sayılır; bunu doktorunuzla değerlendirin. 180/120 ve üzeri tekrarlanırsa hemen tıbbi yardım alın. Göğüs ağrısı, nefes darlığı, konuşma bozukluğu veya uyuşma varsa beklemeden acil servisi arayın.',
            'Measure after sitting quietly for five minutes. Home readings of 135/85 or more are generally considered high; discuss them with your doctor. If 180/120 or more repeats, get medical help right away. With chest pain, shortness of breath, trouble speaking or numbness, call emergency services without waiting.',
            'Miss nach fünf Minuten Ruhe im Sitzen. Zu Hause gelten Werte ab 135/85 allgemein als hoch; besprich sie ärztlich. Wiederholt sich 180/120 oder mehr, hol sofort ärztliche Hilfe. Bei Brustschmerz, Atemnot, Sprachstörung oder Taubheit ruf ohne Abwarten den Notruf.'),
        VitalKind.glucose => _t(
            'Hedef aralığınız kişiye özeldir; doktorunuzla belirleyin. ${glucose(70)} altı genellikle düşük kabul edilir.',
            'Your target range is personal; agree it with your doctor. Below ${glucose(70)} is generally considered low.',
            'Dein Zielbereich ist individuell; lege ihn ärztlich fest. Unter ${glucose(70)} gilt allgemein als niedrig.'),
      };
  String get systolic => _t('Büyük', 'Systolic', 'Systolisch');
  String get diastolic => _t('Küçük', 'Diastolic', 'Diastolisch');
  String get pulse => _t('Nabız', 'Pulse', 'Puls');
  String get addPulse => _t('Nabız ekle', 'Add pulse', 'Puls hinzufügen');
  String get add => _t('Ekle', 'Add', 'Hinzufügen');
  String get time => _t('Saat', 'Time', 'Uhrzeit');
  String get average => _t('Ortalama', 'Average', 'Durchschnitt');
  String get latest => _t('Son ölçüm', 'Latest', 'Zuletzt');
  String get noVitals =>
      _t('Henüz kayıt yok', 'No entries yet', 'Noch keine Einträge');
  String get waistRatio => _t('Bel/boy oranı', 'Waist-to-height', 'Taille/Größe');
  String get addWaist => _t('Bel ölçünüzü ekleyin', 'Add your waist', 'Taille eintragen');

  /// NICE NG246: 0.5 and 0.6 mark increased and high risk.
  String waistRisk(double ratio) => ratio < .4
      ? ''
      : ratio < .5
          ? _t('sağlıklı', 'healthy', 'gesund')
          : ratio < .6
              ? _t('artmış risk', 'increased risk', 'erhöhtes Risiko')
              : _t('yüksek risk', 'high risk', 'hohes Risiko');

  // Medicine plan
  String get nextDose => _t('Sıradaki ilaç', 'Next medicine', 'Nächstes Medikament');
  String get noNextDose =>
      _t('Planlanan ilaç yok', 'Nothing scheduled', 'Nichts geplant');
  String get lateDose => _t('Gecikti', 'Overdue', 'Überfällig');
  String get tomorrow => _t('Yarın', 'Tomorrow', 'Morgen');
  String get markTaken => _t('Aldım', 'Taken', 'Genommen');
  String get snooze => _t('15 dk ertele', 'Snooze 15 min', 'In 15 Min.');
  String takenAt(String time) =>
      _t('Alındı: $time', 'Taken: $time', 'Genommen: $time');
  String partOfDay(int minutes) => switch (minutes ~/ 60) {
        >= 5 && < 11 => _t('Sabah', 'Morning', 'Morgens'),
        >= 11 && < 17 => _t('Öğle', 'Midday', 'Mittags'),
        >= 17 && < 21 => _t('Akşam', 'Evening', 'Abends'),
        _ => _t('Gece', 'Night', 'Nachts'),
      };
  String get schedule => _t('Kullanım', 'Schedule', 'Einnahme');
  String plan(PlanKind k) => switch (k) {
        PlanKind.weekly => _t('Haftanın günleri', 'Days of the week', 'Wochentage'),
        PlanKind.interval => _t('Aralıklı', 'Every few days', 'Alle paar Tage'),
        PlanKind.asNeeded => _t('Gerektiğinde', 'As needed', 'Bei Bedarf'),
      };
  String everyDays(int n) =>
      _t('$n günde bir', 'Every $n days', 'Alle $n Tage');
  String get period => _t('Süre', 'Duration', 'Dauer');
  String get startDate => _t('Başlangıç', 'Start', 'Beginn');
  String get endDate => _t('Bitiş', 'End', 'Ende');
  String get noEnd => _t('Süresiz', 'No end date', 'Unbefristet');
  String get chooseDate => _t('Tarih seç', 'Choose a date', 'Datum wählen');
  String startsOn(String d) => _t('Başlangıç: $d', 'Starts $d', 'Beginnt am $d');
  String endsOn(String d) => _t('Son gün: $d', 'Until $d', 'Bis $d');
  String get ended => _t('Tedavi bitti', 'Finished', 'Beendet');
  String get paused => _t('Duraklatıldı', 'Paused', 'Pausiert');
  String get pause => _t('Duraklat', 'Pause', 'Pausieren');
  String get resume => _t('Devam et', 'Resume', 'Fortsetzen');
  String get stock => _t('Kalan ilaç', 'Supply', 'Vorrat');
  String get stockSub => _t(
      'İsteğe bağlı. Aldıkça azalır, bitmeden önce uyarılırsınız.',
      'Optional. Goes down with every dose, and you are warned before it runs out.',
      'Optional. Sinkt mit jeder Dosis, und du wirst rechtzeitig gewarnt.');
  String get stockLeft => _t('Kullanılacak toplam miktar', 'Total amount to use',
      'Gesamtmenge zum Einnehmen');
  String get perDose => _t('Her dozda alınacak miktar', 'Amount per dose',
      'Menge pro Einnahme');

  String weekdayLong(int d) => switch (lang) {
        'tr' => const ['Pazartesi', 'Salı', 'Çarşamba', 'Perşembe', 'Cuma',
            'Cumartesi', 'Pazar'],
        'de' => const ['Montag', 'Dienstag', 'Mittwoch', 'Donnerstag',
            'Freitag', 'Samstag', 'Sonntag'],
        _ => const ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday',
            'Saturday', 'Sunday'],
      }[d - 1];

  /// "a, b and c".
  String _list(List<String> items) => items.length < 2
      ? items.join()
      : '${items.sublist(0, items.length - 1).join(', ')} '
          '${_t('ve', 'and', 'und')} ${items.last}';

  String _amount(double v) => num(v,
      v == v.roundToDouble() ? 0 : (v * 10 == (v * 10).roundToDouble() ? 1 : 2));

  /// The unit of an amount of [f]; [dose] gives the word for one dose.
  String _unit(MedForm f, double v, {bool dose = false}) {
    final one = v == 1;
    return switch (f) {
      MedForm.pill => dose
          ? _t('adet', one ? 'tablet' : 'tablets', one ? 'Tablette' : 'Tabletten')
          : _t('tablet', one ? 'tablet' : 'tablets', one ? 'Tablette' : 'Tabletten'),
      MedForm.syrup => 'ml',
      MedForm.injection => dose
          ? _t('adet', one ? 'injection' : 'injections', one ? 'Spritze' : 'Spritzen')
          : _t('iğne', one ? 'injection' : 'injections', one ? 'Spritze' : 'Spritzen'),
      MedForm.drops => _t('damla', one ? 'drop' : 'drops', 'Tropfen'),
      MedForm.other => _t('adet', one ? 'unit' : 'units', one ? 'Stück' : 'Stück'),
    };
  }

  /// One sentence on how the supply is taken, e.g. "15 tablet Parol, her dozda
  /// 1 adet olmak üzere Pazartesi ve Cuma günlerinde 09:00 saatinde
  /// alınacaktır."
  String supplySummary(
      {required String name,
      required MedForm form,
      required double total,
      required double perDose,
      required PlanKind kind,
      required Set<int> weekdays,
      required int every,
      required List<String> times}) {
    final days = (weekdays.toList()..sort()).map(weekdayLong).toList();
    final when = switch (kind) {
      PlanKind.asNeeded => _t('gerektiğinde', 'as needed', 'bei Bedarf'),
      PlanKind.interval => _t('$every günde bir', 'every $every days', 'alle $every Tage'),
      PlanKind.weekly when days.length == 7 =>
        _t('her gün', 'every day', 'täglich'),
      PlanKind.weekly when days.isEmpty => '',
      PlanKind.weekly => _t('${_list(days)} günlerinde', 'on ${_list(days)}',
          'am ${_list(days)}'),
    };
    final at = kind == PlanKind.asNeeded || times.isEmpty
        ? ''
        : _t('${_list(times)} ${times.length == 1 ? 'saatinde' : 'saatlerinde'}',
            'at ${_list(times)}', 'um ${_list(times)}');
    final plan = [when, at].where((s) => s.isNotEmpty).join(' ');
    final what = '${_amount(total)} ${_unit(form, total)}';
    final dose = '${_amount(perDose)} ${_unit(form, perDose, dose: true)}';
    final named = name.isEmpty ? what : _t('$what $name', '$what of $name', '$what $name');
    return _t(
        '$named, her dozda $dose olmak üzere $plan alınacaktır.'
            .replaceAll('  ', ' '),
        '$named, $dose per dose, $plan.'.replaceAll(', .', '.'),
        '$named: je Einnahme $dose, $plan.'.replaceAll(', .', '.'));
  }
  String daysLeft(int n) => n == 0
      ? _t('Bitmek üzere', 'Running out', 'Fast aufgebraucht')
      : _t('$n günlük kaldı', n == 1 ? '1 day left' : '$n days left',
          n == 1 ? 'Reicht noch 1 Tag' : 'Reicht noch $n Tage');
  String get badNumber =>
      _t('Geçerli bir sayı yazın', 'Enter a valid number', 'Bitte eine gültige Zahl eingeben');
  String get repeatReminders => _t('İşaretlenene kadar tekrarla',
      'Repeat until marked as taken', 'Wiederholen, bis abgehakt');
  String get repeatRemindersSub => _t('15 dakika arayla en çok 3 kez',
      'Up to 3 times, every 15 minutes', 'Bis zu 3-mal, alle 15 Minuten');

  /// Dose, schedule, state and supply of a medicine in one line.
  String describe(Medication m,
      {required String Function(DateTime) date,
      required String Function(int) time}) {
    final p = m.plan, today = dayOf(DateTime.now());
    final left = m.daysLeft;
    return [
      if (m.dose.isNotEmpty) m.dose,
      switch (p.kind) {
        PlanKind.asNeeded => plan(p.kind),
        PlanKind.interval => everyDays(p.every),
        PlanKind.weekly => p.weekdays.length == 7
            ? everyDay
            : (p.weekdays.toList()..sort()).map(weekday).join(', '),
      },
      if (p.kind != PlanKind.asNeeded) p.times.map(time).join(', '),
      if (m.until != null && m.until!.isBefore(today))
        ended
      else if (p.paused)
        paused
      else if (m.plans.first.from.isAfter(today))
        startsOn(date(m.plans.first.from))
      else if (m.until != null)
        endsOn(date(m.until!)),
      if (left != null) daysLeft(left),
    ].join(' · ');
  }

  String get widget => _t('Ana ekrana ekle', 'Add to home screen', 'Zum Startbildschirm hinzufügen');
  String get widgetSub => _t('Sıradaki ilacı gösteren araç takımı',
      'Widget with your next medicine', 'Widget mit dem nächsten Medikament');
  String get widgetManual => _t(
      'Ana ekranda boş bir yere uzun basıp araç takımlarından Viki\'yi seçin.',
      'Touch and hold an empty spot on the home screen and pick Viki from the widgets.',
      'Halte eine freie Stelle auf dem Startbildschirm gedrückt und wähle Viki bei den Widgets.');

  // Backup and report
  String get cloud =>
      _t('Google yedeklemesi', 'Google backup', 'Google-Sicherung');
  String get cloudSub => _t(
      'Kayıtlar uçtan uca şifreli olarak kendi Google hesabınıza yedeklenir ve uygulamayı yeniden kurunca geri gelir.',
      'Records are backed up to your own Google account with end-to-end encryption and return when you reinstall the app.',
      'Einträge werden Ende-zu-Ende-verschlüsselt in deinem Google-Konto gesichert und kommen bei einer Neuinstallation zurück.');
  String get cloudNotPossible => _t(
      'Şifreli yedek için Android 9 veya üstü ve ekran kilidi (PIN, desen veya şifre) gerekir. Bunlar olmadan yedek alınmaz.',
      'An encrypted backup needs Android 9 or later and a screen lock (PIN, pattern or password). Nothing is backed up without them.',
      'Eine verschlüsselte Sicherung braucht Android 9 oder neuer und eine Displaysperre (PIN, Muster oder Passwort). Ohne sie wird nichts gesichert.');
  String get cloudOn => _t(
      'Açıldı. Android genellikle günde bir kez, şarjda ve Wi-Fi\'dayken yedekler. Telefon ayarlarında Google yedeklemesi de açık olmalı.',
      'Switched on. Android usually backs up once a day while charging on Wi-Fi. Google backup must also be on in the phone settings.',
      'Eingeschaltet. Android sichert meist einmal täglich beim Laden im WLAN. Die Google-Sicherung muss auch in den Telefoneinstellungen aktiv sein.');
  String get cloudOff => _t(
      'Kapatıldı. Google hesabınızdaki kopya, Android\'in sonraki yedeklemesinde boşaltılır.',
      'Switched off. The copy in your Google account is emptied at the next Android backup.',
      'Ausgeschaltet. Die Kopie in deinem Google-Konto wird bei der nächsten Android-Sicherung geleert.');
  String get backup => _t('Yedekle', 'Back up', 'Sichern');
  String get backupSub => _t('Bütün kayıtları bir dosyaya kaydedin',
      'Save all records to a file', 'Alle Einträge in eine Datei speichern');
  String get backupWarning => _t(
      'Dosya şifreli değildir ve sağlık bilgilerinizi içerir. Güvendiğiniz bir yere kaydedin.',
      'The file is not encrypted and contains your health records. Save it in a place you trust.',
      'Die Datei ist nicht verschlüsselt und enthält deine Gesundheitsdaten. Speichere sie an einem sicheren Ort.');
  String get continueAction => _t('Devam', 'Continue', 'Weiter');
  String get restore => _t('Yedekten geri yükle', 'Restore a backup', 'Sicherung wiederherstellen');
  String get restoreWarning => _t(
      'Bu telefondaki bütün kayıtların yerine yedektekiler gelir.',
      'All records on this phone are replaced by those in the backup.',
      'Alle Einträge auf diesem Gerät werden durch die Sicherung ersetzt.');
  String get restored => _t('Yedek geri yüklendi', 'Backup restored', 'Sicherung wiederhergestellt');
  String get badBackup => _t('Bu dosya bir Viki yedeği değil veya bozuk.',
      'This file is not a Viki backup or is damaged.',
      'Diese Datei ist keine Viki-Sicherung oder beschädigt.');
  String get saved => _t('Dosya kaydedildi', 'File saved', 'Datei gespeichert');
  String get fileError => _t('Dosya işlemi tamamlanamadı.',
      'The file could not be processed.', 'Die Datei konnte nicht verarbeitet werden.');
  String get loadError => _t(
      'Kayıtlı veriler okunamadı. Yedeğiniz varsa geri yükleyebilirsiniz.',
      'Your saved data could not be read. If you have a backup, you can restore it.',
      'Deine Daten konnten nicht gelesen werden. Falls vorhanden, kannst du eine Sicherung wiederherstellen.');
  String get report => _t('Doktor için PDF rapor', 'PDF report for the doctor', 'PDF-Bericht für den Arzttermin');
  String get reportSub => _t('Son 3 ayın ölçümleri ve ilaç uyumu',
      'Measurements and adherence of the last 3 months',
      'Messwerte und Einnahmetreue der letzten 3 Monate');
  String get reportTitle => _t('Sağlık özeti', 'Health summary', 'Gesundheitsübersicht');
  String get reportNote => _t(
      'Kişinin Viki uygulamasına kendi girdiği kayıtlardan oluşturulmuştur.',
      'Created from records the person entered in the Viki app.',
      'Erstellt aus Einträgen, die die Person selbst in der Viki-App gemacht hat.');
  String get adherence => _t('Son 30 gün uyum', 'Adherence, 30 days', 'Einnahmetreue, 30 Tage');
  String takenIn30Days(int n) => _t('Son 30 günde $n kez alındı',
      'Taken $n times in 30 days', 'In 30 Tagen $n-mal genommen');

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
  const _Delegate(this.imperial, this.mmol);
  final bool imperial, mmol;
  @override
  bool isSupported(Locale locale) =>
      L10n.languages.containsKey(locale.languageCode);
  @override
  Future<L10n> load(Locale locale) =>
      SynchronousFuture(
          L10n(locale.languageCode, imperial: imperial, mmol: mmol));
  @override
  bool shouldReload(_Delegate old) =>
      old.imperial != imperial || old.mmol != mmol;
}
