# Bursa Sokakları

Tarayıcıda çalışan, tek dosyalık bir Bursa araba oyunu. `bursa-semalari.html` dosyasını açmak yeterli; internet gerekmez. (Klasör ve dosya adı, oyunun uçakla başlayan ilk sürümünden kaldı.)

Üç kip var: şehirde gezi (16 yer), taksi vardiyası ve Uludağ tırmanışı.

- `bursa-semalari.html`: oyunun kendisi (three.js, arazi, yol, bina ve yazı tipi içinde gömülü)
- `src/`: kaynak kod. Araba `50-car.js`, trafik ve yol tarifi `55-street.js`, sürüş ve kipler `70-game.js`
- `data/`: gömülen veri
- `build.mjs`: `node build.mjs` ile tek dosyayı yeniden üretir
- `tools/`: ham haritalardan `data/` üreten Python betikleri. Hazırlandıkları klasöre göre yazıldılar, tekrar çalıştırmak için yolları düzenlemek gerekir. Yolları `roads.py`, yollarla çakışan binaları `bld_clear.py` ve `bld_pack.py` hazırlar.

## Kontroller

| Tuş | İş |
| --- | --- |
| W ↑ / S ↓ | gaz / fren, geri |
| A D / ← → | direksiyon |
| Boşluk | el freni |
| Shift | turbo |
| C | kamera |
| M | harita, yol tarifi |
| N | sıradaki yer |
| R | yola dön |
| H, L | korna, farlar |
| T, B | saat, hava |
| O | radyo |
| J | göstergeleri gizle |
| K, P | sinema, fotoğraf |

Telefonda dokunmatik kumanda çıkar, oyun kolu da çalışır.

## Veri kaynakları

Arazi: Copernicus / AWS Terrain Tiles. Görüntü: Sentinel-2 ve ESA WorldCover 2021. Yol ve binalar: Overture Maps, © OpenStreetMap katkıcıları (ODbL). Yazı tipi: Archivo (OFL). 3B: three.js (MIT).

## Performans notları

- Binalar parça içinde büyükten küçüğe sıralıdır; uzak parçalarda ekranda ~2,6 pikselden küçük kalanlar çizilmez.
- Camiler ve minareler iki ayrıntı düzeyindedir (`Props.pair`).
- Yakın gölge haritası yalnız kamera 22 m kayınca, arazi gölgesi 32 kareye bölünerek yenilenir.
- Ağaçlar üç, trafik iki ayrıntı düzeyindedir: yakındaki araçlar gerçek model, uzaktakiler yalnız ışık.
- `Main.adapt` ortanca kare süresine bakar ve bir noktada durur. Güncel kare hızı mola menüsünde yazar.
- `data/three.iife.min.js` içinde PMREM `GGX_SAMPLES` 256 yerine 48'dir.
