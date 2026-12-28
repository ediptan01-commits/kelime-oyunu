// ───────────────────────── Kayıt ve gezilecek yerler ─────────────────────────
const store = { get(k, d) { try { return JSON.parse(localStorage.getItem('bs_' + k)) ?? d; } catch { return d; } }, set(k, v) { try { localStorage.setItem('bs_' + k, JSON.stringify(v)); } catch { } } };
const PLACES = [
  ['ulucami', 'Ulu Cami', 160, 1785, 420, 'Yıldırım Bayezid 1399 dolaylarında yaptırdı. Yirmi kubbesi, iki minaresi ve içinde bir şadırvanı var.'],
  ['saat', 'Tophane Saat Kulesi', -206, 1378, 380, 'II. Abdülhamid döneminden kalma, 33 metre. Hemen yanında Osman Gazi ile Orhan Gazi yatıyor.'],
  ['yesil', 'Yeşil Türbe', 1265, 2064, 380, 'Çelebi Sultan Mehmed’in türbesi, 1421. Şehre “Yeşil Bursa” dedirten turkuaz çiniler bunlar.'],
  ['emir', 'Emir Sultan', 1788, 2094, 380, 'Yıldırım Bayezid’in damadı Emir Sultan’ın külliyesi. 1855 depreminden sonra yeniden yapıldı.'],
  ['muradiye', 'Muradiye Külliyesi', -1147, 996, 380, 'II. Murad’ın külliyesi. Bahçesinde şehzade ve hanedan türbeleri sıralanır.'],
  ['gunestepe', 'Güneştepe', -5372, -5810, 420, 'Osmangazi’nin kuzeyinde, Yunuseli’nin yanı başında bir mahalle. Sokak, dükkân ve apartman adları açık haritadaki gibi.'],
  ['timsah', 'Timsah Arena', -4296, -1189, 520, 'Bursaspor’un 43 bin kişilik evi. Dış kabuğu timsah pulu, ağzı açık kafası Uludağ’a bakıyor.'],
  ['yunuseli', 'Yunuseli Havaalanı', -4638, -3692, 700, 'Şehrin ortasındaki küçük havaalanı, pisti 1360 metre. Uçaklar buradan Marmara’ya bakarak kalkar.'],
  ['teleferik', 'Teleferik, Teferrüç', 1979, 3202, 450, 'Türkiye’nin ilk teleferiği 1963’te buradan kalktı. Kabinleri Oteller Bölgesi’ne kadar izleyebilirsin.'],
  ['oteller', 'Uludağ Oteller Bölgesi', 6900, 10300, 900, 'Kayak merkezi. Aşağıdaki telesiyejler gerçek yerlerinde duruyor.'],
  ['zirve', 'Uludağ’da yolun sonu', 6102, 11857, 1100, 'Haritada yolların çıktığı en yüksek yer, 2043 metre. 2543 metrelik zirve için buradan sonrası yürüyüş.'],
  ['cumali', 'Cumalıkızık', 9540, 2709, 600, 'Osmanlı’nın kuruluşundan kalma köy, 2014’ten beri UNESCO Dünya Mirası.'],
  ['mudanya', 'Mudanya', -14374, -19171, 1100, 'Mudanya Mütarekesi 11 Ekim 1922’de bu kıyıda imzalandı.'],
  ['tirilye', 'Tirilye', -22400, -21350, 900, 'Taş evleri, eski kiliseleri ve zeytiniyle bilinen balıkçı kasabası.'],
  ['gemlik', 'Gemlik', 8300, -25470, 1100, 'Antik Kios. Körfezin dibinde, sofralık zeytinin başkenti.'],
  ['golyazi', 'Gölyazı', -32566, 3553, 1000, 'Uluabat Gölü’nde yarımadaya kurulu köy, antik Apollonia.'],
  ['iznik', 'İznik Gölü', 24107, -25636, 3000, 'Türkiye’nin beşinci büyük gölü. 2014’te sularının altında bir bazilika bulundu.']
].map(([id, name, x, z, r, txt]) => ({ id, name, x, z, r, txt }));
