"""2. adım: Seslendirme (TTS)."""

import subprocess
from pathlib import Path

from openai import OpenAI

import ayarlar


def sure(dosya):
    cikti = subprocess.run(
        ["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", str(dosya)],
        capture_output=True, text=True, check=True,
    ).stdout
    return float(cikti.strip())


def seslendir(konusmalar, klasor: Path):
    """Her konuşma satırını konuşmacının sesiyle WAV dosyasına çevirir."""
    klasor.mkdir(parents=True, exist_ok=True)
    istemci = OpenAI()
    ajanlar = {a["ad"]: a for a in ayarlar.AJANLAR}
    for i, satir in enumerate(konusmalar):
        dosya = klasor / f"{i:03d}.wav"
        if not dosya.exists():
            ajan = ajanlar[satir["konusmaci"]]
            print(f"  ses {i + 1}/{len(konusmalar)} ({ajan['ad']})", flush=True)
            ham = klasor / f"{i:03d}_ham.wav"
            for deneme in range(3):  # model nadiren boş ses döndürebiliyor
                ek = {}
                if ayarlar.SES_MODELI.startswith("gpt-"):  # tts-1 ses tarzı talimatı almaz
                    ek["instructions"] = ajan["ses_tarzi"] + " Tempolu konuş, gereksiz duraklama yapma."
                with istemci.audio.speech.with_streaming_response.create(
                    model=ayarlar.SES_MODELI,
                    voice=ajan["ses"],
                    input=satir["metin"],
                    response_format="wav",
                    **ek,
                ) as cevap:
                    cevap.stream_to_file(ham)
                if sure(ham) > 0.4 * len(satir["metin"].split()) / 3:
                    break
                print(f"    ses çok kısa geldi, yeniden deneniyor ({deneme + 1})", flush=True)
            else:
                raise RuntimeError(f"{i}. konuşma seslendirilemedi")
            subprocess.run(["ffmpeg", "-y", "-v", "error", "-i", str(ham), "-af", f"atempo={ayarlar.SES_HIZI}",
                            str(dosya)], check=True)
            ham.unlink()
        satir["ses"] = str(dosya)
        satir["sure"] = sure(dosya)
