"""Yapay zekâ ajanları açık oturum videosu üretir.

Kullanım:
    python uret.py                      # ayarlar.py'deki konu ile
    python uret.py --konu "Sosyal medya yasaklanmalı mı?"
    python uret.py --yeni-senaryo       # mevcut senaryoyu silip baştan yazdırır

Adımlar önbelleklidir: bir adım yarıda kalırsa tekrar çalıştırınca kaldığı yerden devam eder.
"""

import argparse
import json
import re
import shutil
import unicodedata
from pathlib import Path

import ayarlar


def kisa_ad(metin):
    metin = unicodedata.normalize("NFKD", metin.replace("ı", "i")).encode("ascii", "ignore").decode()
    return re.sub(r"[^a-z0-9]+", "-", metin.lower()).strip("-")[:50]


def main():
    p = argparse.ArgumentParser()
    p.add_argument("--konu", default=ayarlar.KONU)
    p.add_argument("--tur", type=int, default=ayarlar.TUR_SAYISI)
    p.add_argument("--yeni-senaryo", action="store_true")
    a = p.parse_args()
    ayarlar.KONU, ayarlar.TUR_SAYISI = a.konu, a.tur

    import medya
    import senaryo
    import video

    kok = Path(__file__).parent / "cikti" / kisa_ad(a.konu)
    kok.mkdir(parents=True, exist_ok=True)
    senaryo_dosyasi = kok / "senaryo.json"

    if a.yeni_senaryo and kok.exists():
        for alt in ("sesler", "kareler", "bolumler"):
            shutil.rmtree(kok / alt, ignore_errors=True)
        senaryo_dosyasi.unlink(missing_ok=True)

    print("1/4 Ajanlar tartışıyor...")
    if senaryo_dosyasi.exists():
        sen = json.loads(senaryo_dosyasi.read_text())
        print("  (kayıtlı senaryo kullanılıyor)")
    else:
        sen = senaryo.uret()
        senaryo_dosyasi.write_text(json.dumps(sen, ensure_ascii=False, indent=2))

    print("2/4 Seslendiriliyor...")
    medya.seslendir(sen["konusmalar"], kok / "sesler")

    print("3/4 Avatarlar hazırlanıyor...")
    avatarlar = medya.avatarlar(Path(__file__).parent / "cikti" / "avatarlar")

    print("4/4 Video kurgulanıyor...")
    cikti = kok / "acik-oturum.mp4"
    video.olustur(sen, avatarlar, kok, cikti)
    toplam = medya.sure(cikti)
    print(f"\nHazır: {cikti}  ({int(toplam // 60)} dk {int(toplam % 60)} sn)")


if __name__ == "__main__":
    main()
