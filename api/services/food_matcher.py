from __future__ import annotations

import re
from functools import lru_cache
from typing import Any, Dict, List, Optional, Tuple


_RE_SPACES = re.compile(r"\s+")
_RE_PUNCT = re.compile(r"[^\w\s%]+", flags=re.UNICODE)


def _normalize(text: str) -> str:
    """
    Normalize a food name for robust matching:
    - lowercase
    - replace ё->е
    - strip punctuation
    - collapse spaces
    """
    t = (text or "").strip().lower().replace("ё", "е")
    t = _RE_PUNCT.sub(" ", t)
    t = _RE_SPACES.sub(" ", t).strip()
    return t


# Minimal but high-impact RF/CIS synonym set (extend as you see real errors)
_SYNONYMS: Dict[str, str] = {
    # cheese / dairy
    "сыр твердый": "сыр",
    "сыр полутвердый": "сыр",
    "сырок": "сыр",
    "моцарелла": "сыр моцарелла",
    "пармезан": "сыр пармезан",
    # cucumber
    "огурец соленый": "огурец",
    "огурец маринованный": "огурец",
    "огурец малосольный": "огурец",
    # eggs
    "яйца": "яйцо",
    "яйцо вкрутую": "яйцо вареное",
    # borscht spelling
    "borscht": "борщ",
    "borsh": "борщ",
    "borsch": "борщ",
    # pilaf
    "plov": "плов",
    "pilaf": "плов",
    # dumplings
    "dumplings": "пельмени",
    "pelmeni": "пельмени",
    # ramen
    "ramen": "рамен",
}


@lru_cache(maxsize=1)
def _index_foods() -> Tuple[Dict[str, Dict[str, Any]], List[Dict[str, Any]]]:
    from food_database import FOODS

    foods: List[Dict[str, Any]] = [dict(f) for f in FOODS]
    idx: Dict[str, Dict[str, Any]] = {}
    for f in foods:
        name = str(f.get("name", "")).strip()
        if not name:
            continue
        idx[_normalize(name)] = f
    return idx, foods


def match_food(name: str) -> Optional[Dict[str, Any]]:
    """
    Try to match a model label/name to a food entry.
    Strategy:
      1) exact normalized match
      2) synonym normalized match
      3) best-effort contains match (token overlap)
    """
    idx, foods = _index_foods()
    q = _normalize(name)
    if not q:
        return None

    # exact
    if q in idx:
        return idx[q]

    # synonym (normalize first, then map)
    mapped = _SYNONYMS.get(q)
    if mapped:
        mapped_n = _normalize(mapped)
        if mapped_n in idx:
            return idx[mapped_n]

    # contains / overlap
    q_tokens = set(q.split())
    if not q_tokens:
        return None

    best = None
    best_score = 0
    for f in foods:
        n = _normalize(str(f.get("name", "")))
        tokens = set(n.split())
        if not tokens:
            continue
        overlap = len(q_tokens & tokens)
        if overlap <= 0:
            continue
        # prefer tighter matches
        score = overlap * 10 - abs(len(tokens) - len(q_tokens))
        if score > best_score:
            best_score = score
            best = f

    return best


