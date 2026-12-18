# Play Store ekran görüntüleri

`store/screenshots/` altındaki 1080x1920 görseller bu klasördeki iki betikle
GitHub Actions'ta (`.github/workflows/store-screenshots.yml`) üretilir:

1. Oyun web için derlenir; durak fotoğrafları `scripts/download_backgrounds.py` ile indirilir.
2. `shot.js` örnek bir oyuncu ilerlemesiyle 8 ekranı yakalar (1170x2532).
3. `compose.py` her ekranı başlıkla birlikte telefon çerçevesine yerleştirir.

İş akışı Actions sekmesinden elle çalıştırılabilir; sonuçları dala commit eder.
