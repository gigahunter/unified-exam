from __future__ import annotations

import argparse
import hashlib
import json
import re
import sys
from pathlib import Path
from typing import Any

import fitz
from PIL import Image

DEFAULT_DPI = 300
DEFAULT_PADDING_PX = 16
LOSSLESS_SIZE_LIMIT_BYTES = 60 * 1024
SAFE_ASSET_REL_RE = re.compile(r"^assets/images/[a-z0-9\-_/]+\.webp$")


def validate_output_path(repo_root: Path, out_path: Path) -> Path:
    root_resolved = repo_root.resolve()
    resolved = out_path.resolve() if out_path.is_absolute() else (root_resolved / out_path).resolve()
    if root_resolved not in resolved.parents:
        raise ValueError(f"Output path escapes repository root: {resolved}")
    rel = resolved.relative_to(root_resolved).as_posix()
    if ".." in rel or not SAFE_ASSET_REL_RE.match(rel):
        raise ValueError(
            f"Output path must match ^assets/images/[a-z0-9\\-_/]+\\.webp$: {rel}"
        )
    return resolved


def crop_pdf_region_to_webp(
    pdf_path: Path,
    page_number: int,
    bbox: tuple[float, float, float, float],
    out_path: Path,
    *,
    dpi: int = DEFAULT_DPI,
    padding_px: int = DEFAULT_PADDING_PX,
    repo_root: Path | None = None,
) -> dict[str, Any]:
    if page_number < 1:
        raise ValueError("page_number must be >= 1")
    if len(bbox) != 4:
        raise ValueError("bbox must have 4 coordinates: (x0, y0, x1, y1)")
    x0, y0, x1, y1 = bbox
    if x1 <= x0 or y1 <= y0:
        raise ValueError(f"Invalid bbox coordinates: {bbox}")

    if repo_root is not None:
        out_path = validate_output_path(repo_root, out_path)

    doc = fitz.open(str(pdf_path))
    try:
        if page_number > len(doc):
            raise IndexError(
                f"Page {page_number} out of range for {pdf_path} ({len(doc)} pages)"
            )
        page = doc[page_number - 1]
        scale = dpi / 72.0
        matrix = fitz.Matrix(scale, scale)
        clip = fitz.Rect(x0, y0, x1, y1) & page.rect
        if clip.is_empty:
            raise ValueError(f"Clip rect {bbox} does not intersect page {page_number}")
        pix = page.get_pixmap(matrix=matrix, clip=clip, alpha=False)
    finally:
        doc.close()

    cropped = Image.frombytes("RGB", (pix.width, pix.height), pix.samples)
    canvas_w = cropped.width + (padding_px * 2)
    canvas_h = cropped.height + (padding_px * 2)
    canvas = Image.new("RGB", (canvas_w, canvas_h), (255, 255, 255))
    canvas.paste(cropped, (padding_px, padding_px))

    out_path.parent.mkdir(parents=True, exist_ok=True)
    canvas.save(out_path, format="WEBP", lossless=True, method=6)
    encoding = "lossless"
    if out_path.stat().st_size > LOSSLESS_SIZE_LIMIT_BYTES:
        canvas.save(out_path, format="WEBP", quality=88, method=6)
        encoding = "quality=88"

    raw_bytes = out_path.read_bytes()
    digest = hashlib.sha256(raw_bytes).hexdigest()
    rel_path = (
        out_path.resolve().relative_to(repo_root.resolve()).as_posix()
        if repo_root is not None
        else out_path.as_posix()
    )

    return {
        "path": rel_path,
        "width": canvas_w,
        "height": canvas_h,
        "bytes": len(raw_bytes),
        "sha256": digest,
        "encoding": encoding,
    }


def render_preview_pages(pdf_path: Path, out_dir: Path, dpi: int = 150) -> list[str]:
    out_dir.mkdir(parents=True, exist_ok=True)
    doc = fitz.open(str(pdf_path))
    written: list[str] = []
    scale = dpi / 72.0
    matrix = fitz.Matrix(scale, scale)
    try:
        for idx, page in enumerate(doc, start=1):
            pix = page.get_pixmap(matrix=matrix, alpha=False)
            target = out_dir / f"{pdf_path.stem}_page_{idx:02d}.png"
            pix.save(str(target))
            written.append(str(target))
    finally:
        doc.close()
    return written


def parse_bbox_arg(raw: str) -> tuple[float, float, float, float]:
    parts = [float(p.strip()) for p in raw.split(",")]
    if len(parts) != 4:
        raise argparse.ArgumentTypeError("bbox must be 'x0,y0,x1,y1'")
    return (parts[0], parts[1], parts[2], parts[3])


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(
        description="使用 PyMuPDF 以 300 DPI 裁切 PDF 向量圖表並輸出純白底 16px 白邊 WebP。"
    )
    parser.add_argument("--pdf", type=Path, help="來源 PDF 路徑")
    parser.add_argument("--page", type=int, help="1-based 頁碼")
    parser.add_argument(
        "--bbox",
        type=parse_bbox_arg,
        help="PDF 座標裁切框 x0,y0,x1,y1（單位 pt）",
    )
    parser.add_argument("--out", type=Path, help="輸出 WebP 路徑（相對於 repo 根目錄）")
    parser.add_argument(
        "--spec",
        type=Path,
        help="批次裁切設定 JSON 檔（含 pdf 與 crops 陣列）",
    )
    parser.add_argument(
        "--preview-dir",
        type=Path,
        help="僅輸出全頁預覽 PNG 至指定目錄以供量測座標框",
    )
    parser.add_argument("--dpi", type=int, default=DEFAULT_DPI, help="渲染解析度（預設 300）")
    parser.add_argument(
        "--padding",
        type=int,
        default=DEFAULT_PADDING_PX,
        help="白邊留白像素（預設 16）",
    )
    parser.add_argument(
        "--repo-root",
        type=Path,
        default=Path(__file__).resolve().parent.parent,
        help="題庫倉庫根目錄",
    )
    args = parser.parse_args(argv)

    if args.preview_dir:
        if not args.pdf:
            parser.error("--preview-dir requires --pdf")
        pages = render_preview_pages(args.pdf, args.preview_dir)
        print(json.dumps({"previewPages": pages}, ensure_ascii=False, indent=2))
        return 0

    if args.spec:
        spec_data = json.loads(args.spec.read_text(encoding="utf-8"))
        pdf_path = Path(spec_data["pdf"])
        if not pdf_path.is_absolute():
            pdf_path = (args.repo_root / pdf_path).resolve()
        results = []
        for item in spec_data["crops"]:
            results.append(
                crop_pdf_region_to_webp(
                    pdf_path,
                    int(item["page"]),
                    tuple(float(v) for v in item["bbox"]),
                    Path(item["out"]),
                    dpi=int(item.get("dpi", args.dpi)),
                    padding_px=int(item.get("padding", args.padding)),
                    repo_root=args.repo_root,
                )
            )
        print(json.dumps(results, ensure_ascii=False, indent=2))
        return 0

    if not (args.pdf and args.page and args.bbox and args.out):
        parser.error("Provide --spec, --preview-dir, or all of --pdf --page --bbox --out")

    meta = crop_pdf_region_to_webp(
        args.pdf,
        args.page,
        args.bbox,
        args.out,
        dpi=args.dpi,
        padding_px=args.padding,
        repo_root=args.repo_root,
    )
    print(json.dumps(meta, ensure_ascii=False, indent=2))
    return 0


if __name__ == "__main__":
    sys.exit(main())
