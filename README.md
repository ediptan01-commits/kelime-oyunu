# Kelime Bul 🧭

Harf çarkında parmağını gezdirerek Türkçe kelimeler oluşturduğun, kesişen bulmacaları tamamlayarak Türkiye'nin 50 tarihi yerini, dev projesini ve doğal güzelliğini gezdiğin çevrimdışı bir Flutter mobil oyunu.

## Oyunda neler var?
- **800 bölüm, 50 durak.** Ayasofya'dan Selimiye'ye tarihi yapılar; 1915 Çanakkale Köprüsü, Marmaray, Keban Barajı gibi dev projeler; Kapadokya, Pamukkale, Ölüdeniz, Uzungöl gibi doğal güzellikler. 4 harfli kolay bulmacalarla başlar, 7 harfli büyük bulmacalara kadar zorlaşır.
- **Bonus kelimeler.** Bulmacada olmayan ama sözlükte bulunan her kelime (≈28.000 kelimelik çevrimdışı sözlük) altın kazandırır. 10 bonus kelimede kavanoz dolar ve ek altın verir.
- **Günlük bulmaca.** Her gün herkes için aynı yeni bulmaca; üst üste çözülen günler seriyi ve ödülü büyütür, sonuç telefonun paylaşma menüsüyle paylaşılabilir.
- **Günlük görevler.** Her gün 3 görev (kelime bul, bölüm bitir, kombo yap…); üçü bitince ekstra sandık ödülü.
- **Giriş takvimi ve şans çarkı.** 7 günlük, giderek büyüyen giriş ödülü; günde bir bedava çark çevirme (altın veya ücretsiz ipucu).
- **Dört tür ipucu.** 💡 sıradaki boş harf, 🎯 seçilen kutu, 🚀 4 rastgele harf, 🔤 bütün bir kelime. Ücretsiz ipuçları önce kullanılır. İpucusuz bitirilen bölüm 3 yıldız verir.
- **Kombo.** 10 saniye içinde art arda bulunan kelimeler kombo yapar ve ekstra altın kazandırır.
- **Zamana karşı modu.** 60 saniyede bulabildiğin kadar kelime; her kelime +3 saniye, rekor kaydı.
- **Kartpostal albümü ve bilgi yarışması.** Her durağın 16 bölümü bitince o yerin fotoğraflı kartpostalı kazanılır ve "Bu yer hangi ilimizde?" sorusu sorulur.
- **Türkiye haritası.** Tamamlanan duraklar, şu anki durak ve gezilen rota harita üzerinde.
- **Seviye ve unvanlar.** Puan biriktikçe oyuncu seviyesi yükselir (Çaylak → Kelime Sultanı), her seviye altın kazandırır.
- **Mağaza.** Oyun içi altınla harf ve kutu temaları.
- **İlk açılış eğitimi**, animasyonlu harf uçuşları, konfeti, başarılar ve istatistikler, ses/titreşim ayarları.
- **Günlük hatırlatma (isteğe bağlı).** Akşam 19:30'da cihazda oluşturulan yerel bildirim; Ayarlar'dan kapatılabilir.
- Google AdMob reklamları: menü ekranlarının altında banner ve isteğe bağlı ödüllü reklam (günde en fazla 10; altın veya ipucu verir). Bulmaca ekranında reklam yoktur. Avrupa için Google'ın izin formu (UMP) gösterilir.
- Hesap, satın alma veya analiz yoktur; ilerleme yalnızca cihazda saklanır, oyun internetsiz de oynanır.
- Reklam kimlikleri: `lib/src/ads.dart` (reklam birimleri) ve `scripts/configure_android.py` (AdMob uygulama kimliği). Şu an Google'ın test kimlikleri kullanılıyor.

## Proje yapısı
| Yol | İçerik |
| --- | --- |
| `lib/main.dart` | Uygulamanın başlangıcı |
| `lib/src/models.dart` | Bulmaca, durak ve oyun verisinin okunması |
| `lib/src/game_session.dart` | Bir bulmacanın kuralları (kelime, bonus, ipucu, yıldız) |
| `lib/src/progress.dart` | İlerleme, altın ekonomisi, günlük seri, görevler, takvim, çark, seviye ve kayıt |
| `lib/src/meta.dart` | Görevler, giriş ödülleri, çark dilimleri, seviye ve unvanlar, durak sorusu |
| `lib/src/board_theme.dart` | Mağazadaki harf temaları |
| `lib/src/reminders.dart` | Yerel günlük hatırlatma bildirimleri |
| `lib/src/screens/` | Eğitim, ana sayfa, oyun, bölümler, harita, albüm, başarılar, mağaza, çark, zamana karşı, görevler |
| `lib/src/widgets/` | Harf çarkı, bulmaca tahtası, iletişim kutuları |
| `assets/data/` | Üretilmiş sözlük, bölümler, günlük bulmacalar ve Türkiye sınırı (`turkey.json`, Natural Earth, kamu malı) |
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
- **Fotoğraflar:** 50 durağın listesi `tools/places.json` dosyasındadır. Tüm fotoğraflar Wikimedia Commons'tan yalnızca serbest lisanslı (kamu malı, CC0, CC BY, CC BY-SA) fotoğraflar arasından kullanılır. Derleme sırasında `scripts/download_backgrounds.py` ile indirilir; her fotoğrafın yazarı, lisansı ve kaynağı `assets/backgrounds/credits.json` dosyasına yazılır ve uygulamada Ayarlar → Gizlilik ve kaynaklar ekranında gösterilir.
- **Sözlük:** Madde başlıkları [Vikisözlük](https://tr.wiktionary.org) kaynaklı [mertemin/turkish-word-list](https://github.com/mertemin/turkish-word-list) listesinden (CC BY-SA), kelime sıklıkları [hermitdave/FrequencyWords](https://github.com/hermitdave/FrequencyWords) (OpenSubtitles, CC BY-SA 4.0) verisinden türetilmiştir. Türetilmiş sözlük ve bulmacalar aynı lisansla paylaşılır.
- **Ses efektleri:** `scripts/generate_sounds.py` ile özgün olarak üretilir.

Oyun, kelime çarkı türünün genel mekaniğini kullanan özgün bir yapımdır; başka oyunlara ait görsel, logo veya içerik kullanılmaz.
