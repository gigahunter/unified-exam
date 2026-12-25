from __future__ import annotations

import argparse
import hashlib
import json
import re
import sys
import zipfile
from datetime import datetime, timezone
from pathlib import Path
from typing import Any

SAFE_REL_PATH_RE = re.compile(r"^(data|assets)/[a-z0-9\-_/]+\.(json|webp|md)$")
MANUAL_INDEX_PATH = "data/manual/index.json"
MANUAL_CHAPTER_RE = re.compile(r"^data/manual/[a-z0-9\-]+\.md$")
CURRICULUM_FILE_RE = re.compile(r"^data/curriculum/([a-z0-9\-]+)\.json$")
QUESTIONS_FILE_RE = re.compile(r"^data/questions/([a-z0-9\-]+)/(\d{3})\.json$")
AI_QUESTIONS_FILE_RE = re.compile(r"^data/questions/([a-z0-9\-]+)/ai-[a-z0-9\-]+\.json$")
WRITING_FILE_RE = re.compile(r"^data/writing/([a-z0-9\-]+)\.json$")
BLUEPRINT_FILE_RE = re.compile(r"^data/blueprints/([a-z0-9\-]+)/(\d{3})\.json$")
REFERENCE_JSON_RE = re.compile(r"^data/reference/([a-z0-9\-]+)/.+\.json$")
REFERENCE_IMAGE_RE = re.compile(r"^data/reference/([a-z0-9\-]+)/images/(\d{3})/[a-z0-9\-_]+\.webp$")
REFERENCE_PDF_RE = re.compile(r"^data/reference/[a-z0-9\-]+/pdfs/.+$")
ASSET_IMAGE_FILE_RE = re.compile(r"^assets/images/([a-z0-9\-]+)/(\d{3})/[a-z0-9\-_]+\.webp$")

# repo-only 資產目錄：不進 App manifest（D-07/D-11/D-37/D-20；Pitfall 1）。
# data/papers 為試題本 PDF 副本，data/ai-batches 為 AI 批次審題報告，永不收錄。
REPO_ONLY_DIRS = {"data/curriculum-index", "data/answer-keys", "data/papers", "data/ai-batches"}


TEXT_EXTENSIONS = {".json", ".md"}
CONTENT_BUNDLE_NAME = "qbank-content.zip"
IMAGES_BUNDLE_NAME = "qbank-images.zip"
FIXED_ZIP_TIMESTAMP = (1980, 1, 1, 0, 0, 0)


def _read_normalized_bytes(path: Path) -> bytes:
    raw = path.read_bytes()
    if path.suffix.lower() in TEXT_EXTENSIONS:
        raw = raw.replace(b"\r\n", b"\n")
    return raw


def sha256_file(path: Path) -> tuple[str, int]:
    raw = _read_normalized_bytes(path)
    return hashlib.sha256(raw).hexdigest(), len(raw)


def _write_zip_entry(zf: zipfile.ZipFile, rel_path: str, raw: bytes) -> None:
    info = zipfile.ZipInfo(filename=rel_path, date_time=FIXED_ZIP_TIMESTAMP)
    info.compress_type = zf.compression
    info.external_attr = 0o100644 << 16
    zf.writestr(info, raw)


def build_bundles(
    repo_root: Path,
    *,
    manifest: dict[str, Any],
    out_dir: Path,
) -> dict[str, Any]:
    root = repo_root.resolve()
    out_dir.mkdir(parents=True, exist_ok=True)
    content_path = out_dir / CONTENT_BUNDLE_NAME
    images_path = out_dir / IMAGES_BUNDLE_NAME

    content_count = 0
    images_count = 0
    with (
        zipfile.ZipFile(
            content_path,
            "w",
            compression=zipfile.ZIP_DEFLATED,
            compresslevel=6,
        ) as content_zf,
        zipfile.ZipFile(
            images_path,
            "w",
            compression=zipfile.ZIP_STORED,
        ) as images_zf,
    ):
        for rel, entry in sorted(manifest.get("files", {}).items()):
            classify_file(rel)
            file_path = (root / rel).resolve()
            if root not in file_path.parents or not file_path.is_file():
                raise FileNotFoundError(f"Bundle source missing or out of root: {rel}")
            raw = _read_normalized_bytes(file_path)
            digest = hashlib.sha256(raw).hexdigest()
            if len(raw) != entry["bytes"] or digest != entry["sha256"]:
                raise ValueError(
                    f"Manifest mismatch for {rel}: "
                    f"expected ({entry['bytes']}, {entry['sha256']}), "
                    f"got ({len(raw)}, {digest})"
                )
            if entry["kind"] == "image":
                _write_zip_entry(images_zf, rel, raw)
                images_count += 1
            else:
                _write_zip_entry(content_zf, rel, raw)
                content_count += 1

    content_sha, content_bytes = sha256_file(content_path)
    images_sha, images_bytes = sha256_file(images_path)
    return {
        "bundleVersion": manifest["bundleVersion"],
        "content": {
            "file": CONTENT_BUNDLE_NAME,
            "sha256": content_sha,
            "bytes": content_bytes,
            "count": content_count,
        },
        "images": {
            "file": IMAGES_BUNDLE_NAME,
            "sha256": images_sha,
            "bytes": images_bytes,
            "count": images_count,
        },
    }


def classify_file(rel_path: str) -> dict[str, Any]:
    if not SAFE_REL_PATH_RE.match(rel_path):
        raise ValueError(f"Unsafe relative path: {rel_path}")

    if rel_path == "data/subjects.json":
        return {"kind": "subjects"}

    if rel_path == "data/groups.json":
        return {"kind": "groups"}

    if rel_path == MANUAL_INDEX_PATH or MANUAL_CHAPTER_RE.match(rel_path):
        return {"kind": "manual"}

    if rel_path.endswith(".md"):
        raise ValueError(f"Markdown files are only allowed under data/manual/: {rel_path}")

    m_curr = CURRICULUM_FILE_RE.match(rel_path)
    if m_curr:
        return {"kind": "curriculum", "subject": m_curr.group(1)}

    m_q = QUESTIONS_FILE_RE.match(rel_path)
    if m_q:
        return {
            "kind": "questions",
            "subject": m_q.group(1),
            "year": int(m_q.group(2)),
        }

    m_ai_q = AI_QUESTIONS_FILE_RE.match(rel_path)
    if m_ai_q:
        return {
            "kind": "questions",
            "subject": m_ai_q.group(1),
            "year": 900,
            "source": "ai_generated",
        }

    # 寫作題庫檔（QBANK-10）：單科一檔（如 data/writing/chinese.json）。
    # writing 檔不計入 questionCount／availableYears 聚合（見下方 kind == "questions" 分支）。
    m_writing = WRITING_FILE_RE.match(rel_path)
    if m_writing:
        return {"kind": "writing", "subject": m_writing.group(1)}

    m_bp = BLUEPRINT_FILE_RE.match(rel_path)
    if m_bp:
        return {
            "kind": "blueprint",
            "subject": m_bp.group(1),
            "year": int(m_bp.group(2)),
        }

    m_ref_json = REFERENCE_JSON_RE.match(rel_path)
    if m_ref_json:
        return {"kind": "reference", "subject": m_ref_json.group(1)}

    m_ref_img = REFERENCE_IMAGE_RE.match(rel_path)
    if m_ref_img:
        return {
            "kind": "image",
            "subject": m_ref_img.group(1),
            "year": int(m_ref_img.group(2)),
        }

    m_img = ASSET_IMAGE_FILE_RE.match(rel_path)
    if m_img:
        return {
            "kind": "image",
            "subject": m_img.group(1),
            "year": int(m_img.group(2)),
        }

    raise ValueError(f"Unrecognized qbank file path layout: {rel_path}")


def build_manifest(
    repo_root: Path,
    *,
    bundle_version: str,
    min_app_schema_version: int = 8,
    generated_at: str | None = None,
) -> dict[str, Any]:
    root = repo_root.resolve()
    subjects_path = root / "data" / "subjects.json"
    if not subjects_path.exists():
        raise FileNotFoundError(f"Missing required index: {subjects_path}")

    subjects_doc = json.loads(subjects_path.read_text(encoding="utf-8"))
    years_by_subject: dict[str, set[int]] = {}
    counts_by_subject: dict[str, int] = {}
    files: dict[str, dict[str, Any]] = {}

    candidate_paths: list[Path] = []
    for folder in ("data", "assets"):
        base = root / folder
        if base.exists():
            for p in base.rglob("*"):
                if p.is_file():
                    candidate_paths.append(p)

    for file_path in sorted(candidate_paths, key=lambda p: p.relative_to(root).as_posix()):
        rel = file_path.relative_to(root).as_posix()
        if (
            any(rel == d or rel.startswith(d + "/") for d in REPO_ONLY_DIRS)
            or REFERENCE_PDF_RE.match(rel)
        ):
            continue
        meta = classify_file(rel)
        digest, size = sha256_file(file_path)
        entry: dict[str, Any] = {"kind": meta["kind"]}
        if "source" in meta:
            entry["source"] = meta["source"]
        if "subject" in meta:
            entry["subject"] = meta["subject"]
        if "year" in meta:
            entry["year"] = meta["year"]
        entry["sha256"] = digest
        entry["bytes"] = size
        files[rel] = entry

        if meta["kind"] == "questions":
            q_doc = json.loads(file_path.read_text(encoding="utf-8"))
            subj = q_doc.get("subject")
            if subj != meta["subject"]:
                raise ValueError(
                    f"{rel}: subject mismatch (doc={subj!r}, path={meta['subject']!r})"
                )
            yr = int(q_doc["year"])
            if q_doc.get("source") == "ai_generated":
                entry["source"] = "ai_generated"
                entry["year"] = yr
            else:
                if yr != meta["year"]:
                    raise ValueError(
                        f"{rel}: year mismatch (doc={yr!r}, path={meta['year']!r})"
                    )
                years_by_subject.setdefault(subj, set()).add(yr)
            active_count = sum(
                1 for q in q_doc.get("questions", []) if not q.get("isDeprecated", False)
            )
            counts_by_subject[subj] = counts_by_subject.get(subj, 0) + active_count

    subjects_summary: list[dict[str, Any]] = []
    for subj in subjects_doc.get("subjects", []):
        slug = subj["slug"]
        summary = {
            "slug": slug,
            "nameZh": subj["nameZh"],
            "shortNameZh": subj["shortNameZh"],
            "tcteCode": subj["tcteCode"],
            "sortOrder": subj.get("sortOrder", len(subjects_summary) + 1),
            "availableYears": sorted(years_by_subject.get(slug, set())),
            "questionCount": counts_by_subject.get(slug, 0),
        }
        if "kind" in subj:
            summary["kind"] = subj["kind"]
        subjects_summary.append(summary)

    timestamp = generated_at or datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
    return {
        "schemaVersion": 1,
        "bundleVersion": bundle_version,
        "generatedAt": timestamp,
        "minAppSchemaVersion": min_app_schema_version,
        "subjects": subjects_summary,
        "files": files,
    }


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(
        description="掃描 data/ 與 assets/ 計算 SHA-256 與檔案大小並產出 manifest.json。"
    )
    parser.add_argument(
        "--root",
        type=Path,
        default=Path(__file__).resolve().parent.parent,
        help="題庫倉庫根目錄",
    )
    parser.add_argument(
        "--bundle-version",
        default=datetime.now(timezone.utc).strftime("%Y.%m.%d.1"),
        help="manifest bundleVersion（例如 2026.12.05.1）",
    )
    parser.add_argument(
        "--min-app-schema-version",
        type=int,
        default=8,
        help="最低需求 App Drift schemaVersion（預設 8）",
    )
    parser.add_argument(
        "--out",
        type=Path,
        default=None,
        help="輸出 manifest 路徑（預設寫入 {root}/manifest.json）",
    )
    parser.add_argument(
        "--sync-subjects",
        action="store_true",
        help="依最新聚合結果回寫更新 data/subjects.json 之 availableYears 與 questionCount",
    )
    parser.add_argument(
        "--package-bundles-dir",
        type=Path,
        default=None,
        help="依既有 manifest.json 打包 qbank-content.zip 與 qbank-images.zip 至指定目錄",
    )
    args = parser.parse_args(argv)

    if args.package_bundles_dir is not None:
        manifest_path = args.out or (args.root / "manifest.json")
        manifest = json.loads(manifest_path.read_text(encoding="utf-8"))
        summary = build_bundles(
            args.root,
            manifest=manifest,
            out_dir=args.package_bundles_dir,
        )
        print(json.dumps(summary, ensure_ascii=False))
        return 0

    manifest = build_manifest(
        args.root,
        bundle_version=args.bundle_version,
        min_app_schema_version=args.min_app_schema_version,
    )
    if args.sync_subjects:
        subjects_path = args.root.resolve() / "data" / "subjects.json"
        subjects_doc = json.loads(subjects_path.read_text(encoding="utf-8"))
        summary_by_slug = {s["slug"]: s for s in manifest["subjects"]}
        updated_subjects: list[dict[str, Any]] = []
        for subj in subjects_doc.get("subjects", []):
            actual = summary_by_slug.get(subj["slug"])
            new_subj = dict(subj)
            if actual is not None:
                new_subj["availableYears"] = actual["availableYears"]
                new_subj["questionCount"] = actual["questionCount"]
            updated_subjects.append(new_subj)
        subjects_doc["subjects"] = updated_subjects
        with subjects_path.open("w", encoding="utf-8", newline="\n") as fh:
            fh.write(json.dumps(subjects_doc, ensure_ascii=False, indent=2) + "\n")
        manifest = build_manifest(
            args.root,
            bundle_version=args.bundle_version,
            min_app_schema_version=args.min_app_schema_version,
            generated_at=manifest["generatedAt"],
        )
    out_path = args.out or (args.root / "manifest.json")
    with out_path.open("w", encoding="utf-8", newline="\n") as fh:
        fh.write(json.dumps(manifest, ensure_ascii=False, indent=2) + "\n")
    print(
        json.dumps(
            {
                "output": str(out_path),
                "bundleVersion": manifest["bundleVersion"],
                "fileCount": len(manifest["files"]),
            },
            ensure_ascii=False,
        )
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
