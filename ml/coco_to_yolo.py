"""
Generic COCO -> YOLO converter (single-class or multi-class).

Usage example:
  python ml/coco_to_yolo.py --coco annotations.json --images images/ --out dataset_yolo/ --names names.txt

names.txt: one class name per line, index = class_id in YOLO.

This is intentionally simple and works as a building block for GGCD/FOODD conversions.
"""

from __future__ import annotations

import argparse
import json
import os
from pathlib import Path
from collections import defaultdict


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--coco", required=True, help="Path to COCO annotations JSON")
    ap.add_argument("--images", required=True, help="Directory with images referenced by COCO")
    ap.add_argument("--out", required=True, help="Output dataset root (will create labels/)")
    ap.add_argument("--names", required=True, help="Path to names.txt (one class per line)")
    ap.add_argument("--copy-images", action="store_true", help="Copy images into out/images/")
    args = ap.parse_args()

    out = Path(args.out)
    out_images = out / "images"
    out_labels = out / "labels"
    out_images.mkdir(parents=True, exist_ok=True)
    out_labels.mkdir(parents=True, exist_ok=True)

    with open(args.names, "r", encoding="utf-8") as f:
        names = [ln.strip() for ln in f.read().splitlines() if ln.strip()]
    name_to_idx = {n: i for i, n in enumerate(names)}

    with open(args.coco, "r", encoding="utf-8") as f:
        coco = json.load(f)

    # Map COCO category id -> YOLO class index by name (category.name must match names.txt)
    cat_id_to_yolo = {}
    for c in coco.get("categories", []):
        cname = str(c.get("name", "")).strip()
        if cname in name_to_idx:
            cat_id_to_yolo[int(c["id"])] = int(name_to_idx[cname])

    imgs = {int(i["id"]): i for i in coco.get("images", [])}
    anns_by_img = defaultdict(list)
    for a in coco.get("annotations", []):
        img_id = int(a["image_id"])
        anns_by_img[img_id].append(a)

    for img_id, img in imgs.items():
        file_name = img.get("file_name")
        if not file_name:
            continue
        w = float(img.get("width") or 0)
        h = float(img.get("height") or 0)
        if w <= 1 or h <= 1:
            continue

        yolo_lines = []
        for a in anns_by_img.get(img_id, []):
            cat_id = int(a.get("category_id"))
            if cat_id not in cat_id_to_yolo:
                continue  # category not in names.txt
            bbox = a.get("bbox")  # [x,y,width,height] in pixels
            if not bbox or len(bbox) != 4:
                continue
            x, y, bw, bh = map(float, bbox)
            # COCO bbox is top-left; YOLO needs center normalized
            cx = (x + bw / 2.0) / w
            cy = (y + bh / 2.0) / h
            nw = bw / w
            nh = bh / h
            cls = cat_id_to_yolo[cat_id]
            yolo_lines.append(f"{cls} {cx:.6f} {cy:.6f} {nw:.6f} {nh:.6f}")

        # Write label file even if empty? Better: only when has anns
        if yolo_lines:
            stem = Path(file_name).stem
            (out_labels / f"{stem}.txt").write_text("\n".join(yolo_lines) + "\n", encoding="utf-8")

        if args.copy_images:
            src = Path(args.images) / file_name
            if src.exists():
                dst = out_images / Path(file_name).name
                if src.resolve() != dst.resolve():
                    dst.write_bytes(src.read_bytes())
            else:
                # try by basename
                src2 = Path(args.images) / Path(file_name).name
                if src2.exists():
                    dst = out_images / Path(file_name).name
                    if src2.resolve() != dst.resolve():
                        dst.write_bytes(src2.read_bytes())

    print(f"Done. out={out}")


if __name__ == "__main__":
    main()


