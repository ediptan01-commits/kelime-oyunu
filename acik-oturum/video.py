"""3. ve 4. adım: Zaman çizelgesini çıkarır, 3D masa sahnesini kaydeder ve sesle birleştirir."""

import difflib
import json
import os
import re
import subprocess
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import numpy as np
from openai import OpenAI

import ayarlar

SAHNE = Path(__file__).parent / "sahne"
GIRIS = 1.3  # ilk konuşmadan önce kamera açılışı (sn)
DURAKLAMA = 0.35  # konuşmalar arası sessizlik (sn)
CIKIS = 3.2  # kapanış yazısı ve kararma (sn)
PARCA_SINIRI = 44  # bir altyazı karesindeki en fazla harf


def _ffmpeg(*arg):
    subprocess.run(["ffmpeg", "-y", "-hide_banner", "-loglevel", "error", *arg], check=True)


def _sade(kelime):
    return re.sub(r"[^\wçğıöşüâîû]", "", kelime.replace("I", "ı").replace("İ", "i").lower())


# --- kelime zamanlamaları ---------------------------------------------------
def kelime_zamanlari(satir, onbellek: Path):
    """Whisper ile kelime zamanlarını bulur ve senaryodaki kelimelere eşler."""
    if onbellek.exists():
        return json.loads(onbellek.read_text())
    with open(satir["ses"], "rb") as f:
        sonuc = OpenAI().audio.transcriptions.create(
            model=ayarlar.ZAMANLAMA_MODELI, file=f, language="tr",
            response_format="verbose_json", timestamp_granularities=["word"],
        )
    duyulan = [(w.word, w.start, w.end) for w in (sonuc.words or [])]
    bizim = satir["metin"].split()
    zaman = [None] * len(bizim)
    a, b = [_sade(w) for w in bizim], [_sade(w[0]) for w in duyulan]
    for islem, i1, i2, j1, j2 in difflib.SequenceMatcher(None, a, b, autojunk=False).get_opcodes():
        if islem == "equal":
            for k in range(i2 - i1):
                zaman[i1 + k] = duyulan[j1 + k][1]
        elif islem == "replace" and j2 > j1:
            bas, son = duyulan[j1][1], duyulan[j2 - 1][2]
            for k in range(i2 - i1):
                zaman[i1 + k] = bas + (son - bas) * k / (i2 - i1)
    # eşleşmeyenleri komşulardan doğrusal doldur
    bilinen = [(-1, 0.0)] + [(i, t) for i, t in enumerate(zaman) if t is not None] + [(len(bizim), satir["sure"])]
    for (i0, t0), (i1, t1) in zip(bilinen, bilinen[1:]):
        for i in range(i0 + 1, i1):
            zaman[i] = t0 + (t1 - t0) * (i - i0) / (i1 - i0)
    for i in range(1, len(zaman)):  # zaman geriye gitmesin
        zaman[i] = max(zaman[i], zaman[i - 1])
    sonuc = [{"w": w, "bas": round(t, 3)} for w, t in zip(bizim, zaman)]
    onbellek.write_text(json.dumps(sonuc, ensure_ascii=False))
    return sonuc


def _altyazi_parcalari(kelimeler):
    """Kelimeleri ekrana sığacak altyazı gruplarına böler; cümle sonlarında keser."""
    parcalar, simdiki = [], []
    for k in kelimeler:
        uzunluk = sum(len(x["w"]) + 1 for x in simdiki) + len(k["w"])
        if simdiki and uzunluk > PARCA_SINIRI:
            parcalar.append(simdiki)
            simdiki = []
        simdiki.append(k)
        if re.search(r"[.!?…]$", k["w"]) and sum(len(x["w"]) + 1 for x in simdiki) > 18:
            parcalar.append(simdiki)
            simdiki = []
    if simdiki:
        parcalar.append(simdiki)
    return parcalar


# --- ses -----------------------------------------------------------------------
def ses_kanali(konusmalar, sure, cikti: Path):
    """Tüm konuşmaları zaman çizelgesindeki yerlerine koyarak tek ses dosyası yapar."""
    girdiler, filtre = [], []
    for i, s in enumerate(konusmalar):
        girdiler += ["-i", s["ses"]]
        ms = int(s["bas"] * 1000)
        filtre.append(f"[{i}:a]aformat=sample_rates=48000:channel_layouts=stereo,adelay={ms}|{ms}[a{i}]")
    karisim = "".join(f"[a{i}]" for i in range(len(konusmalar)))
    filtre.append(f"{karisim}amix=inputs={len(konusmalar)}:normalize=0:dropout_transition=0,"
                  f"apad=whole_dur={sure:.3f}[ses]")
    _ffmpeg(*girdiler, "-filter_complex", ";".join(filtre), "-map", "[ses]", "-t", f"{sure:.3f}",
            "-c:a", "pcm_s16le", str(cikti))


def genlik_zarfi(ses: Path, fps):
    """Her video karesi için 0-1 arası ses şiddeti (figürlerin konuşurken nabız atması için)."""
    ham = subprocess.run(["ffmpeg", "-v", "error", "-i", str(ses), "-ac", "1", "-ar", "16000", "-f", "s16le", "-"],
                         capture_output=True, check=True).stdout
    x = np.frombuffer(ham, dtype=np.int16).astype(np.float32) / 32768
    adim = 16000 // fps
    kare = len(x) // adim
    rms = np.sqrt(np.mean(x[: kare * adim].reshape(kare, adim) ** 2, axis=1))
    sesli = rms[rms > 0.005]
    tepe = np.percentile(sesli, 95) if len(sesli) else 1.0
    g = np.convolve(np.clip(rms / tepe, 0, 1), np.ones(3) / 3, mode="same")
    return [round(float(v), 3) for v in g]


# --- ana adım ------------------------------------------------------------------
def zaman_cizelgesi(senaryo, klasor: Path):
    t = GIRIS
    bolumler, parcalar = [], []
    for i, s in enumerate(senaryo["konusmalar"]):
        s["bas"], s["son"] = round(t, 3), round(t + s["sure"], 3)
        kelimeler = kelime_zamanlari(s, klasor / "sesler" / f"{i:03d}.json")
        bolumler.append({"ajan": s["konusmaci"], "bas": s["bas"], "son": s["son"]})
        gruplar = _altyazi_parcalari(kelimeler)
        for j, grup in enumerate(gruplar):
            bas = s["bas"] + (0 if j == 0 else grup[0]["bas"])
            son = s["bas"] + gruplar[j + 1][0]["bas"] if j + 1 < len(gruplar) else s["son"] + DURAKLAMA * 0.8
            parcalar.append({"ajan": s["konusmaci"], "bas": round(bas, 3), "son": round(son, 3),
                             "kelimeler": [{"w": k["w"], "bas": round(s["bas"] + k["bas"], 3)} for k in grup]})
        t = s["son"] + DURAKLAMA
    sure = round(t - DURAKLAMA + CIKIS, 3)

    ses = klasor / "ses.wav"
    ses_kanali(senaryo["konusmalar"], sure, ses)
    ajanlar = sorted(({k: a[k] for k in ("ad", "rol", "renk", "yer")} for a in ayarlar.AJANLAR),
                     key=lambda a: a["yer"])
    zaman = {
        "konu": senaryo["konu"], "kanal": getattr(ayarlar, "KANAL_ADI", ""), "fps": ayarlar.FPS, "sure": sure,
        "genislik": ayarlar.GENISLIK, "yukseklik": ayarlar.YUKSEKLIK, "olcek": ayarlar.SAHNE_OLCEGI,
        "ajanlar": ajanlar, "moderator": ayarlar.AJANLAR[0]["ad"], "bolumler": bolumler, "parcalar": parcalar,
        "genlik": genlik_zarfi(ses, ayarlar.FPS),
    }
    (klasor / "zaman.json").write_text(json.dumps(zaman, ensure_ascii=False))
    return zaman


def olustur(senaryo, klasor: Path, cikti: Path, paralel=None):
    if not (SAHNE / "node_modules" / "three").exists():
        subprocess.run(["npm", "install", "--silent"], cwd=SAHNE, check=True)
    zaman = zaman_cizelgesi(senaryo, klasor)
    print(f"  süre: {int(zaman['sure'] // 60)} dk {int(zaman['sure'] % 60)} sn", flush=True)
    n = paralel or max(1, min(2, (os.cpu_count() or 2) // 2))  # yazılım WebGL'de 2 işlem en verimlisi
    goruntuler = [klasor / f"goruntu_{i}.mp4" for i in range(n)]

    def kaydet(i):
        subprocess.run(["node", "kaydet.mjs", str((klasor / "zaman.json").resolve()), str(goruntuler[i].resolve()),
                        "--parca", f"{i}/{n}"], cwd=SAHNE, check=True)

    with ThreadPoolExecutor(n) as havuz:
        list(havuz.map(kaydet, range(n)))

    liste = klasor / "goruntu_listesi.txt"
    liste.write_text("".join(f"file '{p.resolve()}'\n" for p in goruntuler))
    _ffmpeg("-f", "concat", "-safe", "0", "-i", str(liste), "-i", str(klasor / "ses.wav"),
            "-map", "0:v", "-map", "1:a", "-c:v", "copy", "-c:a", "aac", "-b:a", "192k",
            "-shortest", "-movflags", "+faststart", str(cikti))
    for p in goruntuler:
        p.unlink()
