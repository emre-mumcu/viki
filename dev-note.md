# Geliştirici notları

Viki'yi derleme, imzalama ve Google Play'de yayımlama adımları. Komutlar PowerShell içindir ve proje klasöründe çalıştırılır.

> Bu depo herkese açık. Şifreyi veya anahtar dosyasını buraya koymayın.

## Yeni sürüm yayımlama

1. **Sürümü artırın.** İki yerde:
   - `pubspec.yaml`: örneğin `version: 1.1.2+4`. `+` işaretinden sonraki sürüm kodu her yüklemede artmalı; Play aynı kodu ikinci kez kabul etmez.
   - `lib/pages/about_page.dart`: `appVersion = '1.1.2'` (Hakkında sayfasında görünür).
2. **Kontrol edin:**
   ```powershell
   flutter analyze
   flutter test
   ```
3. **Paketi derleyip imzalayın** (şifre sorar):
   ```powershell
   powershell -ExecutionPolicy Bypass -File <PlayStore>\paketle.ps1 .
   ```
   Çıktı: `<PlayStore>\cikti\viki-1.1.2+4.aab`
4. **Commit'leyip gönderin**, isterseniz sürümü etiketleyin:
   ```powershell
   git tag v1.1.2
   git push origin main v1.1.2
   ```
5. **Play Console'a yükleyin.** Önce dahili test kanalına yükleyip gerçek telefonda deneyin, sonra üretime alın.

## İmzalama

İmza betikleri bu projenin dışında, bütün uygulamalar için ortak bir klasörde durur. Bu notta `<PlayStore>` olarak geçer; klasör taşınabilir, betikler kendi yerlerine göre çalışır.

| Dosya | Görevi |
|---|---|
| `keys\viki-upload.jks` | Viki'nin keystore'u. Her uygulamanın kendi dosyası ve şifresi var: `keys\<uygulama>-upload.jks` |
| `paketle.ps1` | Derler, imzalar ve imzayı doğrular |
| `yeni-anahtar.ps1` | Yeni uygulama için keystore oluşturur |

Şifre her seferinde sorulur, hiçbir dosyaya yazılmaz. Gradle release derlemesini **debug anahtarıyla** imzalar; `paketle.ps1` bu imzayı kaldırıp yükleme anahtarıyla imzalar. Bu yüzden `build\` altındaki `.aab` dosyasını Play'e yüklemeyin, `cikti` klasöründekini yükleyin.

Viki yükleme anahtarının SHA-256 parmak izi (19 Aralık 2026'da oluşturuldu):
`9F:30:D8:A7:DC:90:35:DF:B6:C1:A4:0D:91:25:3C:FE:AD:2D:84:2A:69:BB:63:5A:81:21:B7:CD:A3:40:0D:CF`

### İmzayı elle doğrulama

`paketle.ps1` bunu kendisi yapar. Elinizdeki bir paketi sonradan kontrol etmek için (`keytool`, `flutter doctor -v` çıktısındaki "Java binary at" klasöründedir):

```powershell
& "<java klasörü>\keytool.exe" -printcert -jarfile "<PlayStore>\cikti\viki-1.1.2+4.aab"
```

Tek `Signer` olmalı ve `SHA256` yukarıdakiyle aynı olmalı. `CN=Android Debug` görürseniz yüklemeyin.

### Yedek ve başka bilgisayara geçme

`keys\viki-upload.jks` ve şifresi bilgisayar dışında da yedekli olmalı. Yeni bilgisayarda `PlayStore` klasörünü yedekten kopyalayın, yeni anahtar **oluşturmayın**.

Anahtar kaybolursa `.\yeni-anahtar.ps1 viki` ile yenisini oluşturun ve yükleme yapmadan önce Play Console'dan (Play App Signing) yükleme anahtarının sıfırlanmasını isteyin.

## Telefonda deneme

```powershell
flutter build apk --release
flutter install
```

Telefonda farklı anahtarla imzalanmış bir sürüm varsa (debug veya Play'den inen) üzerine kurulmaz. Eskisini kaldırmak gerekir, bu da içindeki kayıtları siler.

Her sürümde gerçek telefonda bakılacaklar:
- İlaç hatırlatıcısı uygulama kapalıyken ve telefon yeniden başladıktan sonra geliyor mu?
- Bildirimdeki "Aldım" uygulama kapalıyken de kaydediliyor mu, "15 dk ertele" geri geliyor mu?
- Eski sürümün üzerine güncelleyince kayıtlar duruyor mu?
- Yedek alınıp geri yüklenebiliyor mu?
- Google yedeklemesi açıkken uygulamayı silip Play'den yeniden kurunca kayıtlar geri geliyor mu? (Telefonda ekran kilidi olmalı; önce telefon ayarlarından "Şimdi yedekle" deyin.)

## Mağaza sayfası

Hepsi `store/play` klasöründe:

- `tr-TR`, `en-US`, `de-DE`: ekran görüntüleri, `title.txt` (en çok 30 karakter), `short_description.txt` (80), `full_description.txt` (4000)
- `<dil>/kurumsal`: lacivert çerçeveli 7 ekran görüntüsü ve o dilin tanıtım görseli. **Play'e bunlar yüklenir**. Görsel adları dil koduyla başlar (ör. `tr_1_overview.png`)
- `icon-512.png`: uygulama simgesi (bütün dillerde aynı)
- Dil klasörlerindeki çerçevesiz görüntüler ve `feature-graphic.png`: sade yedek set

**Gizlilik politikası adresi:** <https://github.com/emre-mumcu/viki/blob/main/PRIVACY.md>. Uygulama da bu adresi açar; dosyayı taşırsanız `lib/pages/more_page.dart` içindeki bağlantıyı da güncelleyin.

**Formlar:** Veri toplanmıyor ve paylaşılmıyor. İsteğe bağlı Google yedeklemesi kullanıcının kendi hesabına, uçtan uca şifreli gider; geliştirici göremez (`CloudBackup.kt`). Yedek ve PDF dosyalarını kullanıcı kendisi kaydeder, uygulama bir yere göndermez. Sağlık beyanında kilo, ilaç, tansiyon ve kan şekeri takibi belirtilmeli. İnternet izni, analiz veya reklam eklenirse politika, veri güvenliği formu ve mağaza metinleri de değişmeli.

### İkonları yeniden üretme

Çizim `tool/make_icons.ps1` içinde, lacivert devre desenli zemin `tool/icon_background.png` dosyasında. Android ve iOS ikonlarını, mağaza ikonunu ve sade tanıtım görselini birlikte üretir (`kurumsal` klasörlerindeki tanıtım görselleri ayrıca hazırlandı, betik onları yenilemez):

```powershell
powershell -ExecutionPolicy Bypass -File tool\make_icons.ps1
```

### Ekran görüntülerini yenileme

Play, uzun kenarı kısa kenarın iki katından fazla olan görüntüyü ve alfa kanallı PNG'yi kabul etmez. Emülatörü geçici olarak 9:16'ya alın:

```powershell
adb shell wm size 1080x1920
adb shell wm density 360
# Ekran görüntülerini alın, ardından geri alın:
adb shell wm size reset
adb shell wm density reset
```

`adb screencap` alfa kanallı PNG üretir; yüklemeden önce 24 bit PNG'ye çevirin. Görüntülerde gerçek sağlık verisi değil, örnek kayıt kullanın.

## iOS

Kod hazır ama henüz derlenmedi ve denenmedi. Bildirim düğmeleri, yedek, PDF ve araç takımı yalnızca Android'de var; iOS'ta ilgili satırlar gizlenir. Mac, Xcode ve Apple Developer hesabı gerekir. İlk denemede `ios/Runner/AppDelegate.swift` içindeki depolama ve hatırlatıcılara bakın.

## Yeni bileşen ekleme

Projede üçüncü taraf paket yok; depolama, bağlantı açma ve bildirimler Kotlin/Swift köprüsüyle yapılıyor (`lib/core/native.dart`). Onay olmadan paket eklemeyin.
