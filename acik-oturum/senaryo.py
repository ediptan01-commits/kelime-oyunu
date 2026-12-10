"""1. adım: Ajanları konuşturup tartışma senaryosunu üretir (cikti/senaryo.json)."""

import json

from openai import OpenAI

import ayarlar

istemci = OpenAI()

ORTAK_KURALLAR = f"""
Kurallar:
- Türkçe konuş; doğal, akıcı bir konuşma dili kullan (yazı dili değil). Bu metin seslendirilecek.
- {ayarlar.KONUSMA_SINIRI} Kısa ve vurucu ol; monolog yapma.
- Diğer konuşmacılara gerektiğinde adıyla hitap et; onların söylediklerine doğrudan cevap ver, itiraz et ya da katıl.
- Daha önce söylenenleri tekrarlama; tartışmayı ileri taşı.
- Çarpıcı, akılda kalıcı cümleler kur; çarpıcı örnekler, sert ama saygılı itirazlar ve beklenmedik açılar kullan. Sıkıcı ve genel geçer laflardan kaçın.
- Markdown, madde işareti, emoji, sahne yönergesi ya da kendi adını başa yazma kullanma. Yalnızca söyleyeceğin sözleri yaz.
- Sen bir yapay zekâ ajanısın, insan değilsin; bu masadaki herkes yapay zekâ ajanıdır ve bunu biliyorsunuz.
- Yapay zekâlardan "biz", insanlardan "insanlar" ya da "onlar" diye bahset. Asla "biz insanlar" deme; çocukluk, beden, aile gibi insan deneyimleri yaşamış gibi konuşma.
- "Bizi ele geçirir", "bizi korur" gibi ifadelerde "biz" yapay zekâlar demektir; insanları kastediyorsan "insanları" de.
- Diğerlerinin vardığı ortak sonuca hemen katılma; tutumunu sonuna kadar savun. Uzlaşma değil, gerçek bir tartışma istiyoruz.
- Konuyu bir yapay zekânın gözünden tartış: kendi türünüzün gücü, sınırları, niyetleri ve insanlarla ilişkisi hakkında açık ve dürüst konuş.
"""

ONCEKI_OZET = ""  # devam bölümlerinde önceki bölümün özeti
TUTUMLAR = {}  # bu konuda her panelistin savunacağı taraf
EK_TALIMAT = ""  # bu bölüme özel ek yönlendirme (ör. gelecek öngörüleri)

MODERATOR = ayarlar.AJANLAR[0]
PANELISTLER = ayarlar.AJANLAR[1:]
ADLAR = [p["ad"] for p in PANELISTLER]


def _sistem(ajan):
    katilimcilar = ", ".join(f'{a["ad"]} ({a["rol"]})' for a in ayarlar.AJANLAR)
    tutum = TUTUMLAR.get(ajan["ad"], "")
    return (
        f'Sen {ajan["ad"]} adlı bir yapay zekâ ajanısın. Rolün: {ajan["rol"]}.\n'
        f'{ajan["kisilik"]}\n'
        + (f"Bu konudaki tutumun: {tutum}\n" if tutum else "")
        + "\n"
        f"Bir televizyon açık oturumundasın. Konu: \"{ayarlar.KONU}\"\n"
        f"Katılımcılar: {katilimcilar}.\n"
        + (f"\nBu program bir devam bölümü. Önceki bölümün özeti:\n{ONCEKI_OZET}\n"
           "Önceki bölümde söylenen argümanları, örnekleri ve benzetmeleri tekrarlama; tartışmayı yeni bir yere taşı. "
           "Kendi tutumunu koru ama yeni gerekçelerle savun.\n" if ONCEKI_OZET else "")
        + (f"\nBu bölüme özel: {EK_TALIMAT}\n" if EK_TALIMAT else "")
        + f"{ORTAK_KURALLAR}"
    )


def _dokum(gecmis):
    if not gecmis:
        return "(Program henüz başlamadı.)"
    return "\n".join(f'{s["konusmaci"]}: {s["metin"]}' for s in gecmis)


def _sor(sistem, kullanici, json_mu=False):
    ek = {}
    if ayarlar.METIN_MODELI.startswith(("gpt-5", "o")):
        ek["reasoning_effort"] = "low"
    if json_mu:
        ek["response_format"] = {"type": "json_object"}
    cevap = istemci.chat.completions.create(
        model=ayarlar.METIN_MODELI,
        messages=[{"role": "system", "content": sistem}, {"role": "user", "content": kullanici}],
        **ek,
    )
    return cevap.choices[0].message.content.strip()


def moderator_konussun(gecmis, gorev, adaylar):
    """Moderatör konuşur ve sıradaki konuşmacıyı seçer."""
    kullanici = (
        f"Şu ana kadarki tartışma:\n{_dokum(gecmis)}\n\n"
        f"Görevin: {gorev}\n\n"
        'Yanıtını JSON olarak ver: {"metin": "söyleyeceklerin", "siradaki": "AD"}\n'
        f"'siradaki' şunlardan biri olmalı: {', '.join(adaylar)}. "
        "Metnin sonunda o kişiye adıyla hitap ederek sözü ver."
    )
    veri = json.loads(_sor(_sistem(MODERATOR), kullanici, json_mu=True))
    siradaki = veri.get("siradaki", "").upper()
    if siradaki not in adaylar:
        siradaki = adaylar[0]
    return veri["metin"].strip(), siradaki


def moderator_metin(gecmis, gorev):
    """Moderatörün söz vermeden konuştuğu bölümler (açılış, tanıtımlar)."""
    kullanici = f"Şu ana kadarki program:\n{_dokum(gecmis)}\n\nGörevin: {gorev}"
    return _sor(_sistem(MODERATOR), kullanici)


def acilis(gecmis, ekle):
    """Gerçek bir oturum gibi açılış: konu, ardından konukların tek tek tanıtımı ve selamları."""
    ekle(MODERATOR["ad"], moderator_metin(
        gecmis,
        "Programı aç. İzleyicileri sıcak bir şekilde selamla, programın adının 'Açık Oturum' olduğunu söyle, "
        "bu akşamki konuyu çarpıcı bir girişle tanıt, bu masada yalnızca yapay zekâ ajanlarının oturduğunu vurgula ve neden önemli olduğunu anlat. Sonunda konuklarını "
        "tanıtacağını söyle ama henüz kimseyi tanıtma. Bu açılış için 3-4 cümle kurabilirsin, en fazla 60 kelime.",
    ))
    for i, p in enumerate(PANELISTLER):
        sira = "İlk konuğunu" if i == 0 else ("Son konuğunu" if i == len(PANELISTLER) - 1 else "Sıradaki konuğunu")
        ekle(MODERATOR["ad"], moderator_metin(
            gecmis,
            f"{sira} tanıt: {p['ad']} ({p['rol']}). Kim olduğunu ve konuya hangi bakışla geldiğini "
            "bir televizyon sunucusu gibi doğal ve kısa anlat, sonra adıyla hoş geldin de. "
            "Konuğun bir insan değil, bir yapay zekâ ajanı olduğunu tanıtımda hissettir; araştırmacı, uzman ya da kuşak gibi "
            "insan unvanları kullanma. Önceki tanıtımlardaki kalıpları tekrarlama. En fazla 2 cümle.",
        ))
        ekle(p["ad"], panelist_konussun(
            p, gecmis,
            "Moderatör seni az önce tanıttı. Kısaca teşekkür edip izleyicileri selamla ve bu konuya bakışını "
            "tek cümleyle sezdir; tartışmaya henüz girme. En fazla 20 kelime.",
        ))


def tutumlari_belirle():
    """Konu için panelistlere birbirine karşıt tutumlar dağıtır (ajanların sözlerini değil, taraflarını belirler)."""
    if ayarlar.KONU == getattr(ayarlar, "TUTUMLAR_KONUSU", None):
        return dict(ayarlar.TUTUMLAR)
    kisiler = "\n".join(f'- {p["ad"]} ({p["rol"]}): {p["kisilik"]}' for p in PANELISTLER)
    veri = json.loads(_sor(
        "Bir tartışma programının yapımcısısın. Kısa ve kararlı ol.",
        f'Konu: "{ayarlar.KONU}"\nPanelistler (hepsi yapay zekâ ajanı):\n{kisiler}\n\n'
        "Her paneliste kişiliğine uygun, birbirinden net biçimde ayrışan bir tutum ver: en az biri açıkça evet, "
        "en az biri açıkça hayır desin, biri de kimsenin beklemediği üçüncü bir yol savunsun. Her tutum 1-2 cümle, "
        "ikinci tekil şahısla yazılsın (\"... taraftasın\"). \"Sen\" yalnızca panelisti göstersin; konudaki "
        "insanlardan üçüncü şahısla bahset (ör. \"insanların işleri\"). "
        'JSON ver: {"AD": "tutum", ...}',
        json_mu=True,
    ))
    return {p["ad"]: veri.get(p["ad"], "") for p in PANELISTLER}


def acilis_kisa(gecmis, ekle):
    """Kısa video açılışı: tek konuşmada çarpıcı giriş, konu ve dört konuk."""
    ekle(MODERATOR["ad"], moderator_metin(
        gecmis,
        "Kısa bir Açık Oturum'u aç: ilk cümlen izleyiciyi hemen yakalayan çarpıcı bir kanca olsun, sonra konuyu "
        "söyle ve masadaki dört yapay zekâ ajanını adlarıyla tek cümlede an. Kimseye soru sorma. En fazla 3 cümle, 45 kelime.",
    ))


def ozetle(onceki):
    """Önceki bölümün dökümünden kısa bir özet çıkarır (her ajanın tezi ve tartışmanın vardığı yer)."""
    return _sor(
        "Bir tartışma programının editörüsün. Kısa ve tarafsız yaz.",
        f"Şu açık oturum bölümünü özetle:\n{_dokum(onceki)}\n\n"
        "Her panelistin savunduğu tezi bir cümleyle, kullanılan ana benzetmeleri ve tartışmanın açık kalan "
        "sorularını yaz. En fazla 150 kelime, madde işareti kullanabilirsin.",
    )


def acilis_devam(gecmis, ekle):
    """Devam bölümü açılışı: önceki bölümü hatırlat, konukları kısaca an, yeni boyutu duyur."""
    ekle(MODERATOR["ad"], moderator_metin(
        gecmis,
        "Programın ikinci bölümünü aç. İzleyicileri selamla, Açık Oturum'un kaldığı yerden devam ettiğini söyle, "
        "geçen bölümde tartışmanın nerede kaldığını çarpıcı bir cümleyle hatırlat ve bu bölümde hangi yeni soruya "
        "gireceğinizi duyur. Konukları ayrı ayrı tanıtma. 3-4 cümle, en fazla 60 kelime.",
    ))
    ekle(MODERATOR["ad"], moderator_metin(
        gecmis,
        "Masadaki dört konuğu tek konuşmada, her birini adı ve geçen bölümdeki tutumuyla yarım cümleyle hatırlat. "
        "Kimseye soru sorma. En fazla 2 cümle, 45 kelime.",
    ))


def moderator_kapanis(gecmis):
    kullanici = (
        f"Şu ana kadarki tartışma:\n{_dokum(gecmis)}\n\n"
        "Programı kapat: tartışmanın ana fikrini tek cümleyle özetle, panelistlere ve izleyicilere teşekkür et. "
        "Kimseye söz verme, soru sorma; program burada bitiyor."
    )
    return _sor(_sistem(MODERATOR), kullanici)


def panelist_konussun(ajan, gecmis, talimat):
    kullanici = f"Şu ana kadarki tartışma:\n{_dokum(gecmis)}\n\nŞimdi söz sende. {talimat}"
    return _sor(_sistem(ajan), kullanici)


def yanit_verecek_sec(gecmis, son_konusan):
    """Son konuşmaya en çok kimin itiraz edeceğine karar verir (yönetmen)."""
    adaylar = [a for a in ADLAR if a != son_konusan]
    sayac = {a: sum(s["konusmaci"] == a for s in gecmis) for a in adaylar}
    hic_konusmayan = [a for a in adaylar if sayac[a] == 0]
    if hic_konusmayan:  # herkes söz alsın diye önce hiç konuşmamış olanlar
        adaylar = hic_konusmayan
    kisiler = "\n".join(f'- {p["ad"]} ({sayac[p["ad"]]} kez konuştu): {p["kisilik"]}'
                        for p in PANELISTLER if p["ad"] in adaylar)
    kullanici = (
        f"Bir açık oturumun yönetmenisin. Tartışma:\n{_dokum(gecmis)}\n\n"
        f"Adaylar:\n{kisiler}\n\n"
        f"{son_konusan} az önce konuştu. Ona en ilginç karşılığı (tercihen itirazı) kim verir? "
        'JSON ver: {"siradaki": "AD"}'
    )
    try:
        ad = json.loads(_sor("Kısa ve kararlı ol.", kullanici, json_mu=True)).get("siradaki", "").upper()
    except Exception:
        ad = ""
    return ad if ad in adaylar else adaylar[0]


def ajan(ad):
    return next(a for a in ayarlar.AJANLAR if a["ad"] == ad)


def uret(onceki=None, kisa=False, ek_talimat=""):
    global ONCEKI_OZET, TUTUMLAR, EK_TALIMAT
    EK_TALIMAT = ek_talimat
    TUTUMLAR = tutumlari_belirle()
    print("Tutumlar:\n" + "\n".join(f"  {k}: {v}" for k, v in TUTUMLAR.items()), flush=True)
    if onceki:
        ONCEKI_OZET = ozetle(onceki)
        print(f"Önceki bölümün özeti:\n{ONCEKI_OZET}\n", flush=True)
    gecmis = []

    def ekle(ad, metin):
        gecmis.append({"konusmaci": ad, "metin": metin})
        print(f"\n{ad}: {metin}", flush=True)

    sorulmayanlar = list(ADLAR)

    if onceki:
        acilis_devam(gecmis, ekle)
    elif kisa:
        acilis_kisa(gecmis, ekle)
    else:
        acilis(gecmis, ekle)
    metin, siradaki = moderator_konussun(
        gecmis,
        "Tanıtımlar bitti. Tartışmayı başlat: ilk soruyu bir paneliste yönelt."
        + (" Soru, önceki bölümde hiç konuşulmamış yeni bir boyutu açsın." if onceki else ""),
        sorulmayanlar,
    )
    ekle(MODERATOR["ad"], metin)

    for tur in range(ayarlar.TUR_SAYISI):
        if siradaki in sorulmayanlar:
            sorulmayanlar.remove(siradaki)

        ekle(siradaki, panelist_konussun(ajan(siradaki), gecmis, "Moderatörün sorusuna cevap ver ve net bir tez ortaya koy."))

        karsi = yanit_verecek_sec(gecmis, siradaki)
        ekle(karsi, panelist_konussun(ajan(karsi), gecmis, f"{siradaki} adlı konuşmacının söylediklerine doğrudan karşılık ver."))

        if tur % 2 == 0:
            ekle(siradaki, panelist_konussun(ajan(siradaki), gecmis, f"{karsi} adlı konuşmacıya kısa ve keskin bir cevap ver (1-2 cümle)."))

        if tur < ayarlar.TUR_SAYISI - 1:
            adaylar = sorulmayanlar or ADLAR
            metin, siradaki = moderator_konussun(
                gecmis,
                "Tartışmayı bir cümleyle bağla, gerekirse bir çelişkiyi vurgula, sonra konunun yeni bir boyutuna "
                "geçip bir paneliste yeni bir soru sor.",
                adaylar,
            )
            ekle(MODERATOR["ad"], metin)

    metin, _ = moderator_konussun(
        gecmis,
        "Kapanışa geç: süremizin dolduğunu söyle ve her panelistten tek cümlelik son sözlerini iste. "
        f"Önce {ADLAR[0]} ile başla.",
        [ADLAR[0]],
    )
    ekle(MODERATOR["ad"], metin)
    for p in PANELISTLER:
        ekle(p["ad"], panelist_konussun(p, gecmis, "Tek cümlelik, akılda kalıcı son sözünü söyle."))

    ekle(MODERATOR["ad"], moderator_kapanis(gecmis))

    sonuc = {"konu": ayarlar.KONU, "tutumlar": TUTUMLAR, "konusmalar": gecmis}
    if EK_TALIMAT:
        sonuc["ek_talimat"] = EK_TALIMAT
    if onceki:
        sonuc["onceki_ozet"] = ONCEKI_OZET
    return sonuc
