"""
Fetch freely licensed images from Wikimedia Commons for recipes and save as Flutter assets.

Only downloads files with licenses we can legally redistribute in the app:
- Public domain / CC0 / CC BY / CC BY-SA

Outputs:
- assets/recipes/photos/<recipe_id>.<ext>
- assets/recipes/photos/ATTRIBUTION.json  (author/license/source for each file)
"""

from __future__ import annotations

import json
import os
import re
import time
from dataclasses import dataclass
from pathlib import Path
from typing import Any, Optional

import requests

try:
    from PIL import Image  # type: ignore
except Exception:  # pragma: no cover
    Image = None  # type: ignore


ROOT = Path(__file__).resolve().parents[1]
RECIPES_DB = ROOT / "lib" / "core" / "data" / "recipes_database.dart"
OUT_DIR = ROOT / "assets" / "recipes" / "photos"
ATTR_PATH = OUT_DIR / "ATTRIBUTION.json"

COMMONS_API = "https://commons.wikimedia.org/w/api.php"
UA = "NutriScanPro/1.0 (image fetcher; contact: local-dev)"
HEADERS = {
    "User-Agent": UA,
    "Accept": "application/json,text/plain,*/*",
}

# Thumb widths must follow Wikimedia guidance; keep it modest to avoid rate limits.
DEFAULT_THUMB_WIDTH = 640

MAP_OUT = ROOT / "lib" / "core" / "data" / "recipe_image_map.dart"

ALLOWED_LICENSES = {
    "Public domain",
    "CC0",
    "CC BY 4.0",
    "CC BY-SA 4.0",
    "CC BY 3.0",
    "CC BY-SA 3.0",
    "CC BY 2.0",
    "CC BY-SA 2.0",
    "CC BY",
    "CC BY-SA",
}

TRANSLATIONS = {
    # Cyrillic substring -> better Commons search term (usually English)
    "борщ": "borscht",
    "карбонара": "carbonara",
    "лазанья": "lasagna",
    "плов": "pilaf",
    "шакшука": "shakshuka",
    "хумус": "hummus",
    "цезарь": "caesar salad",
    "греческий салат": "greek salad",
    "йогурт": "yogurt bowl",
    "чиа": "chia pudding",
    "сырники": "syrniki",
    "омлет": "omelette",
    "фриттата": "frittata",
    "гранола": "granola",
    "панкейки": "pancakes",
    "тосты": "toast",
    "буррито": "breakfast burrito",
    "авокадо": "avocado",
    "стейк": "beef steak",
    "тунец": "tuna",
    "мороженое": "ice cream",
    "чизкейк": "cheesecake",
    "том ям": "tom yum",
    "лосось": "salmon",
    "овсян": "oatmeal",
}


def _slug(s: str) -> str:
    s = s.lower().strip()
    s = re.sub(r"[^a-z0-9а-яё _-]+", "", s, flags=re.IGNORECASE)
    s = s.replace("ё", "е")
    s = re.sub(r"\s+", "_", s)
    return s[:80] if len(s) > 80 else s


def _read_recipes() -> list[dict[str, str]]:
    txt = RECIPES_DB.read_text(encoding="utf-8")
    # very lightweight parse: pull id + name
    # Recipe(
    #   id: '1',
    #   name: 'Овсяная каша с фруктами',
    recipes: list[dict[str, str]] = []
    for m in re.finditer(r"Recipe\(\s*[\s\S]*?id:\s*'([^']+)'\s*,\s*[\s\S]*?name:\s*'([^']+)'", txt):
        recipes.append({"id": m.group(1), "name": m.group(2)})
    return recipes


def _commons_search(query: str) -> list[int]:
    params = {
        "action": "query",
        "format": "json",
        "list": "search",
        "srnamespace": "6",  # File:
        "srlimit": "10",
        "srsearch": query,
    }
    r = _get(COMMONS_API, params=params)
    r.raise_for_status()
    data = r.json()
    return [int(x["pageid"]) for x in (data.get("query", {}).get("search") or []) if "pageid" in x]


def _commons_imageinfo(pageid: int, thumb_width: int) -> Optional[dict[str, Any]]:
    params = {
        "action": "query",
        "format": "json",
        "prop": "imageinfo",
        "pageids": str(pageid),
        "iiprop": "url|extmetadata",
        "iiurlwidth": str(thumb_width),
    }
    r = _get(COMMONS_API, params=params)
    r.raise_for_status()
    pages = (r.json().get("query", {}).get("pages") or {})
    p = pages.get(str(pageid))
    if not p:
        return None
    ii = (p.get("imageinfo") or [])
    if not ii:
        return None
    return ii[0]


def _get_meta_str(meta: dict[str, Any], key: str) -> str:
    v = (meta.get(key) or {})
    # extmetadata values are { "value": "<html>" }
    raw = v.get("value")
    if raw is None:
        return ""
    # strip basic html tags
    s = re.sub(r"<[^>]+>", "", str(raw))
    return s.strip()


def _pick_allowed_license(info: dict[str, Any]) -> Optional[str]:
    meta = info.get("extmetadata") or {}
    lic = _get_meta_str(meta, "LicenseShortName") or _get_meta_str(meta, "License")
    if not lic:
        return None
    # normalize common variants
    lic = lic.replace("Creative Commons ", "CC ").strip()
    # accept if startswith allowed (some include extra text)
    for a in ALLOWED_LICENSES:
        if lic == a or lic.startswith(a):
            return a
    if "public domain" in lic.lower():
        return "Public domain"
    return None


def _download(url: str, out_path: Path) -> bool:
    out_path.parent.mkdir(parents=True, exist_ok=True)
    r = _get(url, timeout=30)
    if r.status_code == 429:
        return False
    r.raise_for_status()
    out_path.write_bytes(r.content)
    return True


def _downscale_inplace(path: Path, *, max_width: int = 640) -> None:
    if Image is None:
        return
    try:
        with Image.open(path) as im:
            im = im.convert("RGB")
            if im.width <= max_width:
                return
            h = int(im.height * (max_width / float(im.width)))
            im = im.resize((max_width, h))
            # Always save as jpg for smaller APK size
            out_jpg = path.with_suffix(".jpg")
            im.save(out_jpg, format="JPEG", quality=88, optimize=True)
            if out_jpg != path:
                try:
                    path.unlink(missing_ok=True)  # py>=3.8
                except Exception:
                    pass
    except Exception:
        return


def _get(url: str, *, params: Optional[dict[str, Any]] = None, timeout: int = 20) -> requests.Response:
    """
    Small wrapper with throttling + retry/backoff for Wikimedia.
    """
    max_attempts = 6
    backoff = 1.2
    for attempt in range(1, max_attempts + 1):
        # gentle throttle
        time.sleep(0.6)
        r = requests.get(url, params=params, timeout=timeout, headers=HEADERS)
        if r.status_code in (429, 503, 502, 504):
            # exponential backoff
            wait = min(30.0, (backoff ** attempt) * 1.5)
            time.sleep(wait)
            continue
        return r
    return r


def _write_dart_map(attribution: dict[str, Any]) -> None:
    """
    Generate a Dart map for fast lookup without scanning the assets at runtime.
    """
    items = []
    for rid, meta in attribution.items():
        if isinstance(meta, dict) and meta.get("status") == "downloaded" and meta.get("file"):
            items.append((str(rid), str(meta["file"])))
    items.sort(key=lambda x: int(x[0]) if x[0].isdigit() else x[0])

    lines = [
        "// GENERATED FILE. Do not edit by hand.",
        "// Generated by tools/fetch_commons_recipe_images.py",
        "const Map<String, String> recipeImageAssets = {",
    ]
    for rid, path in items:
        lines.append(f"  '{rid}': '{path}',")
    lines.append("};")
    MAP_OUT.parent.mkdir(parents=True, exist_ok=True)
    MAP_OUT.write_text("\n".join(lines) + "\n", encoding="utf-8")


def main() -> None:
    thumb_width = int(os.getenv("COMMONS_THUMB_WIDTH", str(DEFAULT_THUMB_WIDTH)))
    # Clamp to a safe, common width to avoid Wikimedia 429 guidance issues.
    if thumb_width > DEFAULT_THUMB_WIDTH:
        thumb_width = DEFAULT_THUMB_WIDTH
    limit = int(os.getenv("COMMONS_LIMIT", "0") or "0")  # 0 = all

    recipes = _read_recipes()
    if limit > 0:
        recipes = recipes[:limit]

    OUT_DIR.mkdir(parents=True, exist_ok=True)

    attribution: dict[str, Any] = {}
    if ATTR_PATH.exists():
        try:
            attribution = json.loads(ATTR_PATH.read_text(encoding="utf-8"))
        except Exception:
            attribution = {}

    ok = 0
    for r in recipes:
        rid = r["id"]
        name = r["name"]

        # If already downloaded, skip
        existing = list(OUT_DIR.glob(f"{rid}.*"))
        if existing:
            ok += 1
            continue

        n0 = re.sub(r"\(.*?\)", "", name).strip()
        parts = [p for p in re.split(r"[ ,–—-]+", n0) if p]
        short1 = parts[0] if parts else n0
        short2 = " ".join(parts[:2]) if len(parts) >= 2 else short1
        last = parts[-1] if parts else n0

        en_terms: list[str] = []
        low = n0.lower()
        for k, v in TRANSLATIONS.items():
            if k in low:
                en_terms.append(v)

        # Query strategy: broad to specific; avoid only exact-title searches
        queries = [
            f'"{n0}"',
            f'"{short2}"',
            f'"{short1}"',
            f'"{last}"',
            *[f'"{t}" food' for t in en_terms],
            *[f'"{t}" dish' for t in en_terms],
            *[f'"{t}"' for t in en_terms],
            f'intitle:"{short2}"',
            f'intitle:"{short1}"',
        ]

        chosen = None
        for q in queries:
            pageids = _commons_search(q)
            for pid in pageids:
                info = _commons_imageinfo(pid, thumb_width)
                if not info:
                    continue
                lic = _pick_allowed_license(info)
                if not lic:
                    continue
                # Prefer thumbnail url (smaller, good for APK size)
                url = info.get("thumburl") or info.get("url")
                if not url:
                    continue
                chosen = (url, info, lic)
                break
            if chosen:
                break

        if not chosen:
            # no legal image found — keep generator fallback
            attribution[rid] = {"status": "not_found"}
            continue

        url, info, lic = chosen
        # IMPORTANT: avoid Wikimedia thumb URLs (they can 429 on non-step widths).
        # Download the original, then optionally downscale locally.
        orig_url = info.get("url") or url

        ext = "jpg"
        m = re.search(r"\.([a-zA-Z0-9]+)(?:\?|$)", orig_url)
        if m:
            ext = m.group(1).lower()
            if ext not in ("jpg", "jpeg", "png", "webp"):
                ext = "jpg"
        out_path = OUT_DIR / f"{rid}.{ext}"
        ok_download = _download(orig_url, out_path)
        if not ok_download:
            attribution[rid] = {"status": "rate_limited"}
            # stop early so we don't get fully blocked; user can rerun later
            break
        _downscale_inplace(out_path, max_width=DEFAULT_THUMB_WIDTH)

        meta = info.get("extmetadata") or {}
        attribution[rid] = {
            "status": "downloaded",
            "file": (OUT_DIR / f"{rid}.jpg").relative_to(ROOT).as_posix()
            if (OUT_DIR / f"{rid}.jpg").exists()
            else out_path.relative_to(ROOT).as_posix(),
            "source_url": info.get("descriptionurl") or "",
            "image_url": orig_url,
            "license": lic,
            "author": _get_meta_str(meta, "Artist") or _get_meta_str(meta, "Author"),
            "credit": _get_meta_str(meta, "Credit"),
        }
        ok += 1

    ATTR_PATH.write_text(json.dumps(attribution, ensure_ascii=False, indent=2), encoding="utf-8")
    _write_dart_map(attribution)
    print(f"Done. Have images for {ok}/{len(recipes)} recipes. Attribution: {ATTR_PATH}")


if __name__ == "__main__":
    main()




