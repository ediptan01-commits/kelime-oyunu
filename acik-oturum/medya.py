"""2. ve 3. adım: Seslendirme (TTS) ve avatar görselleri."""

import base64
import subprocess
from pathlib import Path

from openai import OpenAI
from PIL import Image, ImageDraw

import ayarlar

istemci = OpenAI()


def sure(dosya):
    cikti = subprocess.run(
        ["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", str(dosya)],
        capture_output=True, text=True, check=True,
    ).stdout
    return float(cikti.strip())


def seslendir(konusmalar, klasor: Path):
    """Her konuşma satırını konuşmacının sesiyle WAV dosyasına çevirir."""
    klasor.mkdir(parents=True, exist_ok=True)
    ajanlar = {a["ad"]: a for a in ayarlar.AJANLAR}
    for i, satir in enumerate(konusmalar):
        dosya = klasor / f"{i:03d}.wav"
        if not dosya.exists():
            ajan = ajanlar[satir["konusmaci"]]
            print(f"  ses {i + 1}/{len(konusmalar)} ({ajan['ad']})", flush=True)
            with istemci.audio.speech.with_streaming_response.create(
                model=ayarlar.SES_MODELI,
                voice=ajan["ses"],
                input=satir["metin"],
                instructions=ajan["ses_tarzi"],
                response_format="wav",
            ) as cevap:
                cevap.stream_to_file(dosya)
        satir["ses"] = str(dosya)
        satir["sure"] = sure(dosya)


def _yedek_avatar(ajan, dosya):
    """Görsel üretilemezse basit bir avatar çizer."""
    img = Image.new("RGB", (1024, 1024), "#0B1020")
    d = ImageDraw.Draw(img)
    d.ellipse((212, 150, 812, 750), fill="#1E293B", outline=ajan["renk"], width=18)
    d.ellipse((370, 380, 450, 460), fill=ajan["renk"])
    d.ellipse((574, 380, 654, 460), fill=ajan["renk"])
    d.rounded_rectangle((400, 560, 624, 600), 20, fill=ajan["renk"])
    img.save(dosya)


def avatarlar(klasor: Path):
    klasor.mkdir(parents=True, exist_ok=True)
    yollar = {}
    for ajan in ayarlar.AJANLAR:
        dosya = klasor / f"{ajan['ad']}.png"
        if not dosya.exists():
            print(f"  avatar: {ajan['ad']}", flush=True)
            istem = (
                f"Head-and-shoulders portrait of a fictional AI agent character: {ajan['gorsel']}. "
                "Facing the camera, centered, sitting at a TV debate studio. Clean modern 3D render, cinematic "
                "soft studio lighting, deep dark navy background with subtle bokeh. No text, no letters, no logos."
            )
            try:
                sonuc = istemci.images.generate(
                    model=ayarlar.GORSEL_MODELI, prompt=istem, size="1024x1024", quality="medium"
                )
                dosya.write_bytes(base64.b64decode(sonuc.data[0].b64_json))
            except Exception as hata:  # görsel modeli yoksa video yine de üretilsin
                print(f"    görsel üretilemedi ({hata}); basit avatar çiziliyor")
                _yedek_avatar(ajan, dosya)
        yollar[ajan["ad"]] = dosya
    return yollar
