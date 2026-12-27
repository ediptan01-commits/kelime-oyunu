#!/usr/bin/env python3
"""Build the ~30 second promo video of Kelime Bul (1080x1920, 30 fps, H.264).

usage: make_video.py RAW_DIR OUT.mp4 FONT_DIR ICON.png SOUNDS_DIR

RAW_DIR holds the clips record.js writes, FONT_DIR Roboto-Black.ttf and
Roboto-Medium.ttf, ICON.png the launcher icon (scripts/create_launcher_icon.py)
and SOUNDS_DIR the game's sound effects (scripts/generate_sounds.py).
The music is synthesised here, so the video has no third-party audio.
"""
import json
import subprocess
import sys
import tempfile
import wave
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "store_screenshots"))
from compose import GOLD, H, W, background, phone  # noqa: E402

FPS = 30
FADE = 10  # frames of cross-fade between two scenes
RATE = 44100

# scene, clip start/end (seconds, relative to an event or the clip), speed,
# headline, subline. Events come from record.js: ("tap", 0) is the first tap.
SCENES = [
    ("home", (None, 0.3), (None, 2.7), 1.0, "Türkiye'yi\nkelimelerle gez", "50 durak · 800 bölüm"),
    ("game", ("success", -2.4), ("complete", 3.2), 1.35, "Harfleri birleştir,\nkelimeyi bul!",
     "Türkçe kelime bulmacası"),
    ("map", ("tap", 1.2), ("tap", 3.6), 1.0, "Rotanı haritada\ntakip et", "İstanbul'dan Kaçkarlar'a"),
    ("album", ("tap", 1.0), ("tap", 5.0), 1.2, "Her durakta\nkartpostal kazan", "Gerçek fotoğraflar, ilginç bilgiler"),
    ("spin", ("tap#2", -0.5), ("tap#2", 5.8), 1.15, "Şans çarkını\nçevir", "Her gün bedava altın ve ipucu"),
]
INTRO, OUTRO = 2.4, 3.4  # seconds of the title and the closing card


def event_time(events, ref):
    name, offset = ref
    if name is None:
        return offset
    kind, _, nth = name.partition("#")
    times = [t for k, t in events if k == kind]
    return times[int(nth or 1) - 1] + offset


class Clip:
    """Frames of one recorded scene, sampled at the video frame rate."""

    def __init__(self, folder, start, end, speed):
        data = json.loads((folder / "frames.json").read_text())
        self.folder = folder
        self.frames = data["frames"]
        self.events = data["events"]
        self.start = event_time(self.events, start)
        self.end = event_time(self.events, end)
        self.speed = speed
        self.count = round((self.end - self.start) / speed * FPS)
        self._cache = (None, None)

    def at(self, i):
        t = self.start + i / FPS * self.speed
        name = self.frames[0][0]
        for file, ft in self.frames:
            if ft > t:
                break
            name = file
        if self._cache[0] != name:
            self._cache = (name, Image.open(self.folder / name).convert("RGB"))
        return self._cache[1]

    def video_time(self, t):
        """Where moment t of the recording lands inside this scene."""
        return (t - self.start) / self.speed


def eased(x):
    x = min(max(x, 0.0), 1.0)
    return 1 - (1 - x) ** 3


class Painter:
    def __init__(self, font_dir, icon):
        self.black = lambda size: ImageFont.truetype(str(font_dir / "Roboto-Black.ttf"), size)
        self.medium = lambda size: ImageFont.truetype(str(font_dir / "Roboto-Medium.ttf"), size)
        self.bg = background().convert("RGBA")
        self.icon = Image.open(icon).convert("RGBA")
        frame = phone(Image.new("RGB", (780, 1688)), 680)
        self.body = frame  # dark body and gold rim; the screen is pasted on top
        self.bezel = 22
        self.screen_size = (680 - 2 * self.bezel, round((680 - 2 * self.bezel) * 1688 / 780))
        mask = Image.new("L", self.screen_size, 0)
        ImageDraw.Draw(mask).rounded_rectangle([0, 0, self.screen_size[0] - 1, self.screen_size[1] - 1], 70,
                                               fill=255)
        self.mask = mask
        self.x, self.y = (W - frame.width) // 2, 430
        shadow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        ImageDraw.Draw(shadow).rounded_rectangle(
            [self.x + 10, self.y + 30, self.x + frame.width + 10, self.y + frame.height + 30], 92,
            fill=(0, 0, 0, 150))
        self.stage = self.bg.copy()
        self.stage.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(30)))
        self.stage.alpha_composite(frame, (self.x, self.y))

    def caption(self, head, sub):
        layer = Image.new("RGBA", (W, 430), (0, 0, 0, 0))
        d = ImageDraw.Draw(layer)
        d.multiline_text((W / 2, 92), head, font=self.black(92), fill=(255, 255, 255), anchor="ma",
                         align="center", spacing=10)
        d.text((W / 2, 330), sub, font=self.medium(46), fill=GOLD, anchor="ma")
        return layer

    def scene_frame(self, screen, caption, age):
        out = self.stage.copy()
        shot = screen.resize(self.screen_size, Image.BILINEAR)
        out.paste(shot, (self.x + self.bezel, self.y + self.bezel), self.mask)
        k = eased(age / 0.45)
        if k < 1:
            faded = caption.copy()
            faded.putalpha(faded.getchannel("A").point(lambda a: round(a * k)))
            out.alpha_composite(faded, (0, round(40 * (1 - k))))
        else:
            out.alpha_composite(caption)
        return out.convert("RGB")

    def card(self, lines, age, icon_y=420):
        """Title or closing card: the icon pops in, then the lines rise."""
        out = self.bg.copy()
        k = eased(age / 0.5)
        size = max(1, round(420 * (0.6 + 0.4 * k)))
        icon = self.icon.resize((size, size), Image.LANCZOS)
        rounded = Image.new("L", icon.size, 0)
        ImageDraw.Draw(rounded).rounded_rectangle([0, 0, size - 1, size - 1], round(size * 0.17), fill=255)
        rounded = rounded.point(lambda a: round(a * k))
        out.paste(icon, ((W - size) // 2, icon_y + (420 - size) // 2), rounded)
        y = icon_y + 500
        for i, (text, font, fill) in enumerate(lines):
            kk = eased((age - 0.25 - 0.15 * i) / 0.45)
            if kk <= 0:
                y += font.size + 40
                continue
            layer = Image.new("RGBA", (W, font.size + 60), (0, 0, 0, 0))
            ImageDraw.Draw(layer).text((W / 2, 10), text, font=font, fill=fill, anchor="ma")
            layer.putalpha(layer.getchannel("A").point(lambda a: round(a * kk)))
            out.alpha_composite(layer, (0, round(y + 30 * (1 - kk))))
            y += font.size + 40
        return out.convert("RGB")


# ---------------------------------------------------------------- music

def note(name):
    names = {"C": -9, "C#": -8, "D": -7, "D#": -6, "E": -5, "F": -4, "F#": -3, "G": -2, "G#": -1, "A": 0,
             "A#": 1, "B": 2}
    return 440 * 2 ** ((names[name[:-1]] + 12 * (int(name[-1]) - 4)) / 12)


def lowpass(x, cutoff):
    a = np.exp(-2 * np.pi * cutoff / RATE)
    out = np.empty_like(x)
    acc = 0.0
    for i, v in enumerate(x):  # small buffers only (one note at a time)
        acc = (1 - a) * v + a * acc
        out[i] = acc
    return out


def music(seconds):
    """An upbeat, original loop: D - A - Bm - G at 118 BPM."""
    beat = 60 / 118
    n = int(seconds * RATE)
    mix = np.zeros(n)
    rng = np.random.default_rng(7)
    chords = [("D", ["D4", "F#4", "A4"], "D2"), ("A", ["C#4", "E4", "A4"], "A1"),
              ("Bm", ["D4", "F#4", "B4"], "B1"), ("G", ["D4", "G4", "B4"], "G1")]

    def add(signal, at, gain):
        i = int(at * RATE)
        if i >= n:
            return
        part = signal[: n - i]
        mix[i:i + len(part)] += gain * part

    def tone(freq, length, decay, harmonics=(1.0,), attack=0.005):
        t = np.arange(int(length * RATE)) / RATE
        wave_ = sum(a * np.sin(2 * np.pi * freq * (k + 1) * t) for k, a in enumerate(harmonics))
        return wave_ * np.minimum(1, t / attack) * np.exp(-decay * t)

    bars = int(seconds / (4 * beat)) + 1
    kick_t = np.arange(int(0.35 * RATE)) / RATE
    kick = np.sin(2 * np.pi * (45 * kick_t + 75 / 18 * (1 - np.exp(-18 * kick_t)))) * np.exp(-9 * kick_t)
    snare = rng.standard_normal(int(0.18 * RATE)) * np.exp(-22 * np.arange(int(0.18 * RATE)) / RATE)
    snare = snare - lowpass(snare, 900)
    hat = rng.standard_normal(int(0.05 * RATE))
    hat = (hat - lowpass(hat, 6000)) * np.exp(-80 * np.arange(len(hat)) / RATE)
    for bar in range(bars):
        t0 = bar * 4 * beat
        name, pad, bass = chords[bar % 4]
        last = t0 + 4 * beat > seconds - OUTRO + 0.6  # the closing card: let the chord ring
        for f in pad:  # warm pad, two detuned voices
            for detune in (0.997, 1.003):
                add(lowpass(tone(note(f) * detune, 4 * beat + 0.3, 0.35, (1, .5, .33, .25, .2), 0.08), 1800),
                    t0, 0.035)
        if bar == 0:
            continue
        for step in range(8):  # bass in eighth notes
            add(tone(note(bass), beat / 2, 7, (1, .35, .15)), t0 + step * beat / 2, 0.22)
        arp = [pad[0], pad[1], pad[2], pad[1]]
        for step in range(16):  # plucked arpeggio an octave up, in sixteenths
            f = note(arp[step % 4]) * 2
            add(tone(f, beat, 9, (1, .3, .12)), t0 + step * beat / 4, 0.07 if not last else 0.04)
        if bar == 1 or last:
            continue
        for b in range(4):
            add(kick, t0 + b * beat, 0.55)
            add(hat, t0 + b * beat + beat / 2, 0.12)
            if b % 2:
                add(snare, t0 + b * beat, 0.16)
    fade = int(1.6 * RATE)
    mix[-fade:] *= np.linspace(1, 0, fade)
    return mix


def read_wav(path):
    with wave.open(str(path)) as w:
        data = np.frombuffer(w.readframes(w.getnframes()), dtype=np.int16).astype(float) / 32768
        if w.getnchannels() == 2:
            data = data.reshape(-1, 2).mean(axis=1)
        if w.getframerate() != RATE:
            data = np.interp(np.arange(0, len(data), w.getframerate() / RATE), np.arange(len(data)), data)
    return data


def soundtrack(seconds, cues, sounds_dir, path):
    mix = music(seconds)
    for name, at, gain in cues:
        fx = read_wav(sounds_dir / f"{name}.wav")
        i = int(at * RATE)
        if 0 <= i < len(mix):
            part = fx[: len(mix) - i]
            mix[i:i + len(part)] += gain * part
    mix = np.tanh(1.2 * mix)
    mix *= 0.89 / max(1e-6, np.abs(mix).max())
    pcm = (mix * 32767).astype(np.int16)
    with wave.open(str(path), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(pcm.tobytes())


# ---------------------------------------------------------------- video

def main(raw_dir, out, font_dir, icon, sounds_dir):
    p = Painter(font_dir, icon)
    clips = [(Clip(raw_dir / name, start, end, speed), p.caption(head, sub))
             for name, start, end, speed, head, sub in SCENES]
    intro_n, outro_n = round(INTRO * FPS), round(OUTRO * FPS)
    total = intro_n + sum(c.count for c, _ in clips) + outro_n - FADE * (len(clips) + 1)
    seconds = total / FPS

    sfx = {"tap": ("tap", 0.8), "success": ("success", 0.7), "complete": ("complete", 0.8)}
    cues, offset = [], intro_n - FADE  # offset: first output frame of the scene
    for clip, _ in clips:
        for kind, t in clip.events:
            vt = clip.video_time(t)
            if 0 <= vt < clip.count / FPS:
                name, gain = sfx[kind]
                cues.append((name, offset / FPS + vt, gain))
        offset += clip.count - FADE

    def frames():
        yield from (p.card([("Kelime Bul", p.black(132), (255, 255, 255)),
                            ("Türkiye'yi kelimelerle gez", p.medium(54), GOLD)], i / FPS)
                    for i in range(intro_n))
        for clip, caption in clips:
            for i in range(clip.count):
                yield p.scene_frame(clip.at(i), caption, i / FPS)
        yield from (p.card([("Hemen indir!", p.black(120), (255, 255, 255)),
                            ("Google Play'de ücretsiz", p.medium(58), GOLD)], i / FPS)
                    for i in range(outro_n))

    def blended():
        """Cross-fade the last FADE frames of each part into the next one."""
        bounds = [intro_n] + [c.count for c, _ in clips] + [outro_n]
        it, held = frames(), []
        for part, length in enumerate(bounds):
            tail = []
            for i in range(length):
                frame = next(it)
                if part and i < FADE:
                    frame = Image.blend(held[i], frame, (i + 1) / (FADE + 1))
                if part < len(bounds) - 1 and i >= length - FADE:
                    tail.append(frame)
                else:
                    yield frame
            held = tail

    with tempfile.TemporaryDirectory() as tmp:
        audio = Path(tmp) / "music.wav"
        soundtrack(seconds, cues, sounds_dir, audio)
        enc = subprocess.Popen(
            ["ffmpeg", "-y", "-loglevel", "error", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{H}",
             "-r", str(FPS), "-i", "-", "-i", str(audio), "-c:v", "libx264", "-preset", "medium", "-crf", "18",
             "-pix_fmt", "yuv420p", "-c:a", "aac", "-b:a", "192k", "-movflags", "+faststart", "-shortest",
             str(out)], stdin=subprocess.PIPE)
        count = 0
        for frame in blended():
            enc.stdin.write(frame.tobytes())
            count += 1
            if count % 150 == 0:
                print(f"  {count}/{total} frames", flush=True)
        enc.stdin.close()
        if enc.wait():
            sys.exit("ffmpeg failed")
    print(f"wrote {out}: {count} frames, {count / FPS:.1f} s")


if __name__ == "__main__":
    main(*(Path(a) for a in sys.argv[1:6]))
