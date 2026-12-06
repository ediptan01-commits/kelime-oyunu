"""4. adım: Stüdyo görüntüsünü çizer, sesleri ve dalga formlarını ekleyip MP4'e dönüştürür."""

import re
import subprocess
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

import ayarlar

G, Y = 1920, 1080
FPS = 30
DURAKLAMA = 0.45  # konuşmalar arası sessizlik (sn)

KART_G, KART_Y, KART_UST = 380, 440, 175
KART_ARALIK = 40
KART_SOL = (G - (4 * KART_G + 3 * KART_ARALIK)) // 2
AVATAR = 300
DALGA_Y = KART_UST + KART_Y + 18
ALT_UST = 720


def _font(adlar, boyut):
    klasorler = ["/usr/share/fonts/opentype/inter", "/usr/share/fonts/truetype/dejavu",
                 "/Library/Fonts", "C:/Windows/Fonts", "."]
    for ad in adlar:
        for k in klasorler:
            yol = Path(k) / ad
            if yol.exists():
                return ImageFont.truetype(str(yol), boyut)
    return ImageFont.truetype("DejaVuSans.ttf", boyut) if Path("DejaVuSans.ttf").exists() else ImageFont.load_default(boyut)


KALIN = ["InterDisplay-Bold.otf", "Inter-Bold.otf", "DejaVuSans-Bold.ttf", "arialbd.ttf"]
YARI = ["Inter-SemiBold.otf", "DejaVuSans-Bold.ttf", "arialbd.ttf"]
NORMAL = ["Inter-Regular.otf", "DejaVuSans.ttf", "arial.ttf"]


def _renk(hex_, alfa=255):
    hex_ = hex_.lstrip("#")
    return tuple(int(hex_[i:i + 2], 16) for i in (0, 2, 4)) + (alfa,)


def _buyuk(metin):
    return metin.replace("i", "İ").replace("ı", "I").upper()


def _sar(metin, font, genislik):
    satirlar, satir = [], ""
    for kelime in metin.split():
        aday = f"{satir} {kelime}".strip()
        if font.getlength(aday) <= genislik:
            satir = aday
        else:
            satirlar.append(satir)
            satir = kelime
    if satir:
        satirlar.append(satir)
    return satirlar


def _parcala(metin, sinir=150):
    """Altyazıyı ekrana sığacak parçalara böler."""
    cumleler = re.split(r"(?<=[.!?…])\s+", metin.strip())
    parcalar, parca = [], ""
    for c in cumleler:
        while len(c) > sinir:  # çok uzun cümleyi kelimelerden böl
            kes = c.rfind(" ", 0, sinir)
            kes = kes if kes > 0 else sinir
            if parca:
                parcalar.append(parca)
                parca = ""
            parcalar.append(c[:kes])
            c = c[kes:].strip()
        if parca and len(parca) + 1 + len(c) > sinir:
            parcalar.append(parca)
            parca = c
        else:
            parca = f"{parca} {c}".strip()
    if parca:
        parcalar.append(parca)
    return parcalar


class Stuyo:
    def __init__(self, avatar_yollari):
        self.f_baslik = _font(KALIN, 40)
        self.f_kucuk = _font(YARI, 22)
        self.f_ad = _font(KALIN, 40)
        self.f_rol = _font(NORMAL, 24)
        self.f_altyazi = _font(YARI, 46)
        self.f_konusan = _font(KALIN, 30)
        self.arka = self._arka_plan()
        self.avatarlar = {}
        for ad, yol in avatar_yollari.items():
            img = Image.open(yol).convert("RGBA").resize((AVATAR, AVATAR), Image.LANCZOS)
            maske = Image.new("L", (AVATAR, AVATAR), 0)
            ImageDraw.Draw(maske).rounded_rectangle((0, 0, AVATAR, AVATAR), 28, fill=255)
            img.putalpha(maske)
            self.avatarlar[ad] = img

    # --- arka plan ---------------------------------------------------------
    def _arka_plan(self):
        img = Image.new("RGBA", (G, Y), (7, 10, 24, 255))
        isik = Image.new("RGBA", (G, Y), (0, 0, 0, 0))
        d = ImageDraw.Draw(isik)
        d.ellipse((G * 0.15, -400, G * 0.85, 700), fill=(60, 50, 140, 110))
        d.ellipse((-300, 600, 700, 1400), fill=(20, 90, 140, 70))
        d.ellipse((1300, 500, 2300, 1400), fill=(140, 40, 110, 60))
        img.alpha_composite(isik.filter(ImageFilter.GaussianBlur(160)))
        izgara = Image.new("RGBA", (G, Y), (0, 0, 0, 0))
        d = ImageDraw.Draw(izgara)
        for x in range(0, G, 60):
            d.line((x, 0, x, Y), fill=(255, 255, 255, 10))
        for y in range(0, Y, 60):
            d.line((0, y, G, y), fill=(255, 255, 255, 10))
        img.alpha_composite(izgara)
        return img

    def _ust_bant(self, d, konu):
        d.rounded_rectangle((70, 48, 210, 92), 22, fill=(225, 29, 72, 255))
        d.ellipse((88, 63, 102, 77), fill="white")
        d.text((112, 70), "CANLI", font=self.f_kucuk, fill="white", anchor="lm")
        d.text((236, 70), "AÇIK OTURUM", font=self.f_kucuk, fill=(167, 139, 250, 255), anchor="lm")
        d.text((236, 108), konu, font=self.f_baslik, fill="white", anchor="lm")
        d.text((G - 70, 70), "YAPAY ZEKÂ AJANLARI", font=self.f_kucuk, fill=(148, 163, 184, 255), anchor="rm")

    def _kart(self, img, ajan, x, aktif):
        katman = Image.new("RGBA", (G, Y), (0, 0, 0, 0))
        d = ImageDraw.Draw(katman)
        kutu = (x, KART_UST, x + KART_G, KART_UST + KART_Y)
        if aktif:
            parilti = Image.new("RGBA", (G, Y), (0, 0, 0, 0))
            ImageDraw.Draw(parilti).rounded_rectangle(kutu, 30, fill=_renk(ajan["renk"], 120))
            img.alpha_composite(parilti.filter(ImageFilter.GaussianBlur(30)))
        d.rounded_rectangle(kutu, 30, fill=(15, 23, 42, 235),
                            outline=_renk(ajan["renk"]) if aktif else (51, 65, 85, 255), width=4 if aktif else 2)
        img.alpha_composite(katman)
        ax, ay = x + (KART_G - AVATAR) // 2, KART_UST + 28
        img.alpha_composite(self.avatarlar[ajan["ad"]], (ax, ay))
        d = ImageDraw.Draw(img)
        d.text((x + KART_G // 2, ay + AVATAR + 42), ajan["ad"], font=self.f_ad,
               fill=_renk(ajan["renk"]) if aktif else (226, 232, 240, 255), anchor="mm")
        d.text((x + KART_G // 2, ay + AVATAR + 84), ajan["rol"], font=self.f_rol,
               fill=(148, 163, 184, 255), anchor="mm")
        if not aktif:  # konuşmayanları karart
            karart = Image.new("RGBA", (G, Y), (0, 0, 0, 0))
            ImageDraw.Draw(karart).rounded_rectangle(kutu, 30, fill=(7, 10, 24, 120))
            img.alpha_composite(karart)

    def kare(self, konu, aktif_ad=None, altyazi=None):
        img = self.arka.copy()
        self._ust_bant(ImageDraw.Draw(img), konu)
        for i, ajan in enumerate(ayarlar.AJANLAR):
            self._kart(img, ajan, KART_SOL + i * (KART_G + KART_ARALIK), ajan["ad"] == aktif_ad)
        if aktif_ad and altyazi:
            ajan = next(a for a in ayarlar.AJANLAR if a["ad"] == aktif_ad)
            katman = Image.new("RGBA", (G, Y), (0, 0, 0, 0))
            d = ImageDraw.Draw(katman)
            d.rounded_rectangle((90, ALT_UST, G - 90, Y - 50), 26, fill=(2, 6, 23, 215), outline=(51, 65, 85, 255), width=2)
            d.rounded_rectangle((90, ALT_UST, 102, Y - 50), 6, fill=_renk(ajan["renk"]))
            img.alpha_composite(katman)
            d = ImageDraw.Draw(img)
            d.text((140, ALT_UST + 46), f'{ajan["ad"]}  ·  {_buyuk(ajan["rol"])}', font=self.f_konusan,
                   fill=_renk(ajan["renk"]), anchor="lm")
            for j, satir in enumerate(_sar(altyazi, self.f_altyazi, G - 280)[:3]):
                d.text((140, ALT_UST + 108 + j * 62), satir, font=self.f_altyazi, fill="white", anchor="lm")
        return img.convert("RGB")

    def kapak(self, konu, ust, alt):
        img = self.arka.copy()
        d = ImageDraw.Draw(img)
        d.text((G // 2, 190), ust, font=_font(YARI, 34), fill=(167, 139, 250, 255), anchor="mm")
        for j, satir in enumerate(_sar(konu, _font(KALIN, 76), 1600)):
            d.text((G // 2, 290 + j * 92), satir, font=_font(KALIN, 76), fill="white", anchor="mm")
        boyut = 200
        sol = (G - (4 * boyut + 3 * 70)) // 2
        for i, ajan in enumerate(ayarlar.AJANLAR):
            x = sol + i * (boyut + 70)
            img.alpha_composite(self.avatarlar[ajan["ad"]].resize((boyut, boyut), Image.LANCZOS), (x, 520))
            d.text((x + boyut // 2, 760), ajan["ad"], font=self.f_ad, fill=_renk(ajan["renk"]), anchor="mm")
            d.text((x + boyut // 2, 802), ajan["rol"], font=self.f_rol, fill=(148, 163, 184, 255), anchor="mm")
        d.text((G // 2, 950), alt, font=self.f_rol, fill=(148, 163, 184, 255), anchor="mm")
        return img.convert("RGB")


def _ffmpeg(arg):
    subprocess.run(["ffmpeg", "-y", "-hide_banner", "-loglevel", "error", *arg], check=True)


KODLAMA = ["-c:v", "libx264", "-preset", "medium", "-crf", "20", "-pix_fmt", "yuv420p", "-r", str(FPS),
           "-c:a", "aac", "-b:a", "192k", "-ar", "48000", "-ac", "2"]


def _sessiz_bolum(resim, sure_, cikti):
    _ffmpeg(["-loop", "1", "-framerate", str(FPS), "-t", f"{sure_}", "-i", str(resim),
             "-f", "lavfi", "-t", f"{sure_}", "-i", "anullsrc=r=48000:cl=stereo", *KODLAMA, "-shortest", str(cikti)])


def _konusma_bolumu(resimler, sureler, ses, renk, dalga_x, toplam, cikti):
    girdiler = []
    for r, s in zip(resimler, sureler):
        girdiler += ["-loop", "1", "-framerate", str(FPS), "-t", f"{s:.3f}", "-i", str(r)]
    girdiler += ["-i", str(ses)]
    n = len(resimler)
    zincir = "".join(f"[{i}:v]" for i in range(n)) + f"concat=n={n}:v=1:a=0,format=rgba[taban];"
    zincir += (f"[{n}:a]asplit[a1][a2];"
               f"[a1]aformat=sample_rates=48000:channel_layouts=stereo,apad=whole_dur={toplam:.3f}[ses];"
               f"[a2]aformat=channel_layouts=mono,showwaves=s={KART_G}x70:mode=cline:rate={FPS}:scale=sqrt:"
               f"draw=full:colors=0x{renk.lstrip('#')},format=rgba[dalga];"
               f"[taban][dalga]overlay={dalga_x}:{DALGA_Y}:eof_action=pass:format=rgb,format=yuv420p[v]")
    _ffmpeg([*girdiler, "-filter_complex", zincir, "-map", "[v]", "-map", "[ses]",
             "-t", f"{toplam:.3f}", *KODLAMA, str(cikti)])


def olustur(senaryo, avatar_yollari, klasor: Path, cikti: Path):
    kareler = klasor / "kareler"
    bolumler = klasor / "bolumler"
    kareler.mkdir(parents=True, exist_ok=True)
    bolumler.mkdir(parents=True, exist_ok=True)
    stuyo = Stuyo(avatar_yollari)
    konu = senaryo["konu"]
    liste = []

    giris = kareler / "giris.png"
    stuyo.kapak(konu, "AÇIK OTURUM", "Tüm konuşmacılar yapay zekâ ajanlarıdır").save(giris)
    _sessiz_bolum(giris, 4.0, bolumler / "000_giris.mp4")
    liste.append(bolumler / "000_giris.mp4")

    for i, satir in enumerate(senaryo["konusmalar"]):
        ad = satir["konusmaci"]
        ajan = next(a for a in ayarlar.AJANLAR if a["ad"] == ad)
        sira = [a["ad"] for a in ayarlar.AJANLAR].index(ad)
        parcalar = _parcala(satir["metin"])
        harf = sum(len(p) for p in parcalar)
        sureler = [satir["sure"] * len(p) / harf for p in parcalar]
        sureler[-1] += DURAKLAMA
        resimler = []
        for j, p in enumerate(parcalar):
            r = kareler / f"{i:03d}_{j}.png"
            stuyo.kare(konu, ad, p).save(r)
            resimler.append(r)
        cikti_bolum = bolumler / f"{i + 1:03d}.mp4"
        print(f"  bölüm {i + 1}/{len(senaryo['konusmalar'])} ({ad})", flush=True)
        _konusma_bolumu(resimler, sureler, satir["ses"], ajan["renk"],
                        KART_SOL + sira * (KART_G + KART_ARALIK), satir["sure"] + DURAKLAMA, cikti_bolum)
        liste.append(cikti_bolum)

    son = kareler / "son.png"
    stuyo.kapak(konu, "İZLEDİĞİNİZ İÇİN TEŞEKKÜRLER",
                "Bu tartışmanın metni, sesleri ve görselleri yapay zekâ ile üretilmiştir").save(son)
    _sessiz_bolum(son, 4.0, bolumler / "999_son.mp4")
    liste.append(bolumler / "999_son.mp4")

    dizin = klasor / "liste.txt"
    dizin.write_text("".join(f"file '{p.resolve()}'\n" for p in liste))
    _ffmpeg(["-f", "concat", "-safe", "0", "-i", str(dizin), "-c", "copy", "-movflags", "+faststart", str(cikti)])
