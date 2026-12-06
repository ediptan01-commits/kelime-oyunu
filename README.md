# Kelime Bul 🧭

Harf çarkında parmağını gezdirerek Türkçe kelimeler oluşturduğun, kesişen bulmacaları tamamlayarak Türkiye'nin 50 tarihi yerini, dev projesini ve doğal güzelliğini gezdiğin çevrimdışı bir Flutter mobil oyunu.

## Oyunda neler var?
- **800 bölüm, 50 durak.** Ayasofya'dan Selimiye'ye tarihi yapılar; 1915 Çanakkale Köprüsü, Marmaray, Atatürk Barajı gibi dev projeler; Kapadokya, Pamukkale, Ölüdeniz, Uzungöl gibi doğal güzellikler. 4 harfli kolay bulmacalarla başlar, 7 harfli büyük bulmacalara kadar zorlaşır.
- **Bonus kelimeler.** Bulmacada olmayan ama sözlükte bulunan her kelime (≈28.000 kelimelik çevrimdışı sözlük) altın kazandırır. 10 bonus kelimede kavanoz dolar ve ek altın verir.
- **Günlük bulmaca.** Her gün herkes için aynı yeni bulmaca; üst üste çözülen günler seriyi ve ödülü büyütür, sonuç panoya kopyalanıp paylaşılabilir.
- **İki tür ipucu.** 💡 sıradaki boş harfi açar, 🎯 seçilen kutuyu açar. İpucusuz bitirilen bölüm 3 yıldız verir.
- **Kartpostal albümü.** Her durağın 16 bölümü bitince o yerin fotoğraflı kartpostalı ve kısa bilgisi kazanılır.
- **Başarılar ve istatistikler**, ses ve titreşim ayarları, nasıl oynanır rehberi, ilerlemeyi sıfırlama.
- İnternet, hesap, reklam veya analiz yoktur; ilerleme yalnızca cihazda saklanır.

## Proje yapısı
| Yol | İçerik |
| --- | --- |
| `lib/main.dart` | Uygulamanın başlangıcı |
| `lib/src/models.dart` | Bulmaca, durak ve oyun verisinin okunması |
| `lib/src/game_session.dart` | Bir bulmacanın kuralları (kelime, bonus, ipucu, yıldız) |
| `lib/src/progress.dart` | İlerleme, altın ekonomisi, günlük seri ve kayıt |
| `lib/src/screens/` | Ana sayfa, oyun, bölümler, albüm, başarılar |
| `lib/src/widgets/` | Harf çarkı, bulmaca tahtası, iletişim kutuları |
| `assets/data/` | Üretilmiş sözlük, bölümler ve günlük bulmacalar |
| `tools/wordgen/` | Bölüm üretici ve kaynak kelime listeleri |
| `test/` | Kural, veri ve ekran testleri |

## Bölümleri yeniden üretmek
```sh
python3 tools/wordgen/build_word_data.py
```
Üretici her çalıştırmada aynı sonucu verir. Her bulmacayı denetler: kelimeler çarktaki harflerle yazılabilmeli, sözlükte bulunmalı ve tahta tek parça, çakışmasız bir çapraz bulmaca olmalıdır. Uygunsuz kelimeler, zamir/ek almış biçimler ve çok nadir kısa kelimeler cevap olarak seçilmez. CI, `assets/data` klasörünün üreticiyle uyumlu olduğunu kontrol eder.

## Yerelde çalıştırma ve test
```sh
flutter pub get
flutter analyze
flutter test
flutter create --platforms=android --org com.teknolojix --project-name kelime_bul .
python3 scripts/configure_android.py
python3 scripts/download_backgrounds.py
flutter run
```
`configure_android.py`, uygulama adını "Kelime Bul" yapar ve Google Play'de yayımlanmış uygulamanın paket kimliğini (`com.teknolojix.kelime_rotalari`) korur. Bu kimlik oyuncuya görünmez; değiştirilirse Play mevcut oyunculara güncelleme gönderemez.

## Android APK ve AAB
- **Android test APK** iş akışı her `main` güncellemesinde (veya Actions → Run workflow ile) analiz ve testleri çalıştırır, ardından `kelime-bul-test-apk` arşivinde APK üretir.
- Google Play için kalıcı anahtarla imzalı AAB: [imzalama adımları](PLAY_SIGNING_SETUP.md).

## Kaynaklar ve lisanslar
- **Fotoğraflar:** 50 durağın listesi `tools/places.json` dosyasındadır. İstanbul'daki ilk 8 durağın fotoğrafları [Unsplash Lisansı](https://unsplash.com/license) ile, diğer 42 durağınki Wikimedia Commons'tan yalnızca serbest lisanslı (kamu malı, CC0, CC BY, CC BY-SA) fotoğraflar arasından kullanılır. Derleme sırasında `scripts/download_backgrounds.py` ile indirilir; her fotoğrafın yazarı, lisansı ve kaynağı `assets/backgrounds/credits.json` dosyasına yazılır ve uygulamada Ayarlar → Gizlilik ve kaynaklar ekranında gösterilir.
- **Sözlük:** Madde başlıkları [Vikisözlük](https://tr.wiktionary.org) kaynaklı [mertemin/turkish-word-list](https://github.com/mertemin/turkish-word-list) listesinden (CC BY-SA), kelime sıklıkları [hermitdave/FrequencyWords](https://github.com/hermitdave/FrequencyWords) (OpenSubtitles, CC BY-SA 4.0) verisinden türetilmiştir. Türetilmiş sözlük ve bulmacalar aynı lisansla paylaşılır.
- **Ses efektleri:** `scripts/generate_sounds.py` ile özgün olarak üretilir.

Oyun, kelime çarkı türünün genel mekaniğini kullanan özgün bir yapımdır; başka oyunlara ait görsel, logo veya içerik kullanılmaz.
