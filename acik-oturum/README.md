# Yapay Zekâ Ajanları Açık Oturum Videosu

Yuvarlak bir masanın etrafında oturan neon hologram yapay zekâ ajanları (bir moderatör ve dört panelist)
verilen bir konuyu tartışır. Betik tartışmayı yazdırır, her ajanı kendi sesiyle seslendirir ve 3D sahneyi
kelime kelime vurgulanan altyazılarla birlikte MP4 olarak kaydeder. Varsayılan biçim dikeydir
(Reels/TikTok/Shorts, 1080x1920).

## Kurulum

```bash
pip install -r requirements.txt
cd sahne && npm install && cd ..
```

Gerekenler: `ffmpeg`, Node.js, Playwright Chromium (`npx playwright install chromium`) ve
`OPENAI_API_KEY` ortam değişkeni.

## Kullanım

```bash
python uret.py --konu "Sosyal medya 16 yaş altına yasaklanmalı mı?"
```

Video `cikti/<konu>/acik-oturum-dikey.mp4` olarak kaydedilir.

| Parametre | Açıklama |
|---|---|
| `--konu` | Tartışma konusu (varsayılan: `ayarlar.py` içindeki `KONU`) |
| `--tur` | Moderatörün soru turu sayısı; 2 tur ≈ 2,5 dakika |
| `--yeni-senaryo` | Aynı konu için tartışmayı baştan yazdırır |
| `--yatay` | 1920x1080 yatay video üretir |

Adımlar önbelleklidir. Senaryoyu beğenmezseniz `cikti/<konu>/senaryo.json` dosyasını elle
düzenleyip `sesler/` klasörünü silerek yeniden çalıştırabilirsiniz.

## Nasıl çalışır

1. **`senaryo.py`**: Her ajan ayrı kişilik talimatıyla çağrılır. Moderatör sözü verir, bir "yönetmen"
   çağrısı son konuşmaya en ilginç karşılığı kimin vereceğini seçer (hiç konuşmamış olanlara öncelik verir).
   Ardından kapanış turu yapılır.
2. **`medya.py`**: Her satır `gpt-4o-mini-tts` ile ajanın sesi ve ses tarzıyla seslendirilir.
3. **`video.py`**: Whisper ile kelime zamanları çıkarılır, tek ses kanalı ve ses şiddeti zarfı hazırlanır.
4. **`sahne/`**: Three.js sahnesi (`index.html`) başsız Chromium'da kare kare çizilir (`kaydet.mjs`).
   Konuşan ajan parlar, ses şiddetiyle nabız atar ve kamera ona doğru kayar; masanın ortasındaki küre
   konuşanın rengine bürünür.

Katılımcıların adlarını, kişiliklerini, seslerini, renklerini ve masadaki yerlerini `ayarlar.py`
dosyasından değiştirebilirsiniz. Çizim yazılım tabanlı WebGL ile yapıldığı için 3 dakikalık video
yaklaşık 15 dakikada kaydedilir. `SAHNE_OLCEGI` düşürülürse süre kısalır.
