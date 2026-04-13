"""
Build a unified YOLO dataset for RF/CIS food recognition from:
 - AlfaFood (YOLO format)
 - GGCD (COCO format) -> converted with ml/coco_to_yolo.py

This script does NOT download datasets. It expects local paths.

Output:
  datasets/rf_yolo/
    images/train, images/val
    labels/train, labels/val
    dataset.yaml
    names.txt
"""

from __future__ import annotations

import argparse
import random
import shutil
from pathlib import Path


IMG_EXTS = {".jpg", ".jpeg", ".png", ".webp"}


def _iter_images(images_dir: Path):
    for p in images_dir.rglob("*"):
        if p.is_file() and p.suffix.lower() in IMG_EXTS:
            yield p


def _copy_pair(img: Path, label: Path, out_img: Path, out_lbl: Path):
    out_img.parent.mkdir(parents=True, exist_ok=True)
    out_lbl.parent.mkdir(parents=True, exist_ok=True)
    if not out_img.exists():
        shutil.copy2(img, out_img)
    if label.exists() and not out_lbl.exists():
        shutil.copy2(label, out_lbl)


def _write_yaml(out: Path, names: list[str]):
    yaml = [
        f"path: {out.as_posix()}",
        "train: images/train",
        "val: images/val",
        "names:",
    ]
    for i, n in enumerate(names):
        yaml.append(f"  {i}: {n}")
    (out / "dataset.yaml").write_text("\n".join(yaml) + "\n", encoding="utf-8")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--alfa-images", required=False, help="AlfaFood images dir (YOLO)")
    ap.add_argument("--alfa-labels", required=False, help="AlfaFood labels dir (YOLO)")
    ap.add_argument("--ggcd-images", required=False, help="GGCD images dir (after extract)")
    ap.add_argument("--ggcd-labels", required=False, help="GGCD labels dir (after coco_to_yolo)")
    ap.add_argument("--names", default="ml/rf_names_ru.txt", help="names.txt to use")
    ap.add_argument("--out", default="datasets/rf_yolo", help="Output dataset root")
    ap.add_argument("--val-ratio", type=float, default=0.1)
    ap.add_argument("--seed", type=int, default=42)
    args = ap.parse_args()

    out = Path(args.out)
    (out / "images/train").mkdir(parents=True, exist_ok=True)
    (out / "images/val").mkdir(parents=True, exist_ok=True)
    (out / "labels/train").mkdir(parents=True, exist_ok=True)
    (out / "labels/val").mkdir(parents=True, exist_ok=True)

    names_path = Path(args.names)
    names = [ln.strip() for ln in names_path.read_text(encoding="utf-8").splitlines() if ln.strip()]
    (out / "names.txt").write_text("\n".join(names) + "\n", encoding="utf-8")
    _write_yaml(out, names)

    pairs: list[tuple[Path, Path]] = []

    def add_source(images_dir: Path, labels_dir: Path):
        for img in _iter_images(images_dir):
            lbl = labels_dir / (img.stem + ".txt")
            if lbl.exists():
                pairs.append((img, lbl))

    if args.alfa_images and args.alfa_labels:
        add_source(Path(args.alfa_images), Path(args.alfa_labels))
    if args.ggcd_images and args.ggcd_labels:
        add_source(Path(args.ggcd_images), Path(args.ggcd_labels))

    if not pairs:
        raise SystemExit("No labeled image/label pairs found. Check paths.")

    random.seed(args.seed)
    random.shuffle(pairs)
    val_n = max(1, int(len(pairs) * args.val_ratio))
    val = pairs[:val_n]
    train = pairs[val_n:]

    for img, lbl in train:
        _copy_pair(img, lbl, out / "images/train" / img.name, out / "labels/train" / lbl.name)
    for img, lbl in val:
        _copy_pair(img, lbl, out / "images/val" / img.name, out / "labels/val" / lbl.name)

    print(f"Done. train={len(train)} val={len(val)} out={out}")


if __name__ == "__main__":
    main()


