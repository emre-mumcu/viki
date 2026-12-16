# Geliştirici notları

Viki'yi derleme, imzalama ve Google Play'de yayımlama adımları. Komutlar PowerShell içindir ve proje klasöründe çalıştırılır.

> Bu depo herkese açık. Şifreyi, anahtar dosyasını veya `android/key.properties` içeriğini buraya yazmayın.

## Yeni sürüm yayımlama

1. **Sürümü artırın.** İki yerde:
   - `pubspec.yaml`: `version: 1.0.1+2`. `+` işaretinden sonraki sürüm kodu her yüklemede artmalı; Play aynı kodu ikinci kez kabul etmez.
   - `lib/pages/about_page.dart`: `appVersion = '1.0.1'` (Hakkında sayfasında görünür).
2. **Kontrol edin:**
   ```powershell
   flutter analyze
   flutter test
   ```
3. **Paketi derleyin:**
   ```powershell
   flutter build appbundle --release
   ```
   Çıktı: `build\app\outputs\bundle\release\app-release.aab`
4. **İmzayı doğrulayın** (aşağıda).
5. **Commit'leyip gönderin**, isterseniz sürümü etiketleyin:
   ```powershell
   git tag v1.0.1
   git push origin main v1.0.1
   ```
6. **Play Console'a yükleyin.** Önce dahili test kanalına yükleyip gerçek telefonda deneyin, sonra üretime alın.

## İmzalama

| Dosya | Yeri | Git'te mi? |
|---|---|---|
| Yükleme anahtarı | `%USERPROFILE%\keys\viki-upload.jks` (takma adı `upload`) | Hayır |
| Anahtar ayarı ve şifre | `android\key.properties` | Hayır |
| İmza yapılandırması | `android/app/build.gradle.kts` | Evet |

`key.properties` yoksa release derlemesi uyarı verip **debug anahtarıyla** imzalar. Derleme başarılı görünür ama Play paketi reddeder. Bu yüzden imzayı her seferinde doğrulayın.

### İmzayı doğrulama

`keytool` Android Studio ile gelir; yolu `flutter doctor -v` çıktısındaki "Java binary at" satırındaki klasördür.

```powershell
& "<java klasörü>\keytool.exe" -printcert -jarfile build\app\outputs\bundle\release\app-release.aab
```

- `CN=Emre Mumcu`: doğru
- `CN=Android Debug`: yüklemeyin, `key.properties` eksik

Yükleme anahtarının SHA-256 parmak izi:
`21:2C:EA:62:2A:D9:5E:FA:55:18:B0:1D:EA:C1:2A:FD:8C:74:17:F9:FC:19:D7:E7:59:D4:91:48:B1:77:5C:19`

### Başka bir bilgisayara geçme

Yeni anahtar **oluşturmayın**. `viki-upload.jks` dosyasını yedekten kopyalayın ve `android\key.properties` dosyasını elle yazın:

```properties
storeFile=C:/Users/KULLANICI/keys/viki-upload.jks
storePassword=SIFRE
keyAlias=upload
keyPassword=SIFRE
```

Yolda `/` kullanın. Şifrede `\` varsa `\\` olarak yazın. İki şifre aynıdır.

### Anahtarı ilk kez oluşturma

Bu adım 16 Aralık 2026'da yapıldı. Yalnızca anahtar kaybolursa veya değiştirilecekse gerekir:

```powershell
powershell -ExecutionPolicy Bypass -File tool\make_keystore.ps1
```

Betik var olan dosyaların üzerine yazmaz. Yeni anahtarla yükleme yapmadan önce Play Console'dan (Play App Signing) yükleme anahtarının sıfırlanmasını istemek gerekir.

## Telefonda deneme

```powershell
flutter build apk --release
flutter install
```

Telefonda farklı anahtarla imzalanmış bir sürüm varsa (debug veya Play'den inen) üzerine kurulmaz. Eskisini kaldırmak gerekir, bu da içindeki kayıtları siler.

Her sürümde gerçek telefonda bakılacaklar:
- İlaç hatırlatıcısı uygulama kapalıyken ve telefon yeniden başladıktan sonra geliyor mu?
- Eski sürümün üzerine güncelleyince kayıtlar duruyor mu?

## Mağaza sayfası

Hepsi `store/play` klasöründe:

- `tr-TR`, `en-US`, `de-DE`: ekran görüntüleri, `title.txt` (en çok 30 karakter), `short_description.txt` (80), `full_description.txt` (4000)
- `icon-512.png` ve `feature-graphic.png`

**Gizlilik politikası adresi:** <https://github.com/emre-mumcu/viki/blob/main/PRIVACY.md>. Uygulama da bu adresi açar; dosyayı taşırsanız `lib/pages/more_page.dart` içindeki bağlantıyı da güncelleyin.

**Formlar:** Veri toplanmıyor ve paylaşılmıyor. Sağlık beyanında kilo ve ilaç takibi belirtilmeli. İnternet izni, analiz veya reklam eklenirse politika, veri güvenliği formu ve mağaza metinleri de değişmeli.

### İkonları yeniden üretme

Çizim `tool/make_icons.ps1` içinde. Android ve iOS ikonlarını, mağaza ikonunu ve tanıtım görselini birlikte üretir:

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

Kod hazır ama henüz derlenmedi ve denenmedi. Mac, Xcode ve Apple Developer hesabı gerekir. İlk denemede `ios/Runner/AppDelegate.swift` içindeki depolama ve hatırlatıcılara bakın.

## Yeni bileşen ekleme

Projede üçüncü taraf paket yok; depolama, bağlantı açma ve bildirimler Kotlin/Swift köprüsüyle yapılıyor (`lib/core/native.dart`). Onay olmadan paket eklemeyin.
