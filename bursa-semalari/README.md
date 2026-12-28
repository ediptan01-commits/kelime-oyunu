# Bursa Semaları

Tarayıcıda çalışan, tek dosyalık bir Bursa uçuş oyunu. `bursa-semalari.html` dosyasını açmak yeterli; internet gerekmez.

- `bursa-semalari.html`: oyunun kendisi (three.js, arazi, yol, bina ve yazı tipi içinde gömülü)
- `src/`: kaynak kod
- `data/`: gömülen veri
- `build.mjs`: `node build.mjs` ile tek dosyayı yeniden üretir
- `tools/`: ham haritalardan `data/` üreten Python betikleri. Hazırlandıkları klasöre göre yazıldılar, tekrar çalıştırmak için yolları düzenlemek gerekir.

## Kontroller

| Tuş | İş |
| --- | --- |
| W S / ↑ ↓ | alçal, yüksel (pistte W gaz) |
| A D / ← → | yatış |
| Q E | dümen |
| Shift, Z | gaz artır, azalt |
| Boşluk | turbo |
| C | kamera |
| G, F | iniş takımı, flap |
| T, B | saat, hava |
| M | harita |
| K, P | sinema, fotoğraf |
| N | fareyle uçuş |

Telefonda dokunmatik kumanda çıkar, oyun kolu da çalışır.

## Veri kaynakları

Arazi: Copernicus / AWS Terrain Tiles. Görüntü: Sentinel-2 ve ESA WorldCover 2021. Yol ve binalar: Overture Maps, © OpenStreetMap katkıcıları (ODbL). Yazı tipi: Archivo (OFL). 3B: three.js (MIT).
