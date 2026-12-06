# Yapay Zekâ Ajanları Açık Oturum Videosu

Bir moderatör ve üç panelistten oluşan yapay zekâ ajanları verilen bir konuyu tartışır.
Betik tartışmayı yazdırır, her ajanı kendi sesiyle seslendirir, avatarlarını üretir ve hepsini
altyazılı, "canlı yayın" görünümlü bir MP4 videoya dönüştürür.

## Kurulum

```bash
pip install -r requirements.txt
```

`ffmpeg` kurulu olmalı. `OPENAI_API_KEY` ortam değişkeni tanımlı olmalı.

## Kullanım

```bash
python uret.py --konu "Sosyal medya 16 yaş altına yasaklanmalı mı?"
```

Video `cikti/<konu>/acik-oturum.mp4` olarak kaydedilir.

| Parametre | Açıklama |
|---|---|
| `--konu` | Tartışma konusu (varsayılan: `ayarlar.py` içindeki `KONU`) |
| `--tur` | Moderatörün soru turu sayısı; videonun uzunluğunu belirler (varsayılan 4) |
| `--yeni-senaryo` | Aynı konu için tartışmayı baştan yazdırır |

Adımlar önbelleklidir. Senaryoyu beğenmezseniz `cikti/<konu>/senaryo.json` dosyasını elle
düzenleyip `sesler/` klasörünü silerek yeniden çalıştırabilirsiniz.

## Nasıl çalışır

1. **`senaryo.py`**: Her ajan ayrı kişilik talimatıyla çağrılır. Moderatör sözü verir, bir "yönetmen" çağrısı
   son konuşmaya en ilginç karşılığı kimin vereceğini seçer, sonra kapanış turu yapılır.
2. **`medya.py`**: Her satır `gpt-4o-mini-tts` ile ajanın sesi ve ses tarzıyla seslendirilir;
   avatarlar `gpt-image-2` ile üretilir (başarısız olursa basit bir avatar çizilir).
3. **`video.py`**: Pillow ile stüdyo karesi çizilir (konuşan vurgulanır, altyazı alt bantta), ffmpeg ile
   konuşanın altına ses dalgası eklenir ve bölümler birleştirilir.

Katılımcıların adlarını, kişiliklerini, seslerini ve renklerini `ayarlar.py` dosyasından değiştirebilirsiniz.
