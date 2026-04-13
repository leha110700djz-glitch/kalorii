"""
Train YOLOv8 on a prepared (preprocessed + labeled) dataset.

Expected dataset format: YOLO with dataset.yaml.
This script is intentionally minimal: point it at your dataset.yaml and run.

Example:
  python ml/train_yolov8.py --data D:/datasets/alfafood/dataset.yaml --model yolov8n.pt --epochs 50
"""

import argparse
from ultralytics import YOLO


def main():
    p = argparse.ArgumentParser()
    p.add_argument("--data", required=True, help="Path to dataset.yaml")
    p.add_argument("--model", default="yolov8n.pt", help="Base model or existing checkpoint")
    p.add_argument("--imgsz", type=int, default=640)
    p.add_argument("--epochs", type=int, default=50)
    p.add_argument("--batch", type=int, default=16)
    p.add_argument("--device", default="0", help="0,1,... or 'cpu'")
    p.add_argument("--project", default="runs-food")
    p.add_argument("--name", default="train")
    args = p.parse_args()

    model = YOLO(args.model)
    model.train(
        data=args.data,
        imgsz=args.imgsz,
        epochs=args.epochs,
        batch=args.batch,
        device=args.device,
        project=args.project,
        name=args.name,
    )


if __name__ == "__main__":
    main()


