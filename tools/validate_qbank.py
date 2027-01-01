from __future__ import annotations

import argparse
import hashlib
import json
import os
import re
import sys
from pathlib import Path
from typing import Any

import jsonschema
from PIL import Image

from build_subjects import compute_subjects_summary
from extract_tcte import parse_confirm_errata, parse_standard_answers

SUBJECT_SLUG_RE = re.compile(r"^[a-z][a-z0-9]*(?:-[a-z0-9]+)*$")
EXPECTED_OPTION_ORDER = ["A", "B", "C", "D"]
MAX_JSON_BYTES = 10 * 1024 * 1024
MAX_IMAGE_BYTES = 5 * 1024 * 1024
MAX_REFERENCE_IMAGE_BYTES = 512000

# CI-only 資產目錄（D-07/D-11/D-37）：不進 App manifest，strict 磁碟全掃須排除（Pitfall 1）。
# data/papers 收錄試題本 PDF 副本（著作權法 9(1)(5)，D-37）——manifest 檔案樣式僅 json|webp，
# PDF 永不收錄，故 strict 全掃同樣排除（標準答案 PDF 另由 .gitignore 機械擋在 repo 外）。
CI_ONLY_DIRS = {"data/curriculum-index", "data/answer-keys", "data/papers", "data/ai-batches"}
REFERENCE_PDF_RE = re.compile(r"^data/reference/[a-z0-9\-]+/pdfs/.+$")
GROUP_TCTE_CODE_RE = re.compile(r"^\d{2}$")
ALLOWED_SUBJECT_KINDS = {"question_bank", "reference"}
ALLOWED_GROUP_STATUSES = {"active", "historical"}
ALLOWED_CURRICULUM_GENERATIONS = {"99", "108", "116"}
APP_V10_SCHEMA_VERSION = 10
# 專業科目課綱五段式 learning-content code（如 商管-專-會計-A-b）。
PROFESSIONAL_TCTE_CODE_RE = re.compile(r"^[^-\s]+-[^-\s]+-[^-\s]+-[A-Z]-[a-z]{1,2}$")

SAFE_REL_PATH_RE = re.compile(r"^(data|assets)/[a-z0-9\-_/]+\.(json|webp|md)$")
MANUAL_INDEX_PATH = "data/manual/index.json"
MANUAL_CHAPTER_RE = re.compile(r"^data/manual/[a-z0-9\-]+\.md$")
MANUAL_FILENAME_RE = re.compile(r"^[a-z0-9\-]+\.md$")
MANUAL_ID_RE = re.compile(r"^[a-z0-9\-]+$")
ROUTE_SCHEME_RE = re.compile(r"route://", re.IGNORECASE)
SHA256_RE = re.compile(r"^[a-f0-9]{64}$")
QUESTION_ID_RE = re.compile(
    r"^(?!ai-)([a-z][a-z0-9]*(?:-[a-z0-9]+)*)-(\d{3})-(\d+)(?:-s(\d+))?$"
)
# v2（D-14）：擴充 nc-form（官方大題＋子號），如 english-113-nc1-1
QUESTION_ID_V2_RE = re.compile(
    r"^(?!ai-)([a-z][a-z0-9]*(?:-[a-z0-9]+)*)-(\d{3})-(nc(\d+)-)?(\d+)(?:-s(\d+))?$"
)
AI_QUESTION_ID_RE = re.compile(
    r"^ai-([a-z][a-z0-9]*(?:-[a-z0-9]+)*)-([a-z0-9]+)-(\d+)$"
)
GROUP_ID_RE = re.compile(
    r"^([a-z][a-z0-9]*(?:-[a-z0-9]+)*)-(\d{3})-g(\d+)$"
)
# Gate3（D-36）：官方來源 URL 樣式與 ISO 日期
OFFICIAL_SOURCE_URL_RE = re.compile(r"^https://([a-z0-9-]+\.)*tcte\.edu\.tw/")
ISO_DATE_RE = re.compile(r"^\d{4}-\d{2}-\d{2}$")
OFFICIAL_SOURCE_WHITELIST = {"official"}
ALLOWED_QUESTION_SOURCES = {"official", "ai_generated"}
# 經 Plan 11-07 Pilot（30 題跨五科實測可疑率 16.67%）校準定版為 0.25
MAX_SUSPICIOUS_RATE = 0.25
EXTERNAL_IMAGE_LINK_RE = re.compile(
    r"!\[[^\]]*\]\(\s*https?://|<img\b[^>]*src\s*=\s*['\"]?https?://",
    re.IGNORECASE,
)
BLUEPRINT_FILE_RE = re.compile(r"^data/blueprints/([a-z0-9\-]+)/(\d{3})\.json$")
BLUEPRINT_QUESTION_TYPES = {
    "single_choice",
    "multiple_choice",
    "fill_blank",
    "reorder",
    "translate",
    "writing",
}
WRITING_ESSAY_HARD_MAX_CHARS = 2000


def load_json(path: Path) -> Any:
    return json.loads(path.read_text(encoding="utf-8"))


def validate_safe_path(rel_path: str, errors: list[str], context: str) -> None:
    if (
        not rel_path
        or rel_path.startswith("/")
        or "\\" in rel_path
        or ".." in rel_path
        or not SAFE_REL_PATH_RE.match(rel_path)
    ):
        errors.append(f"[{context}] 非法相對路徑：{rel_path}")


def check_no_double_dollar(value: Any, field_path: str, errors: list[str]) -> None:
    if isinstance(value, str):
        if "$$" in value:
            errors.append(f"[{field_path}] 不可包含 $$ 定界符，請改用 \\(...\\)")
    elif isinstance(value, list):
        for idx, item in enumerate(value):
            check_no_double_dollar(item, f"{field_path}[{idx}]", errors)
    elif isinstance(value, dict):
        for k, v in value.items():
            check_no_double_dollar(v, f"{field_path}.{k}", errors)


def validate_image_ref(
    img: dict[str, Any],
    repo_root: Path,
    context: str,
    errors: list[str],
    *,
    max_bytes: int | None = None,
    require_webp_format: bool = False,
) -> None:
    rel_path = img.get("path", "")
    validate_safe_path(rel_path, errors, context)
    if not rel_path.endswith(".webp"):
        errors.append(f"[{context}] 圖片路徑必須為 .webp：{rel_path}")
        return

    role = img.get("role")
    if role == "option" and img.get("optionKey") not in EXPECTED_OPTION_ORDER:
        errors.append(f"[{context}] role=option 必須指定合法 optionKey (A/B/C/D)")

    disk_path = (repo_root / rel_path).resolve()
    if repo_root.resolve() not in disk_path.parents or not disk_path.is_file():
        errors.append(f"[{context}] 圖片檔案不存在：{rel_path}")
        return

    raw = disk_path.read_bytes()
    if max_bytes is not None and len(raw) > max_bytes:
        errors.append(
            f"[{context}] 圖片檔案超過上限 {max_bytes} bytes：{rel_path} ({len(raw)} bytes)"
        )
    if "bytes" in img and img.get("bytes") != len(raw):
        errors.append(
            f"[{context}] 圖片 bytes 不符：{rel_path} (declared={img.get('bytes')}, actual={len(raw)})"
        )
    actual_sha = hashlib.sha256(raw).hexdigest()
    expected_sha = img.get("sha256", "")
    if not SHA256_RE.match(expected_sha) or actual_sha != expected_sha:
        errors.append(
            f"[{context}] 圖片 SHA-256 不符：{rel_path} (expected={expected_sha}, actual={actual_sha})"
        )

    try:
        with Image.open(disk_path) as im:
            actual_w, actual_h = im.size
            actual_format = im.format
    except Exception as exc:
        errors.append(f"[{context}] 無法開啟圖片 {rel_path}：{exc}")
        return

    if require_webp_format and actual_format != "WEBP":
        errors.append(
            f"[{context}] 圖片實際格式非 WEBP：{rel_path} (actual={actual_format})"
        )
    if actual_w != img.get("width") or actual_h != img.get("height"):
        errors.append(
            f"[{context}] 圖片尺寸不符：{rel_path} "
            f"(declared={img.get('width')}x{img.get('height')}, actual={actual_w}x{actual_h})"
        )


def validate_manifest_and_files(
    repo_root: Path,
    manifest_schema: dict[str, Any],
    known_subjects: set[str],
    *,
    strict: bool,
    errors: list[str],
) -> dict[str, Any] | None:
    manifest_path = repo_root / "manifest.json"
    if not manifest_path.exists():
        if strict:
            errors.append("[manifest.json] 缺少根目錄 manifest.json")
        return None

    manifest = load_json(manifest_path)
    validator = jsonschema.Draft7Validator(manifest_schema)
    for err in sorted(validator.iter_errors(manifest), key=lambda e: list(e.path)):
        errors.append(f"[manifest.json] Schema 錯誤 ({'/'.join(map(str, err.path))}): {err.message}")

    seen_slugs: set[str] = set()
    for subj in manifest.get("subjects", []):
        slug = subj.get("slug")
        if known_subjects and slug not in known_subjects:
            errors.append(f"[manifest.json] 科目 {slug} 未登錄於 data/subjects.json")
        if slug in seen_slugs:
            errors.append(f"[manifest.json] 重複科目代碼：{slug}")
        seen_slugs.add(slug)

    files_map: dict[str, Any] = manifest.get("files", {})
    if "data/subjects.json" not in files_map:
        errors.append("[manifest.json] files 缺少必要項目 data/subjects.json")

    for rel_path, entry in files_map.items():
        validate_safe_path(rel_path, errors, f"manifest.files[{rel_path}]")
        if any(rel_path == d or rel_path.startswith(d + "/") for d in CI_ONLY_DIRS):
            errors.append(
                f"[manifest.files[{rel_path}]] CI-only 目錄不可收錄於 manifest.json"
            )
        entry_subject = entry.get("subject")
        if entry_subject is not None and known_subjects and entry_subject not in known_subjects:
            errors.append(
                f"[manifest.files[{rel_path}]] 科目 {entry_subject} 未登錄於 data/subjects.json"
            )
        kind = entry.get("kind")
        if kind == "image":
            if not rel_path.endswith(".webp"):
                errors.append(f"[manifest.files[{rel_path}]] image 類型必須為 .webp")
        elif kind == "manual":
            if rel_path != MANUAL_INDEX_PATH and not MANUAL_CHAPTER_RE.match(rel_path):
                errors.append(
                    f"[manifest.files[{rel_path}]] manual 類型僅允許 {MANUAL_INDEX_PATH} 或 data/manual/[a-z0-9\\-]+.md"
                )
        elif rel_path.endswith(".md"):
            errors.append(
                f"[manifest.files[{rel_path}]] .md 檔案僅允許位於 data/manual/ 且 kind 為 manual"
            )
        elif not rel_path.endswith(".json"):
            errors.append(f"[manifest.files[{rel_path}]] {kind} 類型必須為 .json")

        if kind == "blueprint":
            if not BLUEPRINT_FILE_RE.match(rel_path):
                errors.append(
                    f"[manifest.files[{rel_path}]] blueprint 路徑必須符合 data/blueprints/{{subject}}/{{year}}.json"
                )
            if not entry.get("subject") or not isinstance(entry.get("year"), int):
                errors.append(
                    f"[manifest.files[{rel_path}]] blueprint 項目必須包含 subject 與整數 year"
                )
        disk_path = (repo_root / rel_path).resolve()
        if repo_root.resolve() not in disk_path.parents or not disk_path.is_file():
            errors.append(f"[manifest.files[{rel_path}]] 宣告檔案不存在於磁碟")
            continue

        raw = disk_path.read_bytes()
        max_bytes = MAX_IMAGE_BYTES if kind == "image" else MAX_JSON_BYTES
        if len(raw) <= 0 or len(raw) > max_bytes:
            errors.append(f"[manifest.files[{rel_path}]] 檔案大小超出限制：{len(raw)} bytes")
        if len(raw) != entry.get("bytes"):
            errors.append(
                f"[manifest.files[{rel_path}]] bytes 不符 (manifest={entry.get('bytes')}, actual={len(raw)})"
            )
        actual_sha = hashlib.sha256(raw).hexdigest()
        if actual_sha != entry.get("sha256"):
            errors.append(
                f"[manifest.files[{rel_path}]] sha256 不符 (manifest={entry.get('sha256')}, actual={actual_sha})"
            )

    if strict:
        min_app_ver = manifest.get("minAppSchemaVersion", 0)
        has_manual_in_manifest = any(
            isinstance(v, dict) and v.get("kind") == "manual"
            for v in files_map.values()
        )
        disk_files: set[str] = set()
        for folder in ("data", "assets"):
            base = repo_root / folder
            if base.exists():
                for p in base.rglob("*"):
                    if p.is_file():
                        rel = p.relative_to(repo_root).as_posix()
                        if (
                            any(rel == d or rel.startswith(d + "/") for d in CI_ONLY_DIRS)
                            or REFERENCE_PDF_RE.match(rel)
                        ):
                            continue
                        if (
                            isinstance(min_app_ver, int)
                            and min_app_ver < APP_V10_SCHEMA_VERSION
                            and (rel == "data/groups.json" or rel.startswith("data/reference/"))
                        ):
                            continue
                        if not has_manual_in_manifest and rel.startswith("data/manual/"):
                            continue
                        disk_files.add(rel)
        unlisted = sorted(disk_files - set(files_map.keys()))
        for rel in unlisted:
            errors.append(f"[manifest.json] 磁碟存在未收錄於 manifest.files 之檔案：{rel}")

    return manifest


def validate_manual_index(
    repo_root: Path,
    manifest_files: dict[str, Any],
    errors: list[str],
) -> None:
    has_manual_in_manifest = any(
        isinstance(v, dict) and v.get("kind") == "manual"
        for v in manifest_files.values()
    )
    index_path = repo_root / MANUAL_INDEX_PATH
    if not index_path.exists():
        if has_manual_in_manifest:
            errors.append(f"[{MANUAL_INDEX_PATH}] manifest 已收錄 manual 條目但缺少索引檔")
        return
    if has_manual_in_manifest and MANUAL_INDEX_PATH not in manifest_files:
        errors.append(f"[{MANUAL_INDEX_PATH}] manifest.files 缺少 {MANUAL_INDEX_PATH}")

    try:
        doc = load_json(index_path)
    except (OSError, UnicodeDecodeError, json.JSONDecodeError) as exc:
        errors.append(f"[{MANUAL_INDEX_PATH}] 無法解析 JSON：{exc}")
        return

    if not isinstance(doc, dict):
        errors.append(f"[{MANUAL_INDEX_PATH}] 根節點必須為物件")
        return

    schema_version = doc.get("schemaVersion")
    if type(schema_version) is not int or schema_version != 1:
        errors.append(f"[{MANUAL_INDEX_PATH}] 不支援的 schemaVersion：{schema_version!r}")

    chapters = doc.get("chapters")
    if not isinstance(chapters, list) or len(chapters) == 0:
        errors.append(f"[{MANUAL_INDEX_PATH}] chapters 必須為非空陣列")
        return

    resolved_root = repo_root.resolve()
    seen_ids: set[str] = set()
    seen_orders: set[int] = set()
    seen_files: set[str] = set()

    for idx, chapter in enumerate(chapters):
        ctx = f"{MANUAL_INDEX_PATH}.chapters[{idx}]"
        if not isinstance(chapter, dict):
            errors.append(f"[{ctx}] 章節項目必須為物件")
            continue

        chapter_id = chapter.get("id")
        if not isinstance(chapter_id, str) or not MANUAL_ID_RE.match(chapter_id):
            errors.append(f"[{ctx}] 不合法的 id：{chapter_id!r}")
        elif chapter_id in seen_ids:
            errors.append(f"[{ctx}] 重複的 id：{chapter_id}")
        else:
            seen_ids.add(chapter_id)

        title_zh = chapter.get("titleZh")
        if not isinstance(title_zh, str) or not title_zh.strip():
            errors.append(f"[{ctx}] 缺少非空字串欄位 titleZh")

        order = chapter.get("order")
        if type(order) is not int or order < 1:
            errors.append(f"[{ctx}] order 必須為正整數：{order!r}")
        elif order in seen_orders:
            errors.append(f"[{ctx}] 重複的 order：{order}")
        else:
            seen_orders.add(order)

        if "targetRoute" not in chapter:
            errors.append(f"[{ctx}] 缺少必填欄位 targetRoute（可為 null）")
        else:
            target_route = chapter.get("targetRoute")
            if target_route is not None and (
                not isinstance(target_route, str) or not target_route.strip()
            ):
                errors.append(f"[{ctx}] targetRoute 必須為 null 或非空字串：{target_route!r}")

        file_name = chapter.get("file")
        if (
            not isinstance(file_name, str)
            or "/" in file_name
            or "\\" in file_name
            or ".." in file_name
            or not MANUAL_FILENAME_RE.match(file_name)
        ):
            errors.append(f"[{ctx}] file 必須為符合 ^[a-z0-9\\-]+\\.md$ 的純檔名：{file_name!r}")
            continue
        if file_name in seen_files:
            errors.append(f"[{ctx}] 重複的 file：{file_name}")
        else:
            seen_files.add(file_name)

        rel_file = f"data/manual/{file_name}"
        if has_manual_in_manifest and rel_file not in manifest_files:
            errors.append(f"[{ctx}] 章節檔未被 manifest.files 收錄：{rel_file}")

        disk_path = (repo_root / rel_file).resolve()
        if resolved_root not in disk_path.parents or not disk_path.is_file():
            errors.append(f"[{ctx}] 章節檔不存在於磁碟：{rel_file}")
            continue

        try:
            content = disk_path.read_text(encoding="utf-8")
        except (OSError, UnicodeDecodeError) as exc:
            errors.append(f"[{ctx}] 無法以 UTF-8 讀取 {rel_file}：{exc}")
            continue

        if "$$" in content:
            errors.append(f"[{ctx}] {rel_file} 不可包含 $$ 定界符")
        if EXTERNAL_IMAGE_LINK_RE.search(content):
            errors.append(f"[{ctx}] {rel_file} 不可包含外部圖片連結")
        if ROUTE_SCHEME_RE.search(content):
            errors.append(f"[{ctx}] {rel_file} 不可包含 route:// 連結")


def validate_subjects_file(
    repo_root: Path, *, strict: bool, errors: list[str]
) -> set[str]:
    subjects_path = repo_root / "data" / "subjects.json"
    if not subjects_path.exists():
        if strict:
            errors.append("[data/subjects.json] 缺少必要索引 data/subjects.json")
        return set()

    doc = load_json(subjects_path)
    if doc.get("schemaVersion") != 1:
        errors.append(f"[data/subjects.json] 不支援的 schemaVersion：{doc.get('schemaVersion')}")
    subjects = doc.get("subjects")
    if not isinstance(subjects, list) or len(subjects) == 0:
        errors.append("[data/subjects.json] subjects 不可為空")
        return set()

    seen: set[str] = set()
    for idx, subj in enumerate(subjects):
        slug = subj.get("slug")
        if not isinstance(slug, str) or not SUBJECT_SLUG_RE.match(slug):
            errors.append(f"[data/subjects.json] subjects[{idx}] 不合法科目代碼：{slug}")
        elif slug in seen:
            errors.append(f"[data/subjects.json] 重複科目代碼：{slug}")
        else:
            seen.add(slug)
        for req_key in ("nameZh", "shortNameZh", "tcteCode"):
            val = subj.get(req_key, "")
            if not isinstance(val, str) or not val.strip():
                errors.append(f"[data/subjects.json] {slug} 缺少非空欄位 {req_key}")
        if "kind" in subj:
            kind = subj.get("kind")
            if not isinstance(kind, str) or kind not in ALLOWED_SUBJECT_KINDS:
                errors.append(
                    f"[data/subjects.json] {slug} 不合法的 kind：{kind!r}（須為 {'/'.join(sorted(ALLOWED_SUBJECT_KINDS))}）"
                )
    return seen


def load_subjects_by_slug(repo_root: Path) -> dict[str, dict[str, Any]]:
    subjects_path = repo_root / "data" / "subjects.json"
    if not subjects_path.exists():
        return {}
    doc = load_json(subjects_path)
    result: dict[str, dict[str, Any]] = {}
    for subj in doc.get("subjects", []):
        slug = subj.get("slug")
        if isinstance(slug, str) and slug:
            result[slug] = subj
    return result


def validate_groups(
    repo_root: Path,
    subjects_by_slug: dict[str, dict[str, Any]],
    errors: list[str],
    *,
    groups_schema: dict[str, Any] | None = None,
) -> dict[str, Any] | None:
    groups_path = repo_root / "data" / "groups.json"
    if not groups_path.exists():
        return None

    doc = load_json(groups_path)
    if groups_schema is None:
        schema_path = Path(__file__).resolve().parent / "schemas" / "groups.schema.json"
        groups_schema = load_json(schema_path)

    validator = jsonschema.Draft7Validator(groups_schema)
    for err in sorted(validator.iter_errors(doc), key=lambda e: list(e.path)):
        errors.append(f"[data/groups.json] Schema 錯誤 ({'/'.join(map(str, err.path))}): {err.message}")

    if not isinstance(doc, dict):
        return None
    if doc.get("schemaVersion") != 1:
        errors.append(f"[data/groups.json] 不支援的 schemaVersion：{doc.get('schemaVersion')}")

    groups = doc.get("groups")
    if not isinstance(groups, list):
        return doc

    seen_slugs: set[str] = set()
    seen_codes: set[str] = set()
    for idx, grp in enumerate(groups):
        if not isinstance(grp, dict):
            continue
        slug = grp.get("slug")
        ctx = f"data/groups.json#groups[{idx}]({slug})"
        if isinstance(slug, str) and slug:
            if slug in seen_slugs:
                errors.append(f"[{ctx}] 重複群類 slug：{slug}")
            seen_slugs.add(slug)

        tcte_code = grp.get("tcteCode")
        if not isinstance(tcte_code, str) or not GROUP_TCTE_CODE_RE.match(tcte_code):
            errors.append(f"[{ctx}] 非法 tcteCode 格式（須為兩位數字）：{tcte_code!r}")
        elif tcte_code in seen_codes:
            errors.append(f"[{ctx}] 重複 tcteCode：{tcte_code}")
        else:
            seen_codes.add(tcte_code)

        status = grp.get("status")
        if status not in ALLOWED_GROUP_STATUSES:
            errors.append(f"[{ctx}] 不合法的 status：{status!r}")

        gen = grp.get("curriculumGeneration")
        if gen not in ALLOWED_CURRICULUM_GENERATIONS:
            errors.append(f"[{ctx}] 不合法的 curriculumGeneration：{gen!r}")

        subject_slugs = grp.get("subjectSlugs")
        if isinstance(subject_slugs, list):
            for s_slug in subject_slugs:
                if s_slug not in subjects_by_slug:
                    errors.append(f"[{ctx}] subjectSlugs 引用未註冊科目：{s_slug}")

        if grp.get("isCrossCategory") is True:
            note = grp.get("crossCategoryNote")
            if not isinstance(note, str) or not note.strip():
                errors.append(f"[{ctx}] 跨考群必須提供非空 crossCategoryNote")

        if status == "historical":
            h_note = grp.get("historicalNote")
            if not isinstance(h_note, str) or not h_note.strip():
                errors.append(f"[{ctx}] 歷史群類必須提供非空 historicalNote")

    return doc


def validate_reference(
    repo_root: Path,
    subjects_by_slug: dict[str, dict[str, Any]],
    errors: list[str],
    *,
    reference_schema: dict[str, Any] | None = None,
) -> None:
    ref_root = repo_root / "data" / "reference"
    if not ref_root.exists():
        return

    if reference_schema is None:
        schema_path = Path(__file__).resolve().parent / "schemas" / "reference.schema.json"
        reference_schema = load_json(schema_path)

    validator = jsonschema.Draft7Validator(reference_schema)
    for subj_dir in sorted(p for p in ref_root.iterdir() if p.is_dir()):
        subject = subj_dir.name
        subj_entry = subjects_by_slug.get(subject)
        if subj_entry is None:
            errors.append(f"[data/reference/{subject}] 科目 {subject} 未登錄於 data/subjects.json")
        elif subj_entry.get("kind") != "reference":
            errors.append(
                f"[data/reference/{subject}] 科目 {subject} 在 data/subjects.json 之 kind 必須為 'reference'"
            )

        for path in sorted(subj_dir.rglob("*.json")):
            rel = path.relative_to(repo_root).as_posix()
            if REFERENCE_PDF_RE.match(rel):
                continue
            doc = load_json(path)
            for err in sorted(validator.iter_errors(doc), key=lambda e: list(e.path)):
                errors.append(f"[{rel}] Schema 錯誤 ({'/'.join(map(str, err.path))}): {err.message}")
            if not isinstance(doc, dict):
                continue
            check_no_double_dollar(doc, rel, errors)
            validate_provenance(doc, rel, errors, kinds=frozenset({"reference"}))

            if doc.get("subject") != subject:
                errors.append(
                    f"[{rel}] 目錄科目 {subject} 與內容 subject ({doc.get('subject')}) 不符"
                )

            doc_type = doc.get("docType")
            if doc_type == "index":
                for idx, entry in enumerate(doc.get("entries", []) or []):
                    if not isinstance(entry, dict):
                        continue
                    for key in ("bookletPath", "rubricPath", "galleryPath"):
                        target = entry.get(key)
                        if target is None:
                            continue
                        validate_safe_path(target, errors, f"{rel}#entries[{idx}].{key}")
                        disk_target = (repo_root / target).resolve()
                        if repo_root.resolve() not in disk_target.parents or not disk_target.is_file():
                            errors.append(f"[{rel}#entries[{idx}].{key}] 參照檔案不存在：{target}")
            elif doc_type == "booklet":
                for idx, img in enumerate(doc.get("images", []) or []):
                    if isinstance(img, dict):
                        validate_image_ref(
                            img,
                            repo_root,
                            f"{rel}#images[{idx}]",
                            errors,
                            max_bytes=MAX_REFERENCE_IMAGE_BYTES,
                            require_webp_format=True,
                        )
            elif doc_type == "gallery":
                items = doc.get("items", [])
                if isinstance(items, list):
                    for idx, item in enumerate(items):
                        if not isinstance(item, dict):
                            continue
                        ctx = f"{rel}#items[{idx}]"
                        for req_field in ("sourceLabel", "sourceUrl"):
                            val = item.get(req_field)
                            if not isinstance(val, str) or not val.strip():
                                errors.append(f"[{ctx}] 圖錄項目缺少必填出處欄位 {req_field}")
                        if not isinstance(item.get("year"), int) or isinstance(item.get("year"), bool):
                            errors.append(f"[{ctx}] 圖錄項目缺少整數 year")
                        validate_image_ref(
                            item,
                            repo_root,
                            ctx,
                            errors,
                            max_bytes=MAX_REFERENCE_IMAGE_BYTES,
                            require_webp_format=True,
                        )


def validate_subjects_vs_questions(repo_root: Path, errors: list[str]) -> None:
    """發布對帳閘（UAT G-10-3／T-10-48）：data/subjects.json 宣告的 availableYears／
    questionCount 必須與 data/questions/*/*.json 之活算值逐科一致——宣告值過期即擋
    （修復方式：python tools/build_subjects.py 重生成）。活算口徑與 build_manifest.py
    同源（import build_subjects.compute_subjects_summary），strict 與非 strict 皆檢查。"""
    subjects_path = repo_root / "data" / "subjects.json"
    if not subjects_path.exists():
        return  # 缺失已由 validate_subjects_file 回報，此處無對帳基準
    q_root = repo_root / "data" / "questions"
    if not q_root.exists() or not any(q_root.rglob("*.json")):
        return  # 無題庫可對帳（最小 fixture 布局如 writing-minimal）

    doc = load_json(subjects_path)
    actual = compute_subjects_summary(repo_root)
    for subj in doc.get("subjects", []):
        slug = subj.get("slug")
        derived = actual.get(slug, {"availableYears": [], "questionCount": 0})
        declared_years = sorted(subj.get("availableYears", []) or [])
        if declared_years != derived["availableYears"]:
            errors.append(
                f"[data/subjects.json] {slug} availableYears 宣告 {declared_years} 與實際 "
                f"{derived['availableYears']} 不符（subjects.json 過期——"
                "請執行 python tools/build_subjects.py 重生成）"
            )
        declared_count = subj.get("questionCount")
        if declared_count != derived["questionCount"]:
            errors.append(
                f"[data/subjects.json] {slug} questionCount 宣告 {declared_count} 與實際 "
                f"{derived['questionCount']} 不符（subjects.json 過期——"
                "請執行 python tools/build_subjects.py 重生成）"
            )


def validate_curriculums(
    repo_root: Path,
    curriculum_schema: dict[str, Any],
    known_subjects: set[str],
    errors: list[str],
) -> tuple[
    dict[str, set[str]],
    dict[str, set[str]],
    dict[str, set[str]],
    dict[str, dict[str, Any]],
]:
    chapters_by_subject: dict[str, set[str]] = {}
    kps_by_subject: dict[str, set[str]] = {}
    tcte_codes_by_rel: dict[str, set[str]] = {}
    curriculum_docs: dict[str, dict[str, Any]] = {}
    curr_dir = repo_root / "data" / "curriculum"
    if not curr_dir.exists():
        return chapters_by_subject, kps_by_subject, tcte_codes_by_rel, curriculum_docs

    validator = jsonschema.Draft7Validator(curriculum_schema)
    for path in sorted(curr_dir.glob("*.json")):
        rel = path.relative_to(repo_root).as_posix()
        doc = load_json(path)
        for err in sorted(validator.iter_errors(doc), key=lambda e: list(e.path)):
            errors.append(f"[{rel}] Schema 錯誤 ({'/'.join(map(str, err.path))}): {err.message}")
        check_no_double_dollar(doc, rel, errors)

        subject = doc.get("subject", "")
        if known_subjects and subject not in known_subjects:
            errors.append(f"[{rel}] 科目 {subject} 未登錄於 data/subjects.json")
        if path.stem != subject:
            errors.append(f"[{rel}] 檔名 {path.stem} 與內容 subject ({subject}) 不符")

        ch_ids: set[str] = set()
        kp_ids: set[str] = set()
        curr_codes: set[str] = set()
        for ch in doc.get("chapters", []):
            ch_id = ch.get("id", "")
            if ch_id in ch_ids:
                errors.append(f"[{rel}] 章節 ID 重複：{ch_id}")
            ch_ids.add(ch_id)
            if ch.get("subject", subject) != subject:
                errors.append(f"[{rel}] 章節 {ch_id} 的 subject 與檔案不符")
            for kp in ch.get("knowledgePoints", []):
                kp_id = kp.get("id", "")
                if kp_id in kp_ids:
                    errors.append(f"[{rel}] 知識點 ID 重複：{kp_id}")
                kp_ids.add(kp_id)
                if kp.get("chapterId", ch_id) != ch_id:
                    errors.append(f"[{rel}] 知識點 {kp_id} 的 chapterId 與所屬章節 {ch_id} 不符")
                if kp.get("subject", subject) != subject:
                    errors.append(f"[{rel}] 知識點 {kp_id} 的 subject 與檔案不符")
                curr_codes.update(kp.get("tcteCodes", []) or [])

        chapters_by_subject[subject] = ch_ids
        kps_by_subject[subject] = kp_ids
        tcte_codes_by_rel[rel] = curr_codes
        curriculum_docs[subject] = doc

    return chapters_by_subject, kps_by_subject, tcte_codes_by_rel, curriculum_docs


def verify_tcte_answers(
    doc: dict[str, Any],
    rel: str,
    pdf_cache: Path,
    *,
    require_tcte: bool,
    errors: list[str],
) -> None:
    year = doc.get("year")
    paper_code = doc.get("tctePaperCode")
    if not paper_code:
        if require_tcte:
            errors.append(f"[{rel}] 缺少 tctePaperCode，無法執行標準答案比對")
        return

    standard_pdf = pdf_cache / str(year) / f"{paper_code}-standard.pdf"
    if not standard_pdf.exists():
        if require_tcte:
            errors.append(f"[{rel}] 找不到標準答案 PDF：{standard_pdf}")
        return

    expected_answers = parse_standard_answers(standard_pdf)
    send_credit: set[int] = set()
    confirm_pdf = pdf_cache / str(year) / f"{paper_code}-confirm.pdf"
    if confirm_pdf.exists():
        confirm = parse_confirm_errata(confirm_pdf)
        for q_str, opts in confirm.get("answerOverrides", {}).items():
            expected_answers[int(q_str)] = opts
        # 官方疑義確認「送分」題（公告答案變更為送分，無 A-D 紀錄）——
        # 僅在該題 errataNote 註記齊備時放行 TCTE 對配（D-11 勘誤連動）。
        send_credit = {int(x) for x in confirm.get("sendCreditQuestions", [])}

    for q in doc.get("questions", []):
        if q.get("isDeprecated", False):
            continue
        if q.get("type", "single_choice") != "single_choice":
            # 非選題型別（fill_blank/reorder/translate）無標準答案字母，不入 PDF 對配
            continue
        q_num = q.get("questionNumber")
        q_id = q.get("id")
        if q_num not in expected_answers:
            if q_num in send_credit and q.get("errataNote"):
                continue
            errors.append(f"[{rel}] {q_id} 題號 {q_num} 在標準答案檔 {standard_pdf.name} 中無對應紀錄")
            continue
        allowed = expected_answers[q_num]
        if q.get("answer") not in allowed:
            errors.append(
                f"[{rel}] {q_id} 答案與 TCTE 標準答案不符：JSON={q.get('answer')}, TCTE={allowed}"
            )


def validate_questions(
    repo_root: Path,
    questions_schema: dict[str, Any],
    known_subjects: set[str],
    chapters_by_subject: dict[str, set[str]],
    kps_by_subject: dict[str, set[str]],
    pdf_cache: Path,
    *,
    strict: bool,
    require_tcte: bool,
    errors: list[str],
) -> tuple[dict[str, set[str]], dict[str, dict[str, Any]]]:
    q_root = repo_root / "data" / "questions"
    tcte_codes_by_rel: dict[str, set[str]] = {}
    questions_by_path: dict[str, dict[str, Any]] = {}
    if not q_root.exists():
        return tcte_codes_by_rel, questions_by_path

    validator = jsonschema.Draft7Validator(questions_schema)
    seen_subject_years: dict[tuple[str, int], str] = {}
    for path in sorted(q_root.rglob("*.json")):
        rel = path.relative_to(repo_root).as_posix()
        doc = load_json(path)
        questions_by_path[rel] = doc
        q_codes: set[str] = set()
        for err in sorted(validator.iter_errors(doc), key=lambda e: list(e.path)):
            errors.append(f"[{rel}] Schema 錯誤 ({'/'.join(map(str, err.path))}): {err.message}")
        check_no_double_dollar(doc, rel, errors)

        subject = doc.get("subject", "")
        if Path(rel).parent.name != subject:
            errors.append(
                f"[{rel}] 檔案目錄 {Path(rel).parent.name} 與內容 subject ({subject}) 不符"
            )
        if known_subjects and subject not in known_subjects:
            errors.append(f"[{rel}] 科目 {subject} 未登錄於 data/subjects.json")
        year = doc.get("year")
        known_chapters = chapters_by_subject.get(subject)
        known_kps = kps_by_subject.get(subject)
        if known_chapters is None:
            errors.append(f"[{rel}] 找不到對應科目課綱 data/curriculum/{subject}.json")

        is_ai = doc.get("source") == "ai_generated"
        file_name = Path(rel).name
        if is_ai and not file_name.startswith("ai-"):
            errors.append(f"[{rel}] source == 'ai_generated' 之檔案名稱必須以 ai- 開頭")
        elif not is_ai and file_name.startswith("ai-"):
            errors.append(f"[{rel}] ai-*.json 檔案之 source 必須為 'ai_generated'")

        if is_ai:
            if not isinstance(year, int) or isinstance(year, bool) or year < 900 or year > 999:
                errors.append(f"[{rel}] AI 補充題 year 必須介於 900..999（目前：{year}）")
            if doc.get("groups"):
                errors.append(f"[{rel}] AI 補充題不可包含 groups")
        else:
            if not isinstance(year, int) or isinstance(year, bool) or year < 100 or year > 899:
                errors.append(f"[{rel}] 官方試題 year 必須介於 100..899（目前：{year}）")

        if subject and isinstance(year, int) and not isinstance(year, bool):
            sy_key = (subject, year)
            if sy_key in seen_subject_years:
                errors.append(
                    f"[{rel}] 重複的 (subject, year) 組合 ({subject}, {year})（已存在於 {seen_subject_years[sy_key]}）"
                )
            else:
                seen_subject_years[sy_key] = rel

        group_ids: set[str] = set()
        for grp in doc.get("groups", []):
            gid = grp.get("id", "")
            g_match = GROUP_ID_RE.match(gid)
            if not g_match:
                errors.append(f"[{rel}] 題組 ID 格式不合法：{gid}")
            elif g_match.group(1) != subject or int(g_match.group(2)) != year:
                errors.append(f"[{rel}] 題組 {gid} 與檔案 subject/year 不符")
            if grp.get("subject", subject) != subject or grp.get("year", year) != year:
                errors.append(f"[{rel}] 題組 {gid} 內含 subject/year 與檔案不符")
            if gid in group_ids:
                errors.append(f"[{rel}] 題組 ID 重複：{gid}")
            group_ids.add(gid)
            for img in grp.get("images", []):
                validate_image_ref(img, repo_root, f"{rel}#{gid}", errors)

        schema_version = doc.get("schemaVersion", 1)
        id_re = QUESTION_ID_RE if schema_version == 1 else QUESTION_ID_V2_RE

        seen_qids: set[str] = set()
        seen_ai_qnums: set[int] = set()
        nc_numbers_by_section: dict[int, list[int]] = {}
        group_chapters: dict[str, set[str]] = {}
        for q in doc.get("questions", []):
            qid = q.get("id", "")
            if qid in seen_qids:
                errors.append(f"[{rel}] 題目 ID 重複：{qid}")
            seen_qids.add(qid)

            q_subj = q.get("subject", subject)
            q_yr = q.get("year", year)
            q_num = q.get("questionNumber")

            if is_ai:
                q_match = AI_QUESTION_ID_RE.match(qid)
                if not q_match:
                    errors.append(f"[{rel}] AI 題目 ID 格式不合法：{qid}")
                else:
                    if q_subj != subject or q_yr != year:
                        errors.append(f"[{rel}] 題目 {qid} subject/year 與檔案不符")
                    if q_match.group(1) != q_subj:
                        errors.append(
                            f"[{rel}] AI 題目 ID {qid} 科目與 {q_subj} 不符"
                        )
                    if int(q_match.group(3)) < 1:
                        errors.append(f"[{rel}] AI 題目 ID {qid} 序號必須 >= 1")
                if isinstance(q_num, int):
                    if q_num in seen_ai_qnums:
                        errors.append(f"[{rel}] AI 題檔 questionNumber 重複：{q_num}")
                    seen_ai_qnums.add(q_num)
                if q.get("groupId") is not None or q.get("groupOrder") is not None:
                    errors.append(f"[{rel}] AI 題目 {qid} 禁止包含 groupId/groupOrder")
                if q.get("type", "single_choice") != "single_choice":
                    errors.append(f"[{rel}] AI 題目 {qid} 僅允許 single_choice 題型")
                if q.get("images"):
                    errors.append(f"[{rel}] AI 題目 {qid} 禁止包含 images")
            else:
                q_match = id_re.match(qid)
                if not q_match:
                    errors.append(f"[{rel}] 題目 ID 格式不合法：{qid}")
                else:
                    if q_subj != subject or q_yr != year:
                        errors.append(f"[{rel}] 題目 {qid} subject/year 與檔案不符")

                    if schema_version == 1:
                        id_number_ok = int(q_match.group(3)) == q_num
                        sub_suffix = q_match.group(4)
                    else:
                        nc_form = q_match.group(3)
                        nc_section = int(q_match.group(4)) if nc_form else None
                        id_number_ok = int(q_match.group(5)) == q_num
                        sub_suffix = q_match.group(6)
                        if nc_form:
                            section_number = q.get("sectionNumber")
                            if section_number is None or nc_section != section_number:
                                errors.append(
                                    f"[{rel}] 題目 {qid} nc 大題號與 sectionNumber 不一致"
                                )
                            else:
                                nc_numbers_by_section.setdefault(nc_section, []).append(q_num)

                    if (
                        q_match.group(1) != q_subj
                        or int(q_match.group(2)) != q_yr
                        or not id_number_ok
                    ):
                        errors.append(f"[{rel}] 題目 ID {qid} 與 subject/year/questionNumber 不一致")

                    gid = q.get("groupId")
                    g_order = q.get("groupOrder")
                    if gid is not None:
                        if gid not in group_ids:
                            errors.append(f"[{rel}] 題目 {qid} 引用不存在題組 {gid}")
                        if sub_suffix is None or g_order is None or g_order < 1:
                            errors.append(f"[{rel}] 題組子題 {qid} 必須具備 -s{{n}} 後綴與 groupOrder >= 1")
                    elif sub_suffix is not None:
                        errors.append(f"[{rel}] 非題組單題 {qid} 不可含 -s{{n}} 後綴")

            ch_id = q.get("chapterId", "")
            if known_chapters is not None and ch_id not in known_chapters:
                errors.append(f"[{rel}] 題目 {qid} 引用孤兒 chapterId：{ch_id}")
            q_tags = q.get("topicTags", []) or []
            if known_kps is not None:
                for tag in q_tags:
                    if tag not in known_kps:
                        errors.append(f"[{rel}] 題目 {qid} 引用孤兒 topicTag：{tag}")
            if not q.get("isDeprecated", False):
                if ch_id and q_tags and not any(t.startswith(f"{ch_id}:") for t in q_tags):
                    errors.append(f"[{rel}] 題目 {qid} 的 topicTags 未包含所屬章節 {ch_id} 的知識點")
                gid_for_ch = q.get("groupId")
                if gid_for_ch is not None and ch_id:
                    group_chapters.setdefault(gid_for_ch, set()).add(ch_id)
            q_codes.update(q.get("tcteLearningCodes", []) or [])

            q_type = q.get("type", "single_choice")
            options = q.get("options", [])
            if q_type == "single_choice":
                keys = [opt.get("key") for opt in options]
                if keys != EXPECTED_OPTION_ORDER:
                    errors.append(f"[{rel}] 題目 {qid} 選項順序必須為 {EXPECTED_OPTION_ORDER}，目前為 {keys}")
            for opt in options:
                if is_ai and opt.get("images"):
                    errors.append(
                        f"[{rel}] AI 題目 {qid} 選項 {opt.get('key')} 禁止包含 images"
                    )
                for img in opt.get("images", []):
                    validate_image_ref(img, repo_root, f"{rel}#{qid}.option({opt.get('key')})", errors)
            for img in q.get("images", []):
                validate_image_ref(img, repo_root, f"{rel}#{qid}", errors)

        # v2 非選題（D-14）：同一大題內子號須 1-based 連續
        for sec_num, nums in sorted(nc_numbers_by_section.items()):
            if sorted(nums) != list(range(1, len(nums) + 1)):
                errors.append(
                    f"[{rel}] 非選題大題 {sec_num} 子號不連續（須 1-based 連續）：{sorted(nums)}"
                )

        for gid_for_ch, ch_set in sorted(group_chapters.items()):
            if len(ch_set) > 1:
                errors.append(
                    f"[{rel}] 題組 {gid_for_ch} 子題跨越多個 chapterId：{sorted(ch_set)}"
                )

        tcte_codes_by_rel[rel] = q_codes

        if strict and not is_ai:
            verify_tcte_answers(
                doc,
                rel,
                pdf_cache,
                require_tcte=require_tcte,
                errors=errors,
            )

    return tcte_codes_by_rel, questions_by_path


def validate_curriculum_index(
    repo_root: Path,
    index_schema: dict[str, Any],
    known_subjects: set[str],
    errors: list[str],
) -> dict[str, set[str]]:
    """課綱 index（D-05/D-07/D-08）schema 與 code 樣式驗證；回傳 {subject: set(codes)}。"""
    codes_by_subject: dict[str, set[str]] = {}
    index_dir = repo_root / "data" / "curriculum-index"
    if not index_dir.exists():
        return codes_by_subject

    validator = jsonschema.Draft7Validator(index_schema)
    for path in sorted(index_dir.glob("*.json")):
        rel = path.relative_to(repo_root).as_posix()
        doc = load_json(path)
        for err in sorted(validator.iter_errors(doc), key=lambda e: list(e.path)):
            errors.append(f"[{rel}] Schema 錯誤 ({'/'.join(map(str, err.path))}): {err.message}")

        subject = doc.get("subject", "")
        if known_subjects and subject not in known_subjects:
            errors.append(f"[{rel}] 科目 {subject} 未登錄於 data/subjects.json")
        if path.stem != subject:
            errors.append(f"[{rel}] 檔名 {path.stem} 與內容 subject ({subject}) 不符")

        codes: set[str] = set()
        for entry in doc.get("entries", []):
            code = entry.get("code", "")
            if code in codes:
                errors.append(f"[{rel}] 課綱 index code 重複：{code}")
                continue
            codes.add(code)
            if not (SUBJECT_SLUG_RE.match(code) or PROFESSIONAL_TCTE_CODE_RE.match(code)):
                errors.append(f"[{rel}] 課綱 index code 樣式不合法：{code}")

        codes_by_subject[subject] = codes

    return codes_by_subject


def check_index_referential_integrity(
    codes_by_subject: dict[str, set[str]],
    curriculum_codes_by_rel: dict[str, set[str]],
    question_codes_by_rel: dict[str, set[str]],
    errors: list[str],
) -> None:
    """Gate1（D-03）：curriculum KP.tcteCodes 與 questions.tcteLearningCodes 中任何 code
    不在該科課綱 index codes 集合即硬擋（未知課綱 code）。coverage 缺口不在此列。"""
    subject_by_rel: dict[str, str] = {}
    for rel in sorted(curriculum_codes_by_rel):
        subject_by_rel[rel] = Path(rel).stem
    for rel in sorted(question_codes_by_rel):
        subject_by_rel[rel] = Path(rel).parent.name

    for rel, codes in sorted(
        {**curriculum_codes_by_rel, **question_codes_by_rel}.items()
    ):
        if not codes:
            continue
        subject = subject_by_rel.get(rel, "")
        known = codes_by_subject.get(subject)
        if known is None:
            errors.append(
                f"[{rel}] 缺少課綱 index 檔 data/curriculum-index/{subject}.json，"
                "無法驗證課綱 code 參照"
            )
            continue
        for code in sorted(codes - known):
            errors.append(f"[{rel}] 未知課綱 code：{code}")


def validate_provenance(
    doc: dict[str, Any],
    rel: str,
    errors: list[str],
    *,
    kinds: frozenset[str] = frozenset(),
) -> None:
    """Gate3（D-35/D-36/D-19）：內容檔 provenance 存在＋非空；official 驗 tcte.edu.tw
    官方樣式＋ISO 日期，ai_generated 走 AI provenance 專軌（model/specVersion/pipelineVersion/
    curriculumIndexVersion/retrievedAt）。"""
    provenance = doc.get("provenance")
    if not isinstance(provenance, dict):
        errors.append(f"[{rel}] 缺少 provenance（D-35 mandatory）")
        return

    if "questions" in kinds:
        source = doc.get("source")
        if source is not None and source not in ALLOWED_QUESTION_SOURCES:
            errors.append(
                f"[{rel}] paper 級 source 非白名單值（{'/'.join(sorted(ALLOWED_QUESTION_SOURCES))}）：{source}"
            )
        if source == "ai_generated":
            source_url = provenance.get("sourceUrl")
            if not isinstance(source_url, str) or not source_url.strip():
                errors.append(f"[{rel}] provenance.sourceUrl 缺失或空白")
            retrieved_at = provenance.get("retrievedAt")
            if not isinstance(retrieved_at, str) or not ISO_DATE_RE.match(retrieved_at or ""):
                errors.append(
                    f"[{rel}] provenance.retrievedAt 須為 ISO 日期（YYYY-MM-DD）：{retrieved_at}"
                )
            for field in (
                "model",
                "specVersion",
                "pipelineVersion",
                "curriculumIndexVersion",
            ):
                val = provenance.get(field)
                if not isinstance(val, str) or not val.strip():
                    errors.append(f"[{rel}] AI provenance.{field} 缺失或空白")
            return

    source_url = provenance.get("sourceUrl")
    if not isinstance(source_url, str) or not source_url.strip():
        errors.append(f"[{rel}] provenance.sourceUrl 缺失或空白")
    elif not OFFICIAL_SOURCE_URL_RE.match(source_url):
        errors.append(
            f"[{rel}] provenance.sourceUrl 非官方來源樣式（須為 tcte.edu.tw 網域）：{source_url}"
        )

    retrieved_at = provenance.get("retrievedAt")
    if not isinstance(retrieved_at, str) or not ISO_DATE_RE.match(retrieved_at or ""):
        errors.append(
            f"[{rel}] provenance.retrievedAt 須為 ISO 日期（YYYY-MM-DD）：{retrieved_at}"
        )


def load_writing_docs(repo_root: Path) -> dict[str, dict[str, Any]]:
    """{rel_path: doc}：data/writing/*.json 全載入（寫作題庫驗證用）。"""
    docs: dict[str, dict[str, Any]] = {}
    writing_root = repo_root / "data" / "writing"
    if not writing_root.exists():
        return docs
    for path in sorted(writing_root.glob("*.json")):
        rel = path.relative_to(repo_root).as_posix()
        docs[rel] = load_json(path)
    return docs


# 寫作題庫（QBANK-10，D-17～D-23/D-34）：
# topic kind 與 paper 級 source 白名單（schema enum 之外的雙保險）；
# exemplar 版權聲明逐字文本（T-10-12，schema const 之外的攔截面）。
WRITING_TOPIC_KINDS = {"guided", "info_integration"}
WRITING_ALLOWED_SOURCES = {"official"}
WRITING_COPYRIGHT_NOTE = "版權歸原作者／TCTE，僅供個人備考參考"


def validate_writing_topics(
    repo_root: Path,
    writing_schema: dict[str, Any],
    codes_by_subject: dict[str, set[str]],
    errors: list[str],
) -> None:
    """寫作題庫驗證（D-17～D-23/D-34/T-10-12）：Draft7 schema、$$ 禁令、
    provenance（Gate3 樣式）、kind／source 值驗證、tcteCodes 對該科課綱 index
    codes 的 referential integrity（Gate1 擴及 writing，D-34 留空合法）、
    exemplars[].fullTextMd 非空且 provenance.copyrightNote 存在且逐字。"""
    for rel, doc in sorted(load_writing_docs(repo_root).items()):
        validator = jsonschema.Draft7Validator(writing_schema)
        for err in sorted(validator.iter_errors(doc), key=lambda e: list(e.path)):
            errors.append(f"[{rel}] Schema 錯誤 ({'/'.join(map(str, err.path))}): {err.message}")
        check_no_double_dollar(doc, rel, errors)
        validate_provenance(doc, rel, errors)

        subject = doc.get("subject", "")
        stem = Path(rel).stem
        if stem != subject:
            errors.append(f"[{rel}] 檔名 {stem} 與內容 subject ({subject}) 不符")
        known_codes = codes_by_subject.get(subject)

        topics = doc.get("topics", [])
        for idx, topic in enumerate(topics):
            ctx = f"{rel}#topics[{idx}]"
            kind = topic.get("kind")
            if kind not in WRITING_TOPIC_KINDS:
                errors.append(
                    f"[{ctx}] writing topic kind 不合法"
                    f"（須為 {'/'.join(sorted(WRITING_TOPIC_KINDS))}）：{kind}"
                )
            source = topic.get("source")
            if source is not None and source not in WRITING_ALLOWED_SOURCES:
                errors.append(
                    f"[{ctx}] writing topic source 非官方白名單值"
                    f"（{'/'.join(sorted(WRITING_ALLOWED_SOURCES))}）：{source}"
                )

            codes = topic.get("tcteCodes", []) or []
            if codes:
                if known_codes is None:
                    errors.append(
                        f"[{ctx}] 缺少課綱 index 檔 data/curriculum-index/{subject}.json，"
                        "無法驗證 writing tcteCodes 參照"
                    )
                else:
                    for code in sorted(set(codes) - known_codes):
                        errors.append(f"[{ctx}] 未知課綱 code：{code}")

            payload = topic.get("payload")
            if not isinstance(payload, dict):
                continue  # schema 已報缺 payload 錯誤
            prompt_md = payload.get("promptMd")
            if not isinstance(prompt_md, str) or not prompt_md.strip():
                errors.append(f"[{ctx}] writing topic 缺少非空 payload.promptMd")

            exemplars = payload.get("exemplars", []) or []
            for ex_idx, exemplar in enumerate(exemplars):
                ex_ctx = f"{ctx}.exemplars[{ex_idx}]"
                full_text = exemplar.get("fullTextMd")
                if not isinstance(full_text, str) or not full_text.strip():
                    errors.append(f"[{ex_ctx}] exemplar fullTextMd 不可為空")
                prov = exemplar.get("provenance")
                copyright_note = prov.get("copyrightNote") if isinstance(prov, dict) else None
                if not isinstance(copyright_note, str) or not copyright_note.strip():
                    errors.append(
                        f"[{ex_ctx}] exemplar 缺少 provenance.copyrightNote"
                        f"（D-17/D-21 版權聲明 mandatory）"
                    )
                elif copyright_note != WRITING_COPYRIGHT_NOTE:
                    errors.append(
                        f"[{ex_ctx}] exemplar copyrightNote 須為逐字官方聲明："
                        f"「{WRITING_COPYRIGHT_NOTE}」"
                    )


def load_answer_key_docs(repo_root: Path) -> dict[str, dict[str, Any]]:
    """{rel_path: doc}：data/answer-keys/**/*.json 全載入（Gate2／coverage 用）。"""
    docs: dict[str, dict[str, Any]] = {}
    keys_root = repo_root / "data" / "answer-keys"
    if not keys_root.exists():
        return docs
    for path in sorted(keys_root.rglob("*.json")):
        rel = path.relative_to(repo_root).as_posix()
        try:
            docs[rel] = load_json(path)
        except (OSError, json.JSONDecodeError) as exc:
            errors_skip = f"[{rel}] 無法解析答案鍵檔：{exc}"
            docs[rel] = {"__load_error__": errors_skip}
    return docs


def validate_answer_keys(
    repo_root: Path,
    key_schema: dict[str, Any],
    questions_by_path: dict[str, dict[str, Any]],
    errors: list[str],
) -> None:
    """Gate2（D-11）：data/answer-keys/{subject}/{year}.json 與該卷 single_choice 題號
    精確對配——鍵號集合相等、無孤兒鍵、questions.answer ∈ answers[n]（允許多可接受
    答案陣列）；questions 檔存在但鍵檔缺席亦報錯。"""
    keys_root = repo_root / "data" / "answer-keys"
    key_docs = load_answer_key_docs(repo_root)
    validator = jsonschema.Draft7Validator(key_schema)

    keyed_paper_rels: set[str] = set()
    for rel, doc in sorted(key_docs.items()):
        if "__load_error__" in doc:
            errors.append(doc["__load_error__"])
            continue
        keyed_paper_rels.add(rel)
        for err in sorted(validator.iter_errors(doc), key=lambda e: list(e.path)):
            errors.append(f"[{rel}] Schema 錯誤 ({'/'.join(map(str, err.path))}): {err.message}")

        subject = doc.get("subject", "")
        year = doc.get("year")
        expected_rel = f"data/questions/{subject}/{year}.json"
        qdoc = questions_by_path.get(expected_rel)
        if qdoc is None:
            errors.append(f"[{rel}] 找不到對應試題檔 {expected_rel}")
            continue
        if rel != f"data/answer-keys/{subject}/{year}.json":
            errors.append(
                f"[{rel}] 檔案路徑與內容 subject/year ({subject}/{year}) 不符"
            )

        answers: dict[str, Any] = doc.get("answers", {})
        key_numbers = set()
        for k in answers:
            try:
                key_numbers.add(int(k))
            except (TypeError, ValueError):
                continue

        sc_numbers = {
            q.get("questionNumber")
            for q in qdoc.get("questions", [])
            if q.get("type") == "single_choice" and not q.get("isDeprecated", False)
        }
        sc_numbers.discard(None)

        missing = sorted(sc_numbers - key_numbers)
        if missing:
            errors.append(
                f"[{rel}] 題號在鍵檔無對應（鍵數不符）：{missing}"
            )
        orphans = sorted(key_numbers - sc_numbers)
        if orphans:
            errors.append(f"[{rel}] 鍵檔含孤兒題號（試題無此題）：{orphans}")

        q_answers = {
            q.get("questionNumber"): q.get("answer")
            for q in qdoc.get("questions", [])
            if q.get("type") == "single_choice"
        }
        for num in sorted(key_numbers & sc_numbers):
            expected = q_answers.get(num)
            allowed = answers.get(str(num))
            if isinstance(allowed, str):
                allowed_list = [allowed]
            elif isinstance(allowed, list):
                allowed_list = allowed
            else:
                allowed_list = []
            if expected not in allowed_list:
                errors.append(
                    f"[{rel}] 題號 {num} 答案與鍵檔不符：questions={expected}, key={allowed_list}"
                )

    # 反向（D-11 缺席面）：questions 檔存在且含 single_choice 題，但鍵檔缺席
    for q_rel, qdoc in sorted(questions_by_path.items()):
        if qdoc.get("source") == "ai_generated":
            continue
        subject = qdoc.get("subject", "")
        year = qdoc.get("year")
        key_rel = f"data/answer-keys/{subject}/{year}.json"
        if key_rel in keyed_paper_rels:
            continue
        has_choice = any(
            q.get("type") == "single_choice" and not q.get("isDeprecated", False)
            for q in qdoc.get("questions", [])
        )
        if has_choice:
            errors.append(
                f"[{q_rel}] 試題檔含 single_choice 題但缺少答案鍵檔 {key_rel}"
            )


def validate_blueprints(
    repo_root: Path,
    known_subjects: set[str],
    questions_by_path: dict[str, dict[str, Any]],
    errors: list[str],
) -> None:
    bp_root = repo_root / "data" / "blueprints"
    if not bp_root.exists():
        return

    question_ids_by_sy: dict[tuple[str, int], set[str]] = {}
    for qdoc in questions_by_path.values():
        if qdoc.get("source") == "ai_generated":
            continue
        subj = qdoc.get("subject")
        yr = qdoc.get("year")
        if isinstance(subj, str) and isinstance(yr, int):
            qids = question_ids_by_sy.setdefault((subj, yr), set())
            for q in qdoc.get("questions", []):
                if not q.get("isDeprecated", False) and q.get("id"):
                    qids.add(q["id"])

    writing_ids_by_subject: dict[str, set[str]] = {}
    for wdoc in load_writing_docs(repo_root).values():
        subj = wdoc.get("subject")
        if isinstance(subj, str):
            tids = writing_ids_by_subject.setdefault(subj, set())
            for t in wdoc.get("topics", []):
                if t.get("id"):
                    tids.add(t["id"])

    seen_sy: dict[tuple[str, int], str] = {}
    for path in sorted(bp_root.rglob("*.json")):
        rel = path.relative_to(repo_root).as_posix()
        m = BLUEPRINT_FILE_RE.match(rel)
        if not m:
            errors.append(f"[{rel}] 藍圖路徑必須符合 data/blueprints/{{subject}}/{{year}}.json")
            continue
        path_subject = m.group(1)
        path_year = int(m.group(2))
        doc = load_json(path)
        if not isinstance(doc, dict):
            errors.append(f"[{rel}] 藍圖根節點必須為 JSON 物件")
            continue
        if doc.get("schemaVersion") != 1:
            errors.append(f"[{rel}] 不支援的 schemaVersion：{doc.get('schemaVersion')}")
        subject = doc.get("subject")
        year = doc.get("year")
        if not isinstance(subject, str) or not SUBJECT_SLUG_RE.match(subject):
            errors.append(f"[{rel}] 缺少合法 subject：{subject}")
        elif subject != path_subject:
            errors.append(f"[{rel}] subject ({subject}) 與路徑 ({path_subject}) 不符")
        elif known_subjects and subject not in known_subjects:
            errors.append(f"[{rel}] 科目 {subject} 未登錄於 data/subjects.json")
        if not isinstance(year, int) or isinstance(year, bool) or year < 100 or year > 999:
            errors.append(f"[{rel}] 缺少合法整數 year：{year}")
        elif year != path_year:
            errors.append(f"[{rel}] year ({year}) 與路徑 ({path_year}) 不符")

        if isinstance(subject, str) and isinstance(year, int) and not isinstance(year, bool):
            sy = (subject, year)
            if sy in seen_sy:
                errors.append(f"[{rel}] 重複藍圖 (subject, year) {sy}（已存在於 {seen_sy[sy]}）")
            else:
                seen_sy[sy] = rel

        for req_str in ("id", "title"):
            val = doc.get(req_str)
            if not isinstance(val, str) or not val.strip():
                errors.append(f"[{rel}] 缺少非空欄位 {req_str}")
        duration = doc.get("durationMinutes")
        if not isinstance(duration, int) or isinstance(duration, bool) or duration <= 0:
            errors.append(f"[{rel}] durationMinutes 必須為正整數：{duration}")
        total_points = doc.get("totalPoints")
        if not isinstance(total_points, (int, float)) or isinstance(total_points, bool) or total_points <= 0:
            errors.append(f"[{rel}] totalPoints 必須為正數：{total_points}")
            total_points = None

        sections = doc.get("sections")
        if not isinstance(sections, list) or len(sections) == 0:
            errors.append(f"[{rel}] sections 不可為空")
            continue

        seen_slot_keys: set[str] = set()
        points_sum = 0.0
        for sec_idx, sec in enumerate(sections):
            sec_ctx = f"{rel}#sections[{sec_idx}]"
            if not isinstance(sec, dict):
                errors.append(f"[{sec_ctx}] section 必須為物件")
                continue
            slots = sec.get("slots")
            if not isinstance(slots, list) or len(slots) == 0:
                errors.append(f"[{sec_ctx}] slots 不可為空")
                continue
            for slot_idx, slot in enumerate(slots):
                slot_ctx = f"{sec_ctx}.slots[{slot_idx}]"
                if not isinstance(slot, dict):
                    errors.append(f"[{slot_ctx}] slot 必須為物件")
                    continue
                slot_key = slot.get("slotKey")
                if not isinstance(slot_key, str) or not slot_key.strip():
                    errors.append(f"[{slot_ctx}] 缺少非空 slotKey")
                elif slot_key in seen_slot_keys:
                    errors.append(f"[{slot_ctx}] slotKey 重複：{slot_key}")
                else:
                    seen_slot_keys.add(slot_key)
                q_type = slot.get("questionType")
                if q_type not in BLUEPRINT_QUESTION_TYPES:
                    errors.append(f"[{slot_ctx}] 未知 questionType：{q_type}")
                pts = slot.get("points")
                if not isinstance(pts, (int, float)) or isinstance(pts, bool) or pts < 0:
                    errors.append(f"[{slot_ctx}] points 必須為非負數：{pts}")
                else:
                    points_sum += float(pts)
                q_id = slot.get("questionId")
                ref_table = slot.get("questionRefTable", "qbank_questions")
                if not isinstance(q_id, str) or not q_id.strip():
                    errors.append(f"[{slot_ctx}] 缺少非空 questionId")
                elif isinstance(subject, str) and isinstance(year, int):
                    if ref_table == "qbank_writing_topics":
                        valid_ids = writing_ids_by_subject.get(subject, set())
                        if q_id not in valid_ids:
                            errors.append(f"[{slot_ctx}] questionId {q_id} 不存在於 data/writing/{subject}.json")
                    elif ref_table == "qbank_questions":
                        valid_ids = question_ids_by_sy.get((subject, year), set())
                        if q_id not in valid_ids:
                            errors.append(f"[{slot_ctx}] questionId {q_id} 不存在於 data/questions/{subject}/{year}.json")
                    else:
                        errors.append(f"[{slot_ctx}] 不支援的 questionRefTable：{ref_table}")
                if q_type == "writing":
                    max_chars = slot.get("maxChars")
                    if (
                        not isinstance(max_chars, int)
                        or isinstance(max_chars, bool)
                        or max_chars <= 0
                        or max_chars > WRITING_ESSAY_HARD_MAX_CHARS
                    ):
                        errors.append(
                            f"[{slot_ctx}] writing slot maxChars 必須為 1..{WRITING_ESSAY_HARD_MAX_CHARS}：{max_chars}"
                        )

        if total_points is not None and abs(points_sum - float(total_points)) > 1e-6:
            errors.append(
                f"[{rel}] slot 配分總和 ({points_sum}) 與 totalPoints ({total_points}) 不符"
            )


def validate_ai_batches(
    repo_root: Path,
    questions_by_path: dict[str, dict[str, Any]],
    errors: list[str],
) -> None:
    """AI 批次報告對齊與可疑率紅線（D-16/D-18）：
    1. 掃描 data/ai-batches/**/report.json，檢查每份報告可疑率 <= MAX_SUSPICIOUS_RATE；
    2. 單向強制對齊（published ai_generated -> report.json）：無外部圖片連結、
       逐題 ID 存在於報告中且 status == 'passed'、agreed is True、structuralGate.passed is True。"""
    reported_by_id: dict[str, tuple[str, dict[str, Any]]] = {}
    batches_dir = repo_root / "data" / "ai-batches"
    if batches_dir.exists():
        for report_path in sorted(batches_dir.rglob("report.json")):
            rel_report = report_path.relative_to(repo_root).as_posix()
            try:
                report_doc = load_json(report_path)
            except (OSError, json.JSONDecodeError) as exc:
                errors.append(f"[{rel_report}] 無法解析 AI 批次報告：{exc}")
                continue
            if not isinstance(report_doc, dict):
                errors.append(f"[{rel_report}] AI 批次報告根節點必須為 JSON 物件")
                continue

            report_questions = report_doc.get("questions") or []
            passed_cnt = 0
            flagged = 0
            error_cnt = 0
            for entry in report_questions:
                if not isinstance(entry, dict):
                    continue
                status = str(entry.get("status", "")).strip()
                if status == "passed":
                    passed_cnt += 1
                elif status == "flagged":
                    flagged += 1
                elif status == "error":
                    error_cnt += 1
                qid = str(entry.get("id", "")).strip()
                if qid:
                    if qid in reported_by_id:
                        prev_rel, _ = reported_by_id[qid]
                        errors.append(
                            f"[{rel_report}] 批次報告重複發布題目 ID {qid}（已存在於 {prev_rel}）"
                        )
                    else:
                        reported_by_id[qid] = (rel_report, entry)

            evaluated = passed_cnt + flagged + error_cnt
            rate = (flagged + error_cnt) / evaluated if evaluated > 0 else 0.0
            exceeded = rate > MAX_SUSPICIOUS_RATE
            if exceeded:
                errors.append(
                    f"[{rel_report}] AI 批次可疑率 {rate:.2%} ({flagged} flagged + {error_cnt} error / {evaluated} evaluated) "
                    f"超過紅線 {MAX_SUSPICIOUS_RATE:.2%}"
                )

            summary = report_doc.get("summary")
            if isinstance(summary, dict):
                s_passed = summary.get("passed")
                s_flagged = summary.get("flagged", 0) or 0
                s_error = summary.get("error", 0) or 0
                if isinstance(s_passed, int) and not isinstance(s_passed, bool):
                    s_evaluated = s_passed + s_flagged + s_error
                elif isinstance(summary.get("evaluated"), int) and not isinstance(
                    summary.get("evaluated"), bool
                ):
                    s_evaluated = summary["evaluated"]
                else:
                    s_evaluated = 0

                if s_evaluated > 0:
                    s_rate = (s_flagged + s_error) / s_evaluated
                elif summary.get("suspiciousRate") is not None:
                    try:
                        s_rate = float(summary["suspiciousRate"])
                    except (TypeError, ValueError):
                        s_rate = 0.0
                else:
                    s_rate = 0.0

                if not exceeded and s_rate > MAX_SUSPICIOUS_RATE:
                    errors.append(
                        f"[{rel_report}] AI 批次 summary 可疑率 {s_rate:.2%} "
                        f"超過紅線 {MAX_SUSPICIOUS_RATE:.2%}"
                    )

                raw_declared_rate = summary.get("suspiciousRate")
                if raw_declared_rate is not None:
                    try:
                        declared_rate = float(raw_declared_rate)
                    except (TypeError, ValueError):
                        errors.append(
                            f"[{rel_report}] AI 批次 summary.suspiciousRate 格式錯誤：{raw_declared_rate}"
                        )
                    else:
                        if not exceeded and declared_rate > MAX_SUSPICIOUS_RATE:
                            errors.append(
                                f"[{rel_report}] AI 批次 summary.suspiciousRate {declared_rate:.2%} "
                                f"超過紅線 {MAX_SUSPICIOUS_RATE:.2%}"
                            )
                        expected_rate = rate if evaluated > 0 else s_rate
                        if (evaluated > 0 or s_evaluated > 0) and abs(
                            declared_rate - expected_rate
                        ) > 1e-6:
                            errors.append(
                                f"[{rel_report}] AI 批次 summary.suspiciousRate ({declared_rate}) "
                                f"與重算可疑率 ({expected_rate}) 不一致"
                            )

    for rel, doc in sorted(questions_by_path.items()):
        if doc.get("source") != "ai_generated":
            continue
        for q in doc.get("questions", []):
            qid = q.get("id", "")
            text_fields = [
                q.get("stemMd", ""),
                q.get("explanationMd", ""),
                *[opt.get("textMd", "") for opt in q.get("options", [])],
            ]
            for text in text_fields:
                if isinstance(text, str) and EXTERNAL_IMAGE_LINK_RE.search(text):
                    errors.append(
                        f"[{rel}] AI 題目 {qid} 不可包含外部 HTTP/HTTPS 圖片連結"
                    )
                    break

            report_hit = reported_by_id.get(qid)
            if report_hit is None:
                errors.append(
                    f"[{rel}] AI 題目 {qid} 在 data/ai-batches/*/report.json 找不到對應驗證記錄"
                )
                continue
            rel_report, r_entry = report_hit
            if r_entry.get("status") != "passed":
                errors.append(
                    f"[{rel}] AI 題目 {qid} 在 {rel_report} 狀態為 {r_entry.get('status')}，不可發布"
                )
            verdict = r_entry.get("verdict")
            if not isinstance(verdict, dict):
                errors.append(f"[{rel}] AI 題目 {qid} 在 {rel_report} 缺少 verdict 物件")
                continue
            if verdict.get("agreed") is not True:
                errors.append(
                    f"[{rel}] AI 題目 {qid} 在 {rel_report} verdict.agreed 非 true"
                )
            sg = verdict.get("structuralGate")
            if not isinstance(sg, dict) or sg.get("passed") is not True:
                errors.append(
                    f"[{rel}] AI 題目 {qid} 在 {rel_report} structuralGate.passed 非 true"
                )
            pub_ans = str(q.get("answer") or "").strip()
            rep_ans = str(r_entry.get("answer") or "").strip()
            p1_ans = str(verdict.get("pass1Answer") or "").strip()
            p2_ans = str(verdict.get("pass2Answer") or "").strip()
            if not rep_ans or not (pub_ans == rep_ans == p1_ans == p2_ans):
                errors.append(
                    f"[{rel}] AI 題目 {qid} 答案 {pub_ans} 與 {rel_report}／雙趟結論不符"
                    f"（rep={rep_ans}, p1={p1_ans}, p2={p2_ans}）"
                )
            rep_stem = r_entry.get("stemMd")
            if not isinstance(rep_stem, str) or q.get("stemMd") != rep_stem:
                errors.append(
                    f"[{rel}] AI 題目 {qid} stemMd 與 {rel_report} 記錄不符"
                )
            rep_opts = r_entry.get("options")
            pub_opts = [
                {"key": o.get("key"), "textMd": o.get("textMd")}
                for o in (q.get("options") or [])
                if isinstance(o, dict)
            ]
            norm_rep_opts = (
                [
                    {"key": o.get("key"), "textMd": o.get("textMd")}
                    for o in rep_opts
                    if isinstance(o, dict)
                ]
                if isinstance(rep_opts, list)
                else None
            )
            if (
                norm_rep_opts is None
                or len(norm_rep_opts) != len(rep_opts)
                or pub_opts != norm_rep_opts
            ):
                errors.append(
                    f"[{rel}] AI 題目 {qid} options 與 {rel_report} 記錄不符"
                )


def load_index_docs(repo_root: Path) -> dict[str, dict[str, Any]]:
    """讀取 data/curriculum-index/*.json 供 coverage report 取官方條目摘要。"""
    docs: dict[str, dict[str, Any]] = {}
    index_dir = repo_root / "data" / "curriculum-index"
    if not index_dir.exists():
        return docs
    for path in sorted(index_dir.glob("*.json")):
        try:
            docs[path.stem] = load_json(path)
        except (OSError, json.JSONDecodeError):
            continue
    return docs


def build_coverage_report(
    codes_by_subject: dict[str, set[str]],
    kps_by_subject: dict[str, set[str]],
    questions_codes_by_subject: dict[str, Any],
    questions_by_path: dict[str, dict[str, Any]],
    curriculum_docs: dict[str, dict[str, Any]],
    index_docs: dict[str, dict[str, Any]],
    *,
    subjects_by_slug: dict[str, dict[str, Any]] | None = None,
    groups_doc: dict[str, Any] | None = None,
) -> str:
    """Coverage report（D-03/D-06/D-24-33/43）：每 code 有無筆記（KP 引用）與題數，
    分課綱世代呈現，並揭露 99 世代未映射缺口與已註冊群類。純報告輸出，絕不進 errors。"""
    entry_text: dict[tuple[str, str], str] = {}
    entry_path: dict[tuple[str, str], list[str]] = {}
    index_generation: dict[str, str] = {}
    index_applies: dict[str, list[int]] = {}
    for subject, doc in index_docs.items():
        index_generation[subject] = str(
            doc.get("generation") or doc.get("curriculumGeneration") or "108"
        )
        applies = doc.get("appliesToYears")
        if isinstance(applies, list):
            index_applies[subject] = applies
        for entry in doc.get("entries", []):
            key = (subject, entry.get("code", ""))
            entry_text[key] = entry.get("officialText", "")
            entry_path[key] = entry.get("hierarchyPath", [])

    kp_refs: dict[tuple[str, str], int] = {}
    curr_generation: dict[str, str] = {}
    curr_applies: dict[str, list[int]] = {}
    for subject, doc in curriculum_docs.items():
        if doc.get("generation"):
            curr_generation[subject] = str(doc["generation"])
        if isinstance(doc.get("appliesToYears"), list):
            curr_applies[subject] = doc["appliesToYears"]
        for ch in doc.get("chapters", []):
            for kp in ch.get("knowledgePoints", []):
                for code in kp.get("tcteCodes", []) or []:
                    key = (subject, code)
                    kp_refs[key] = kp_refs.get(key, 0) + 1

    q_counts: dict[tuple[str, str, str], int] = {}
    unmapped_99_papers: dict[str, list[int]] = {}
    for rel in sorted(questions_by_path):
        doc = questions_by_path[rel]
        subject = doc.get("subject", "")
        generation = str(doc.get("curriculumGeneration") or "108")
        yr = doc.get("year")
        paper_has_code = False
        for q in doc.get("questions", []):
            if q.get("isDeprecated", False):
                continue
            codes = q.get("tcteLearningCodes", []) or []
            if codes:
                paper_has_code = True
            for code in codes:
                key = (subject, generation, code)
                q_counts[key] = q_counts.get(key, 0) + 1
        if generation == "99" and not paper_has_code and isinstance(yr, int):
            unmapped_99_papers.setdefault(subject, []).append(yr)

    generations_by_subject: dict[str, set[str]] = {}
    for (subject, generation, _code), _n in q_counts.items():
        generations_by_subject.setdefault(subject, set()).add(generation)

    lines: list[str] = [
        "# 題庫覆蓋率報告（Coverage Report）",
        "",
        "> 本報告僅供人審檢視缺口，不做 merge 阻擋（D-03/D-06/D-24-33）。",
        "> 「世代」為題目檔 `curriculumGeneration` 欄位（缺欄預設 108）。",
        "",
    ]
    if groups_doc and isinstance(groups_doc.get("groups"), list):
        lines.append("## 已註冊群類")
        lines.append("")
        lines.append("| Slug | 代碼 | 名稱 | 狀態 | 世代 | 適用年度 | 科目 |")
        lines.append("|---|---|---|---|---|---|---|")
        for grp in groups_doc["groups"]:
            applies_str = ", ".join(str(y) for y in grp.get("appliesToYears", []))
            subj_str = ", ".join(grp.get("subjectSlugs", []))
            lines.append(
                f"| `{grp.get('slug')}` | {grp.get('tcteCode')} | {grp.get('shortNameZh')} "
                f"| {grp.get('status')} | {grp.get('curriculumGeneration')} | {applies_str} | {subj_str} |"
            )
        lines.append("")

    registered = subjects_by_slug or {}
    subjects = sorted(set(codes_by_subject) | set(curriculum_docs) | set(registered))
    for subject in subjects:
        subj_meta = registered.get(subject, {})
        kind = subj_meta.get("kind", "question_bank")
        subject_codes = codes_by_subject.get(subject, set())
        lines.append(f"## {subject}")
        lines.append("")
        if kind == "reference":
            lines.append("- 科目類型：`reference`（實作科，不適用題庫／課綱覆蓋率）。")
            lines.append("")
            continue
        meta_parts: list[str] = []
        gen_label = curr_generation.get(subject) or index_generation.get(subject)
        if gen_label:
            meta_parts.append(f"課綱世代 `{gen_label}`")
        applies_list = curr_applies.get(subject) or index_applies.get(subject)
        if applies_list:
            meta_parts.append(f"適用年度 {applies_list}")
        if meta_parts:
            lines.append(f"- {'；'.join(meta_parts)}。")
            lines.append("")
        if subject in unmapped_99_papers:
            lines.append(
                f"- 99 世代未映射試卷年度：{sorted(unmapped_99_papers[subject])}（缺口僅揭露不擋 merge）。"
            )
            lines.append("")
        if not subject_codes:
            lines.append(
                f"- 課綱 index 檔 `data/curriculum-index/{subject}.json` 不存在，無覆蓋資料。"
            )
            lines.append("")
            continue
        generations = generations_by_subject.get(subject) or {gen_label or "108"}
        for generation in sorted(generations):
            lines.append(f"### 世代 {generation}")
            lines.append("")
            lines.append("| Code | 官方條目 | 有無筆記 | 題數 |")
            lines.append("|---|---|---|---|")
            covered = 0
            for code in sorted(subject_codes):
                text = entry_text.get((subject, code), "")
                path_label = " / ".join(entry_path.get((subject, code), []))
                refs = kp_refs.get((subject, code), 0)
                notes = f"✅ {refs} 個知識點" if refs else "❌ 無筆記"
                count = q_counts.get((subject, generation, code), 0)
                if refs and count:
                    covered += 1
                lines.append(
                    f"| `{code}` | {path_label or text} | {notes} | {count} |"
                )
            total = len(subject_codes)
            lines.append("")
            lines.append(
                f"覆蓋摘要：{covered}/{total} 個 code 同時有筆記與題目；"
                f"index 世代 {index_generation.get(subject, '108')}。"
            )
            lines.append("")
    return "\n".join(lines)


def run_validation(
    repo_root: Path,
    *,
    strict: bool = False,
    require_tcte: bool = False,
    pdf_cache: Path | None = None,
    schemas_dir: Path | None = None,
) -> list[str]:
    context = run_validation_with_context(
        repo_root,
        strict=strict,
        require_tcte=require_tcte,
        pdf_cache=pdf_cache,
        schemas_dir=schemas_dir,
    )
    return context["errors"]


def run_validation_with_context(
    repo_root: Path,
    *,
    strict: bool = False,
    require_tcte: bool = False,
    pdf_cache: Path | None = None,
    schemas_dir: Path | None = None,
) -> dict[str, Any]:
    root = repo_root.resolve()
    schemas = Path(schemas_dir) if schemas_dir else root / "tools" / "schemas"
    manifest_schema = load_json(schemas / "manifest.schema.json")
    curriculum_schema = load_json(schemas / "curriculum.schema.json")
    questions_schema = load_json(schemas / "questions.schema.json")
    index_schema = load_json(schemas / "curriculum-index.schema.json")
    answer_key_schema = load_json(schemas / "answer-key.schema.json")
    writing_schema = load_json(schemas / "writing.schema.json")
    groups_schema_path = schemas / "groups.schema.json"
    groups_schema = load_json(groups_schema_path) if groups_schema_path.exists() else None
    reference_schema_path = schemas / "reference.schema.json"
    reference_schema = load_json(reference_schema_path) if reference_schema_path.exists() else None

    errors: list[str] = []
    known_subjects = validate_subjects_file(root, strict=strict, errors=errors)
    subjects_by_slug = load_subjects_by_slug(root)
    groups_doc = validate_groups(
        root, subjects_by_slug, errors, groups_schema=groups_schema
    )
    validate_subjects_vs_questions(root, errors)
    manifest = validate_manifest_and_files(
        root, manifest_schema, known_subjects, strict=strict, errors=errors
    )
    chapters_by_subject, kps_by_subject, curr_codes_by_rel, curriculum_docs = (
        validate_curriculums(root, curriculum_schema, known_subjects, errors)
    )
    q_codes_by_rel, questions_by_path = validate_questions(
        root,
        questions_schema,
        known_subjects,
        chapters_by_subject,
        kps_by_subject,
        pdf_cache or (root / "tools" / ".cache_pdfs"),
        strict=strict,
        require_tcte=require_tcte,
        errors=errors,
    )
    codes_by_subject = validate_curriculum_index(
        root, index_schema, known_subjects, errors
    )
    check_index_referential_integrity(
        codes_by_subject, curr_codes_by_rel, q_codes_by_rel, errors
    )
    validate_answer_keys(root, answer_key_schema, questions_by_path, errors)

    # Gate3（D-35/D-36）：四類內容檔 provenance 統一驗證
    index_docs_loaded = load_index_docs(root)
    for rel in sorted(questions_by_path):
        validate_provenance(
            questions_by_path[rel], rel, errors, kinds=frozenset({"questions"})
        )
    for rel in sorted(curr_codes_by_rel):
        doc = curriculum_docs.get(Path(rel).stem)
        if doc is not None:
            validate_provenance(doc, rel, errors)
    for stem, doc in sorted(index_docs_loaded.items()):
        validate_provenance(doc, f"data/curriculum-index/{stem}.json", errors)
    for rel, doc in sorted(load_answer_key_docs(root).items()):
        if "__load_error__" not in doc:
            validate_provenance(doc, rel, errors)

    # 寫作題庫（QBANK-10）：schema／provenance／kind／tcteCodes（Gate1 擴及
    # writing，D-34）／exemplars 版權聲明（T-10-12）——掛在 Gate3 之後。
    validate_writing_topics(root, writing_schema, codes_by_subject, errors)
    validate_reference(
        root, subjects_by_slug, errors, reference_schema=reference_schema
    )
    validate_blueprints(root, known_subjects, questions_by_path, errors)
    validate_ai_batches(root, questions_by_path, errors)
    manifest_files = manifest.get("files", {}) if isinstance(manifest, dict) else {}
    if (root / MANUAL_INDEX_PATH).exists() or any(
        isinstance(v, dict) and v.get("kind") == "manual"
        for v in manifest_files.values()
    ):
        validate_manual_index(root, manifest_files, errors)
    return {
        "errors": errors,
        "codes_by_subject": codes_by_subject,
        "kps_by_subject": kps_by_subject,
        "questions_by_path": questions_by_path,
        "curriculum_docs": curriculum_docs,
        "index_docs": index_docs_loaded,
        "subjects_by_slug": subjects_by_slug,
        "groups_doc": groups_doc,
    }


def questions_codes_by_subject(
    questions_by_path: dict[str, dict[str, Any]],
) -> dict[str, set[str]]:
    """{subject: set(tcteLearningCodes)} 聚合（供外部檢視用）。"""
    result: dict[str, set[str]] = {}
    for doc in questions_by_path.values():
        subject = doc.get("subject", "")
        result.setdefault(subject, set())
        for q in doc.get("questions", []):
            result[subject].update(q.get("tcteLearningCodes", []) or [])
    return result


def main(argv: list[str] | None = None) -> int:
    # Windows 主控台預設 cp950 無法編碼報告中的 ✅／❌ 等符號，統一以 UTF-8 輸出。
    for stream in (sys.stdout, sys.stderr):
        try:
            stream.reconfigure(encoding="utf-8", errors="replace")
        except (AttributeError, OSError):
            pass
    parser = argparse.ArgumentParser(
        description="驗證 unified-exam 題庫 Schema、確定性 ID、答案鍵、孤兒知識點 tag、課綱 code 參照、圖片 SHA-256/尺寸與禁止 $$。"
    )
    parser.add_argument(
        "--root",
        type=Path,
        default=Path(__file__).resolve().parent.parent,
        help="題庫倉庫根目錄",
    )
    parser.add_argument(
        "--strict",
        action="store_true",
        help="嚴格模式：強制要求 manifest.json/subjects.json、檔案清單完全吻合、並比對快取之 TCTE 標準答案 PDF",
    )
    parser.add_argument(
        "--require-tcte",
        action="store_true",
        help="搭配 --strict 時若缺少快取的 *-standard.pdf 亦視為失敗",
    )
    parser.add_argument(
        "--pdf-cache",
        type=Path,
        default=None,
        help="TCTE PDF 快取目錄（預設 {root}/tools/.cache_pdfs）",
    )
    parser.add_argument(
        "--validate-fixture",
        type=Path,
        default=None,
        metavar="PATH",
        help="以 PATH 為 repo root 驗證負向／正向測資（schema 一律取自本腳本之 tools/schemas，strict 強制開啟）",
    )
    parser.add_argument(
        "--coverage-report",
        action="store_true",
        help="驗證通過後輸出課綱 coverage Markdown 報告（不影響結束碼）；若設有 GITHUB_STEP_SUMMARY 則附加寫入",
    )
    args = parser.parse_args(argv)

    strict = args.strict
    root = args.root
    schemas_dir = None
    if args.validate_fixture is not None:
        root = args.validate_fixture
        strict = True
        schemas_dir = Path(__file__).resolve().parent / "schemas"

    context = run_validation_with_context(
        root,
        strict=strict,
        require_tcte=args.require_tcte,
        pdf_cache=args.pdf_cache,
        schemas_dir=schemas_dir,
    )
    errors = context["errors"]
    if errors:
        for err in errors:
            print(f"ERROR: {err}", file=sys.stderr)
        print(f"VALIDATION FAILED: {len(errors)} error(s).", file=sys.stderr)
        return 1

    print("VALIDATION PASSED: all checks succeeded.")
    if args.coverage_report:
        report = build_coverage_report(
            context["codes_by_subject"],
            context["kps_by_subject"],
            questions_codes_by_subject(context["questions_by_path"]),
            context["questions_by_path"],
            context["curriculum_docs"],
            context["index_docs"],
            subjects_by_slug=context.get("subjects_by_slug"),
            groups_doc=context.get("groups_doc"),
        )
        print(report)
        summary_path = os.environ.get("GITHUB_STEP_SUMMARY")
        if summary_path:
            with open(summary_path, "a", encoding="utf-8") as fh:
                fh.write(report)
                fh.write("\n")
    return 0


if __name__ == "__main__":
    sys.exit(main())
