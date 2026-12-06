#!/usr/bin/env python3
"""Write the simplified outline of Turkey used by the map screen.

Source: Natural Earth 1:50m Admin 0 countries (public domain,
https://www.naturalearthdata.com). The outline is simplified with the
Douglas-Peucker algorithm and saved as assets/data/turkey.json:
a list of rings, each a flat list [lon, lat, lon, lat, ...].
Run once; the output is committed.
"""
import json
import math
import urllib.request
from pathlib import Path

URL = ("https://raw.githubusercontent.com/nvkelso/natural-earth-vector/master/"
       "geojson/ne_50m_admin_0_countries.geojson")
OUT = Path(__file__).resolve().parents[1] / "assets" / "data" / "turkey.json"
TOLERANCE = 0.03  # degrees, about 3 km


def simplify(points, tol):
    if len(points) < 3:
        return points
    (x1, y1), (x2, y2) = points[0], points[-1]
    length = math.hypot(x2 - x1, y2 - y1) or 1e-12
    worst, index = 0.0, 0
    for i in range(1, len(points) - 1):
        x0, y0 = points[i]
        d = abs((y2 - y1) * x0 - (x2 - x1) * y0 + x2 * y1 - y2 * x1) / length
        if d > worst:
            worst, index = d, i
    if worst <= tol:
        return [points[0], points[-1]]
    return simplify(points[:index + 1], tol)[:-1] + simplify(points[index:], tol)


def main():
    with urllib.request.urlopen(URL, timeout=120) as res:
        data = json.load(res)
    geometry = next(f["geometry"] for f in data["features"] if f["properties"].get("ADM0_A3") == "TUR")
    polygons = geometry["coordinates"] if geometry["type"] == "MultiPolygon" else [geometry["coordinates"]]
    rings = []
    for polygon in polygons:
        ring = polygon[0]
        # Split the closed ring in two so the end points of each half stay fixed.
        half = len(ring) // 2
        small = simplify(ring[:half + 1], TOLERANCE)[:-1] + simplify(ring[half:], TOLERANCE)
        if len(small) >= 4:
            rings.append([round(v, 3) for p in small for v in p])
    OUT.write_text(json.dumps({"source": "Natural Earth (public domain)", "rings": rings},
                              separators=(",", ":")), encoding="utf8")
    print(OUT, [len(r) // 2 for r in rings])


if __name__ == "__main__":
    main()
