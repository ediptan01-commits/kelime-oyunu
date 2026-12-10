"""Yapay zekâ ajanları açık oturum videosu üretir.

Kullanım:
    python uret.py                      # ayarlar.py'deki konu ile
    python uret.py --konu "Sosyal medya yasaklanmalı mı?"
    python uret.py --yeni-senaryo       # mevcut senaryoyu silip baştan yazdırır
    python uret.py --yatay              # 1920x1080 yatay video (varsayılan dikey 1080x1920)
    python uret.py --bolum 2 --onceki senaryolar/x.json   # önceki bölümün devamı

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
    p.add_argument("--bolum", type=int, default=1, help="bölüm numarası (2 ve sonrası devam bölümüdür)")
    p.add_argument("--onceki", help="önceki bölümün senaryo.json dosyası")
    p.add_argument("--kisa", action="store_true", help="3 dakikanın altında kısa video (Shorts/Reels)")
    p.add_argument("--ek-talimat", default="", help="bu bölüme özel ek yönlendirme")
    p.add_argument("--sadece-senaryo", action="store_true", help="yalnızca metni yazdırıp dur")
    a = p.parse_args()
    ayarlar.KONU, ayarlar.TUR_SAYISI = a.konu, (2 if a.kisa and a.tur == ayarlar.TUR_SAYISI else a.tur)
    if a.kisa:
        ayarlar.SES_HIZI = ayarlar.KISA_SES_HIZI
    if a.yatay:
        ayarlar.GENISLIK, ayarlar.YUKSEKLIK = 1920, 1080

    import medya
    import senaryo
    import video

    kok = Path(__file__).parent / "cikti" / (kisa_ad(a.konu) + (f"-bolum-{a.bolum}" if a.bolum > 1 else "") + ("-kisa" if a.kisa else ""))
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
        onceki = json.loads(Path(a.onceki).read_text())["konusmalar"] if a.onceki else None
        sen = senaryo.uret(onceki, kisa=a.kisa, ek_talimat=a.ek_talimat)
        if a.bolum > 1:
            sen["konu"] = f"{a.konu} · {a.bolum}. Bölüm"
        senaryo_dosyasi.write_text(json.dumps(sen, ensure_ascii=False, indent=2))
    if a.sadece_senaryo:
        return

    if a.kisa:
        video.GIRIS, video.DURAKLAMA, video.CIKIS = ayarlar.KISA_BOSLUKLAR

    print("2/3 Seslendiriliyor...")
    medya.seslendir(sen["konusmalar"], kok / "sesler")

    tahmini = video.GIRIS + video.CIKIS + sum(s["sure"] for s in sen["konusmalar"]) \
        + video.DURAKLAMA * (len(sen["konusmalar"]) - 1)
    print(f"  tahmini süre: {int(tahmini // 60)} dk {int(tahmini % 60)} sn")
    if a.kisa and tahmini > ayarlar.KISA_SURE_SINIRI:
        raise SystemExit(f"Kısa video sınırı aşılıyor ({tahmini:.0f} sn > {ayarlar.KISA_SURE_SINIRI} sn); çizim yapılmadı.")

    print("3/3 3D sahne kaydediliyor...")
    cikti = kok / f"acik-oturum-{'yatay' if a.yatay else 'dikey'}.mp4"
    video.olustur(sen, kok, cikti)
    toplam = medya.sure(cikti)
    print(f"\nHazır: {cikti}  ({int(toplam // 60)} dk {int(toplam % 60)} sn)")


if __name__ == "__main__":
    main()
