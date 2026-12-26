# Kelime Bul — Google Play mağaza metinleri

## Uygulama adı
Kelime Bul

## Kısa açıklama
Harfleri birleştir, kelimeleri bul, Türkiye'yi baştan sona gez!

## Uzun açıklama
Kelime Bul ile harf çarkında parmağını gezdir, Türkçe kelimeleri bul ve kesişen bulmacaları tamamla. Her durak seni Türkiye'nin bir güzelliğine götürür: Ayasofya'dan 1915 Çanakkale Köprüsü'ne, Kapadokya'dan Uzungöl'e!

• 800 bölüm: kolaydan zora, 4 harften 7 harfe
• 50 durak: tarihi yapılar, dev köprü ve barajlar, eşsiz doğal güzellikler; her durakta fotoğraflı kartpostal
• Her gün yeni günlük bulmaca, seri ödülleri ve paylaşılabilir sonuç
• Günlük görevler, 7 günlük giriş ödülü ve her gün bedava şans çarkı
• Zamana karşı modu: 60 saniyede rekor kır
• Türkiye haritasında rotanı izle, her durakta "Hangi ilimizde?" sorusunu bil
• 28.000 kelimelik sözlük: bulmacada olmayan kelimeler de bonus altın kazandırır
• Kombo yap, ekstra altın kazan; dört farklı ipucu
• Seviye atla, yeni unvanlar kazan, mağazadan harf temaları al
• Başarı rozetleri ve istatistikler
• Ses ve titreşim efektleri, açıp kapatılabilir
• İnternetsiz de oynanır, üyelik gerekmez

## Kategori
Oyunlar → Kelime

## Sürüm notları (1.5.1)
• Mağazada reklam izleyerek bedava altın kazan
• Altının yetmediğinde reklam izleyip ücretsiz ipucu al
• Avrupa'daki oyuncular için reklam gizlilik seçenekleri

## Sürüm notları (1.4.0)
• Günlük görevler, giriş ödülü takvimi ve şans çarkı
• Zamana karşı modu
• Türkiye haritası ve durak bilgi yarışması
• Yeni ipuçları (rastgele harfler, kelime aç) ve kombo ödülü
• Oyuncu seviyesi, unvanlar ve tema mağazası
• İlk açılış eğitimi, uçan harfler ve konfeti animasyonları
• Sonuç paylaşma ve isteğe bağlı günlük hatırlatma

## Sürüm notları (1.3.0)
• 18 bölüm yerine 800 bölüm ve Türkiye'den 50 durak
• Günlük bulmaca ve seri ödülleri
• Bonus kelimeler ve bonus kavanozu
• Yıldızlar, kartpostal albümü ve başarı rozetleri
• Yeni ipucu: istediğin kutuyu aç
• Yenilenen oyun ekranı, animasyonlar, titreşim

## Önerilen veri güvenliği yanıtları — nihai AAB denetiminden sonra onaylanmalı
(AdMob için Google'ın rehberi: https://developers.google.com/admob/android/privacy/play-data-disclosure)
- Veri toplanıyor mu: Evet (AdMob SDK'sı). Paylaşılıyor mu: Evet (Google, reklam amacıyla)
- Konum → Yaklaşık konum (IP'den): toplanır/paylaşılır — Reklam veya pazarlama, Dolandırıcılık önleme
- Uygulama etkinliği → Uygulama etkileşimleri: toplanır/paylaşılır — Reklam, Analiz
- Uygulama bilgileri ve performans → Kilitlenme günlükleri, Teşhis: toplanır/paylaşılır — Analiz
- Cihaz veya diğer kimlikler → Reklam kimliği: toplanır/paylaşılır — Reklam, Dolandırıcılık önleme
- Veriler aktarım sırasında şifrelenir: Evet
- Kullanıcı veri silme isteyebilir mi: Reklam kimliği cihaz ayarlarından sıfırlanabilir/silinebilir
- Giriş/hesap: yok
- Reklam: VAR (Google AdMob — banner + isteğe bağlı ödüllü)
- Bulut senkronizasyonu: yok
- Uygulama içi satın alma: yok (oyun içi altın yalnızca oynayarak kazanılır)
- Bildirimler: isteğe bağlı, cihazda planlanan yerel hatırlatma; veri toplanmaz
- Oyun ilerlemesi: yalnızca cihazda

## Mağaza yayını kontrolü
- Uygulama paket kimliği: com.teknolojix.kelime_rotalari (yayımlanmış uygulamanın kimliği; değiştirilmemeli)
- Sürüm: 1.5.1 (versionCode 11). 1.5.0, reklam SDK'sı yüzünden açılışta çöküyordu; yüklenmemeli.
- Google Play App Signing: etkinleştirilmeli
- Veri güvenliği, içerik derecelendirmesi, hedef kitle, reklam beyanı ve gizlilik politikası URL'si Play Console'da tamamlanmalı
- Güncel Google Play targetSdk şartı: API 36 veya üstü (2026-08-31 itibarıyla). AAB hedef API ayrıca doğrulanmalı
- Sözlük ve bulmaca verisi CC BY-SA lisanslı kaynaklardan türetilmiştir; atıflar uygulamada Ayarlar → Gizlilik ve kaynaklar ekranındadır

## Reklam eklendiğinde yapılacaklar (1.5.0 ile kod tarafı yapıldı; Play Console adımları senin)
- Play Console → Uygulama içeriği → Reklamlar: "Evet, uygulamam reklam içeriyor" olarak güncellenmeli (mağazada "Reklam içerir" etiketi çıkar)
- Veri güvenliği formu: reklam SDK'sının topladığı veriler (reklam kimliği, cihaz bilgisi, yaklaşık konum vb.) ve üçüncü tarafla paylaşım beyan edilmeli
- `PRIVACY_POLICY.md` ve uygulamadaki "Gizlilik ve kaynaklar" metni: reklam sağlayıcısının adı, toplanan veriler ve gizlilik politikası bağlantısı eklenmeli
- Android 13+ için `com.google.android.gms.permission.AD_ID` izni (AdMob kendi ekler) ve Play'deki reklam kimliği beyanı
- Avrupa/İngiltere kullanıcıları için Google'ın onay formu (UMP / CMP) gösterilmeli
- Hedef kitle çocukları da kapsıyorsa yalnızca "aileler için onaylı" reklam ayarları kullanılmalı
- Uzun açıklamadaki özellik listesi reklam durumuyla çelişmemeli
