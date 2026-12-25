#!/usr/bin/env python3
"""Download one licensed photo for each of the 50 stops in tools/places.json.

* Entries with "unsplash" use the Unsplash image CDN (Unsplash License).
* Entries with "file" use that Wikimedia Commons file (the photo chosen once
  and pinned, so builds do not depend on Commons search).
* Otherwise entries with "wiki" use the lead photo of the English Wikipedia article,
  taken from Wikimedia Commons, and only when its licence is free to reuse
  (public domain, CC0, CC BY or CC BY-SA; never NC or ND).

Every photo is cropped to portrait 900x1200 and saved as
assets/backgrounds/level_XX.jpg. Author, licence and source page are written
to assets/backgrounds/credits.json, which the app shows under Settings.
"""
import html
import io
import json
import re
import sys
import time
import urllib.parse
import urllib.error
import urllib.request
from pathlib import Path

from PIL import Image, ImageOps

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets" / "backgrounds"
PLACES = json.loads((ROOT / "tools" / "places.json").read_text(encoding="utf8"))
HEADERS = {"User-Agent": "KelimeBulAssetBuilder/1.2 (offline word game build script)"}
SIZE = (900, 1200)
BAD_NAME = re.compile(r"map|plan|karte|harita|locator|logo|flag|coat|seal|icon|diagram|drawing|engraving|"
                      r"canon|cannon|mosaic|coin|statue|bust|inscription|sarcophag|portrait|painting|stamp|postage|banknote|"
                      r"jewel|grave goods|museum_|artifact|artefact", re.I)
USED = set()  # never give two stops the same photo


def get(url, binary=False):
    last = None
    for attempt in range(8):
        time.sleep(0.7)  # stay well under Wikimedia's request limits
        try:
            req = urllib.request.Request(url, headers=HEADERS)
            with urllib.request.urlopen(req, timeout=60) as res:
                data = res.read()
            return data if binary else json.loads(data)
        except urllib.error.HTTPError as exc:
            last = exc
            wait = int(exc.headers.get("Retry-After") or 0) if exc.code == 429 else 0
            time.sleep(max(wait, 5 * (attempt + 1)))
        except Exception as exc:  # network hiccups: back off and retry
            last = exc
            time.sleep(3 * (attempt + 1))
    raise RuntimeError(f"{url}: {last}")


def api(host, **params):
    params.update(format="json", formatversion="2", maxlag="5")
    url = f"https://{host}/w/api.php?" + urllib.parse.urlencode(params)
    for attempt in range(6):
        data = get(url)
        if "query" in data:
            return data
        # Rate limits and lag come back as HTTP 200 with an "error" object.
        print(f"  retry {host}: {data.get('error', {}).get('code', 'no query')}", flush=True)
        time.sleep(10 * (attempt + 1))
    raise RuntimeError(f"{url}: {data.get('error', data)}")


def strip_html(text):
    return html.unescape(re.sub(r"<[^>]+>", "", text or "")).strip()


def free_licence(meta):
    name = (meta.get("LicenseShortName", {}).get("value") or "").strip()
    lower = name.lower()
    if re.search(r"\b(nc|nd)\b", lower):
        return None  # non-commercial or no-derivatives licences are not allowed
    if lower.startswith("cc") or "public domain" in lower or lower.startswith("pd"):
        return name
    return None


def commons_file(name):
    data = api("commons.wikimedia.org", action="query", titles="File:" + name,
               prop="imageinfo", iiprop="url|size|extmetadata|mime", iiurlwidth=1400)
    page = data["query"]["pages"][0]
    if page.get("missing") or "imageinfo" not in page:
        return None  # not on Commons (for example a local non-free file)
    info = page["imageinfo"][0]
    if info.get("mime") != "image/jpeg" or info.get("width", 0) < 900:
        return None
    meta = info.get("extmetadata", {})
    licence = free_licence(meta)
    if not licence:
        return None
    return {
        "url": info.get("thumburl") or info["url"],
        "page": info["descriptionurl"],
        "author": strip_html(meta.get("Artist", {}).get("value")) or "Bilinmiyor",
        "license": licence,
        "license_url": strip_html(meta.get("LicenseUrl", {}).get("value")),
    }


def usable(name, match, exclude=()):
    lower = name.lower()
    if not lower.endswith((".jpg", ".jpeg")) or BAD_NAME.search(name) or name in USED:
        return False
    if any(e in lower for e in exclude):
        return False
    return not match or any(m in lower for m in match)


def wiki_candidates(title):
    """Lead image first, then the other images of the English article."""
    data = api("en.wikipedia.org", action="query", titles=title, redirects=1,
               prop="pageimages|images", piprop="name", imlimit=80)
    page = data["query"]["pages"][0]
    if page.get("missing"):
        return []
    names = [page["pageimage"].replace("_", " ")] if page.get("pageimage") else []
    names += [image["title"].split(":", 1)[1] for image in page.get("images", [])]
    return names


def commons_search(query):
    data = api("commons.wikimedia.org", action="query", list="search", srsearch=query,
               srnamespace=6, srlimit=40)
    return [hit["title"].split(":", 1)[1] for hit in data["query"]["search"]]


def from_wikipedia(titles, match, exclude=(), pinned=None):
    if pinned:  # the photo chosen once and kept, so builds need no search
        found = commons_file(pinned)
        if found:
            USED.add(pinned)
            return found
        print(f"  pinned file unusable, searching: {pinned}", flush=True)
    tried = set()
    sources = [lambda t=t: wiki_candidates(t) for t in titles]
    sources += [lambda t=t: commons_search(t + " Turkey") for t in titles]
    for source in sources:
        checked = 0
        for name in source():
            if name in tried or not usable(name, match, exclude):
                continue
            tried.add(name)
            checked += 1
            found = commons_file(name)
            if found:
                USED.add(name)
                return found
            if checked >= 15:
                break
    return None


def from_unsplash(image, photo_id):
    return {
        "url": f"https://images.unsplash.com/{image}?auto=format&fit=crop&w=1200&q=80&fm=jpg",
        "page": "https://unsplash.com/photos/" + photo_id,
        "author": "Unsplash",
        "license": "Unsplash License",
        "license_url": "https://unsplash.com/license",
    }


def save(blob, path):
    image = Image.open(io.BytesIO(blob))
    image = ImageOps.exif_transpose(image).convert("RGB")
    image = ImageOps.fit(image, SIZE, Image.Resampling.LANCZOS, centering=(0.5, 0.45))
    image.save(path, "JPEG", quality=80, optimize=True, progressive=True)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    credits, failed = [], []
    for i, place in enumerate(PLACES, 1):
        try:
            source = from_unsplash(*place["unsplash"]) if "unsplash" in place else from_wikipedia(place["wiki"], place.get("match"), place.get("exclude", ()), place.get("file"))
            if not source:
                raise RuntimeError("no free-licensed JPEG photo found")
            blob = get(source.pop("url"), binary=True)
            save(blob, OUT / f"level_{i:02}.jpg")
        except Exception as exc:
            failed.append(f"{i:02} {place['name']}: {exc}")
            print("FAILED", failed[-1], flush=True)
            continue
        credits.append({"level": i, "location": place["name"], "source": source["page"],
                        "author": source["author"], "license": source["license"],
                        "license_url": source["license_url"]})
        print(f"{i:02}/{len(PLACES)} {place['name']} <- {source['page']} ({source['license']})", flush=True)
    (OUT / "credits.json").write_text(json.dumps(credits, ensure_ascii=False, indent=1), encoding="utf8")
    if failed:
        sys.exit("Missing photos:\n" + "\n".join(failed))


if __name__ == "__main__":
    main()
