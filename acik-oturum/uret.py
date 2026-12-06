"""Yapay zekâ ajanları açık oturum videosu üretir.

Kullanım:
    python uret.py                      # ayarlar.py'deki konu ile
    python uret.py --konu "Sosyal medya yasaklanmalı mı?"
    python uret.py --yeni-senaryo       # mevcut senaryoyu silip baştan yazdırır
    python uret.py --yatay              # 1920x1080 yatay video (varsayılan dikey 1080x1920)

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
    p.add_argument("--yatay", action="store_true")
    a = p.parse_args()
    ayarlar.KONU, ayarlar.TUR_SAYISI = a.konu, a.tur
    if a.yatay:
        ayarlar.GENISLIK, ayarlar.YUKSEKLIK = 1920, 1080

    import medya
    import senaryo
    import video

    kok = Path(__file__).parent / "cikti" / kisa_ad(a.konu)
    kok.mkdir(parents=True, exist_ok=True)
    senaryo_dosyasi = kok / "senaryo.json"

    if a.yeni_senaryo:
        shutil.rmtree(kok / "sesler", ignore_errors=True)
        senaryo_dosyasi.unlink(missing_ok=True)

    print("1/3 Ajanlar tartışıyor...")
    if senaryo_dosyasi.exists():
        sen = json.loads(senaryo_dosyasi.read_text())
        print("  (kayıtlı senaryo kullanılıyor)")
    else:
        sen = senaryo.uret()
        senaryo_dosyasi.write_text(json.dumps(sen, ensure_ascii=False, indent=2))

    print("2/3 Seslendiriliyor...")
    medya.seslendir(sen["konusmalar"], kok / "sesler")

    print("3/3 3D sahne kaydediliyor...")
    cikti = kok / f"acik-oturum-{'yatay' if a.yatay else 'dikey'}.mp4"
    video.olustur(sen, kok, cikti)
    toplam = medya.sure(cikti)
    print(f"\nHazır: {cikti}  ({int(toplam // 60)} dk {int(toplam % 60)} sn)")


if __name__ == "__main__":
    main()
