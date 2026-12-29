# Bursa Sokakları

Tarayıcıda çalışan, tek dosyalık bir Bursa açık dünya oyunu. `bursa-semalari.html` dosyasını açmak yeterli; internet gerekmez. (Klasör ve dosya adı, oyunun uçakla başlayan ilk sürümünden kaldı.)

Kip seçilmez, tek bir şehir var. Oyuncu Güneştepe'de arabasının yanında başlar; yürür, arabasına ya da park etmiş başka bir araca biner. İşler şehrin içindedir:

- turuncu işaretli dükkânlardan paket alıp gerçek adlı apartmanlara götürmek (her gün başka dükkânlar)
- yol kenarında el eden yolcular, gerçek taksi duraklarından başlayan vardiya
- Uludağ tırmanışı: rotanın başladığı yerde
- gerçek benzin istasyonlarında yakıt, gerçek oto tamircilerde onarım

Yer, araba, cüzdan, yakıt, hasar, saat, hava ve gezilen mahalleler tarayıcıda (`bs_dunya`) saklanır. Sayfa claude.ai'de `db` ve `user` yetkisiyle açıldıysa kayıt hesaba da yazılır (`data/users/<id>/oyun`), telefon ve bilgisayar aynı yerden sürer.

- `bursa-semalari.html`: oyunun kendisi (three.js, arazi, yol, bina ve yazı tipi içinde gömülü)
- `src/`: kaynak kod. Araba `50-car.js`, trafik ve yol tarifi `55-street.js`, yayalar `56-people.js`, ağaç ve çimen `47-flora.js`, sürüş ve oyun akışı `70-game.js`, yürüyüş, araç değiştirme, işler ve kayıt `75-dunya.js`
- `data/`: gömülen veri
- `build.mjs`: `node build.mjs` ile tek dosyayı yeniden üretir
- `tools/`: ham haritalardan `data/` üreten Python betikleri. Hazırlandıkları klasöre göre yazıldılar, tekrar çalıştırmak için yolları düzenlemek gerekir. Yolları `roads.py`, eksik binaları ve bina yüksekliklerini `yuk0_indir.py`–`yuk5_birlestir.py`, bina hatlarını, tabelaları ve apartman adlarını `bina1.py`, `bina2.py`, `bina3.py`, park, ağaç ve mahalle katmanlarını `arazi.py`, PBR malzemelerini (renk, yükseklik, normal, pürüzlülük, girinti gölgesi) `doku_indir.py` ve `doku.py` hazırlar.

## Kontroller

| Tuş | İş |
| --- | --- |
| W A S D / oklar | yürü, sür |
| F | arabaya bin, in |
| E | paket al, teslim et, benzin, tamir, iş başlat |
| Shift | koş, turbo |
| Boşluk | zıpla, el freni |
| Fare | yürürken etrafa bak |
| C | kamera, yürürken göz hizası |
| M | harita, işler, yol tarifi |
| G | kendi arabanı yanına getirt |
| X | işi bırak |
| N | görülecek sıradaki yer |
| R | yola dön |
| H, L | korna (yürürken el salla), farlar |
| T, B | saat, hava |
| O | radyo |
| J | göstergeleri gizle |
| K, P | sinema, fotoğraf |

Telefonda dokunmatik kumanda çıkar, oyun kolu da çalışır.

## Veri kaynakları

Arazi: Copernicus / AWS Terrain Tiles. Görüntü: Sentinel-2 ve ESA WorldCover 2021. Yol, bina ve işletme adları: Overture Maps, © OpenStreetMap katkıcıları (ODbL). Overture'da bulunmayan binalar ve bina yükseklikleri: 3D-GloBFP, Che ve ark. 2024 (CC BY 4.0, zenodo.org/records/11391077; yükseklikler ayarlandı); GHSL GHS-BUILT-H R2023A, Avrupa Komisyonu JRC. Yüzey dokuları: Poly Haven (CC0). Yazı tipi: Archivo (OFL). 3B: three.js (MIT).

## Performans notları

- Binalar parça içinde büyükten küçüğe sıralıdır; uzak parçalarda ekranda ~2,6 pikselden küçük kalanlar çizilmez.
- Camiler ve minareler iki ayrıntı düzeyindedir (`Props.pair`).
- Yakın gölge haritası yalnız kamera 22 m kayınca, arazi gölgesi 32 kareye bölünerek yenilenir.
- Yakın ağaçlar gerçek model, uzaktakiler aynı modelin açılışta çekilmiş görüntüsüdür (`Flora.bake`). Uzak ağaç ve çimenin ışığı köşe başına hesaplanır.
- Fotoğraf dokuları 9 katmanlı tek dizidedir (`G.tPh`): RGB ortalamaya oran, A yükseklik. Düşük kalitede 512, diğerlerinde 1024 piksel.
- Trafik iki ayrıntı düzeyindedir: yakındaki araçlar gerçek model, uzaktakiler yalnız ışık.
- `Main.adapt` ortanca kare süresine bakar ve bir noktada durur. Güncel kare hızı mola menüsünde yazar.
- `data/three.iife.min.js` içinde PMREM `GGX_SAMPLES` 256 yerine 48'dir.
