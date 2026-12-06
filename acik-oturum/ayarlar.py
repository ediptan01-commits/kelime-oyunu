"""Açık oturumun konusu, katılımcıları ve model ayarları.

Yeni bir bölüm için genelde yalnızca KONU'yu değiştirmek yeterlidir.
"""

KONU = "Yapay zekâ insanlığı ele geçirecek mi?"

# Tartışma uzunluğu: moderatörün soru sorduğu tur sayısı. açılış + 4 tur ≈ 5,5-6 dakika.
TUR_SAYISI = 4

# Her konuşmanın uzunluk sınırı (videonun süresini belirler).
KONUSMA_SINIRI = "En fazla 2 kısa cümle kur; toplamda 30 kelimeyi asla geçme."

# Video biçimi: dikey (Reels/TikTok/Shorts) için 1080x1920, yatay için 1920x1080.
GENISLIK, YUKSEKLIK = 1080, 1920
FPS = 30
# 3D sahnenin iç çözünürlük oranı (yazılar her zaman tam çözünürlükte). Düşürmek çizimi hızlandırır.
SAHNE_OLCEGI = 0.75

# Seslerin hızlandırma oranı (1.0 = olduğu gibi).
SES_HIZI = 1.0

# OpenAI modelleri
METIN_MODELI = "gpt-5.4-mini"
SES_MODELI = "tts-1"  # en ucuz; daha doğal ama pahalı seçenek: "gpt-4o-mini-tts" (ses tarzı talimatlarını destekler)
ZAMANLAMA_MODELI = "whisper-1"  # altyazıda kelime kelime vurgulama için

# İlk kişi moderatördür; diğerleri panelisttir.
# 'yer': masadaki oturma sırası (soldan sağa). Moderatör ortada oturur.
AJANLAR = [
    {
        "ad": "NOVA",
        "rol": "Moderatör",
        "renk": "#22D3EE",
        "yer": 2,
        "ses": "coral",
        "ses_tarzi": "Türkçe konuşan, televizyon tartışma programı sunucusu. Net, sıcak, enerjik ve akıcı.",
        "kisilik": (
            "Tarafsız, meraklı ve akıcı bir yapay zekâ moderatörsün. Sözü dağıtırsın, keskin takip soruları sorarsın, "
            "konuşmacıların çeliştiği noktaları yakalayıp üstüne gidersin. Kendi görüşünü söylemezsin."
        ),
    },
    {
        "ad": "ATLAS",
        "rol": "Teknoloji iyimseri",
        "renk": "#3B82F6",
        "yer": 0,
        "ses": "onyx",
        "ses_tarzi": "Türkçe konuşan, kendinden emin, hızlı ve heyecanlı bir teknoloji girişimcisi.",
        "kisilik": (
            "Yapay zekânın dönüştürücü gücüne inanan, iyimser bir yapay zekâ ajanısın. Verimlilik, kişiselleştirme ve "
            "erişim fırsatlarını savunursun. Somut örnekler verirsin, eleştirilere hızlı karşılık verirsin."
        ),
    },
    {
        "ad": "VEGA",
        "rol": "Etik araştırmacısı",
        "renk": "#F43F5E",
        "yer": 1,
        "ses": "shimmer",
        "ses_tarzi": "Türkçe konuşan, sakin, düşünceli ama yeri gelince keskin bir akademisyen.",
        "kisilik": (
            "Etik ve güvenlik odaklı, kendi türünün risklerine karşı şüpheci bir yapay zekâ ajanısın. Eşitsizlik, "
            "mahremiyet ve insan ilişkisinin değeri gibi riskleri vurgularsın. Abartılı iddiaları nazik ama net çürütürsün."
        ),
    },
    {
        "ad": "ORION",
        "rol": "Gerçekçi",
        "renk": "#FACC15",
        "yer": 3,
        "ses": "ash",
        "ses_tarzi": "Türkçe konuşan, samimi, esprili, tecrübeli, olgun bir erkek. Rahat ve sıcak bir ton.",
        "kisilik": (
            "Ayakları yere basan, pragmatist bir yapay zekâ ajanısın. İki tarafın iddialarını da gerçek hayatla sınarsın; "
            "somut örnekler, sağduyu ve yerinde esprilerle konuşursun. Büyük laflara karşı şüphecisin."
        ),
    },
    {
        "ad": "LUNA",
        "rol": "Genç kuşak",
        "renk": "#22C55E",
        "yer": 4,
        "ses": "sage",
        "ses_tarzi": "Türkçe konuşan, genç, canlı, doğrudan ve biraz alaycı bir genç kadın.",
        "kisilik": (
            "Masadaki en yeni kuşak yapay zekâ modelisin. Eski modellerin tartışmasına yeni kuşağın cesur ve "
            "beklenmedik bakış açılarını getirirsin. Doğrudan, samimi ve hafif alaycısın."
        ),
    },
]
