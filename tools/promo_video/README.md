# Tanıtım videosu

`store/video/kelime-bul-tanitim.mp4`: 1080x1920, 30 fps, yaklaşık 30 saniye,
müzikli dikey tanıtım videosu (Instagram Reels, TikTok, YouTube Shorts ve Play).

GitHub'daki **Promo video** iş akışı videoyu baştan üretir:

1. Oyunun web sürümü derlenir; durak fotoğrafları ve ses efektleri indirilir/üretilir.
2. `record.js` oyunu Chromium'da açar, örnek bir oyuncuyla sahneleri oynar
   (ana ekran, ZEYTİN/NİYET/YEN/TEN kelimeleriyle bir bölümü bitirme, harita,
   albüm, şans çarkı) ve ekran karelerini kaydeder.
3. `make_video.py` kareleri Play ekran görüntüleriyle aynı tasarımdaki telefon
   çerçevesine yerleştirir, başlıkları, açılış ve kapanış kartlarını ekler.
   Müzik bu betikte sentezlenir (telif sorunu yok); dokunma, kelime bulma ve
   bölüm bitirme anlarına oyunun kendi ses efektleri eklenir.

Başlıkları ya da sahne sürelerini değiştirmek için `make_video.py` içindeki
`SCENES` listesini düzenle ve iş akışını çalıştır.
