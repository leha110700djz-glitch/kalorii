"""
Generate YOLO class names (names.txt) from NutriScanPro food database (RF/CIS focused).

By default produces RU names (one per line) which YOLOv8 can handle.
Optionally produces "slug" (latin) names for maximum compatibility.
"""

from __future__ import annotations

import argparse
import re
from pathlib import Path


_RE_SPACES = re.compile(r"\s+")
_RE_BAD = re.compile(r"[^\w\s%]+", flags=re.UNICODE)


_TRANS = str.maketrans(
    {
        "а": "a",
        "б": "b",
        "в": "v",
        "г": "g",
        "д": "d",
        "е": "e",
        "ё": "e",
        "ж": "zh",
        "з": "z",
        "и": "i",
        "й": "y",
        "к": "k",
        "л": "l",
        "м": "m",
        "н": "n",
        "о": "o",
        "п": "p",
        "р": "r",
        "с": "s",
        "т": "t",
        "у": "u",
        "ф": "f",
        "х": "h",
        "ц": "ts",
        "ч": "ch",
        "ш": "sh",
        "щ": "sch",
        "ъ": "",
        "ы": "y",
        "ь": "",
        "э": "e",
        "ю": "yu",
        "я": "ya",
    }
)


def _slugify_ru(text: str) -> str:
    t = (text or "").strip().lower()
    t = _RE_BAD.sub(" ", t)
    t = _RE_SPACES.sub(" ", t).strip()
    out = []
    for ch in t:
        if "а" <= ch <= "я" or ch == "ё":
            out.append(_TRANS.get(ch, ch))
        elif ch.isalnum() or ch in [" ", "%"]:
            out.append(ch)
        else:
            out.append(" ")
    s = "".join(out)
    s = _RE_SPACES.sub(" ", s).strip().replace(" ", "_")
    return s


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", default="ml/rf_names_ru.txt", help="Output names file")
    ap.add_argument("--slug", action="store_true", help="Write latin slugs instead of RU names")
    args = ap.parse_args()

    # Import from project
    import sys
    sys.path.append(str(Path(__file__).resolve().parents[1] / "api"))
    from food_database import FOODS  # type: ignore

    names = []
    seen = set()
    for f in FOODS:
        n = str(f.get("name", "")).strip()
        if not n:
            continue
        key = n.lower()
        if key in seen:
            continue
        seen.add(key)
        names.append(_slugify_ru(n) if args.slug else n)

    out = Path(args.out)
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text("\n".join(names) + "\n", encoding="utf-8")
    print(f"Wrote {len(names)} classes to {out}")


if __name__ == "__main__":
    main()


