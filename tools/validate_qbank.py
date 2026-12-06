from __future__ import annotations

import argparse
import hashlib
import json
import re
import sys
from pathlib import Path
from typing import Any

import jsonschema
from PIL import Image

from extract_tcte import parse_confirm_errata, parse_standard_answers

SUBJECT_SLUG_RE = re.compile(r"^[a-z][a-z0-9]*(?:-[a-z0-9]+)*$")
EXPECTED_OPTION_ORDER = ["A", "B", "C", "D"]
MAX_JSON_BYTES = 10 * 1024 * 1024
MAX_IMAGE_BYTES = 5 * 1024 * 1024

SAFE_REL_PATH_RE = re.compile(r"^(data|assets)/[a-z0-9\-_/]+\.(json|webp)$")
SHA256_RE = re.compile(r"^[a-f0-9]{64}$")
QUESTION_ID_RE = re.compile(
    r"^([a-z][a-z0-9]*(?:-[a-z0-9]+)*)-(\d{3})-(\d+)(?:-s(\d+))?$"
)
GROUP_ID_RE = re.compile(
    r"^([a-z][a-z0-9]*(?:-[a-z0-9]+)*)-(\d{3})-g(\d+)$"
)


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
    actual_sha = hashlib.sha256(raw).hexdigest()
    expected_sha = img.get("sha256", "")
    if not SHA256_RE.match(expected_sha) or actual_sha != expected_sha:
        errors.append(
            f"[{context}] 圖片 SHA-256 不符：{rel_path} (expected={expected_sha}, actual={actual_sha})"
        )

    try:
        with Image.open(disk_path) as im:
            actual_w, actual_h = im.size
    except Exception as exc:
        errors.append(f"[{context}] 無法開啟圖片 {rel_path}：{exc}")
        return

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
        entry_subject = entry.get("subject")
        if entry_subject is not None and known_subjects and entry_subject not in known_subjects:
            errors.append(
                f"[manifest.files[{rel_path}]] 科目 {entry_subject} 未登錄於 data/subjects.json"
            )
        kind = entry.get("kind")
        if kind == "image" and not rel_path.endswith(".webp"):
            errors.append(f"[manifest.files[{rel_path}]] image 類型必須為 .webp")
        if kind != "image" and not rel_path.endswith(".json"):
            errors.append(f"[manifest.files[{rel_path}]] {kind} 類型必須為 .json")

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
        disk_files: set[str] = set()
        for folder in ("data", "assets"):
            base = repo_root / folder
            if base.exists():
                for p in base.rglob("*"):
                    if p.is_file():
                        disk_files.add(p.relative_to(repo_root).as_posix())
        unlisted = sorted(disk_files - set(files_map.keys()))
        for rel in unlisted:
            errors.append(f"[manifest.json] 磁碟存在未收錄於 manifest.files 之檔案：{rel}")

    return manifest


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
    return seen


def validate_curriculums(
    repo_root: Path,
    curriculum_schema: dict[str, Any],
    known_subjects: set[str],
    errors: list[str],
) -> tuple[dict[str, set[str]], dict[str, set[str]]]:
    chapters_by_subject: dict[str, set[str]] = {}
    kps_by_subject: dict[str, set[str]] = {}
    curr_dir = repo_root / "data" / "curriculum"
    if not curr_dir.exists():
        return chapters_by_subject, kps_by_subject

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

        chapters_by_subject[subject] = ch_ids
        kps_by_subject[subject] = kp_ids

    return chapters_by_subject, kps_by_subject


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
    confirm_pdf = pdf_cache / str(year) / f"{paper_code}-confirm.pdf"
    if confirm_pdf.exists():
        confirm = parse_confirm_errata(confirm_pdf)
        for q_str, opts in confirm.get("answerOverrides", {}).items():
            expected_answers[int(q_str)] = opts

    for q in doc.get("questions", []):
        if q.get("isDeprecated", False):
            continue
        q_num = q.get("questionNumber")
        q_id = q.get("id")
        if q_num not in expected_answers:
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
) -> None:
    q_root = repo_root / "data" / "questions"
    if not q_root.exists():
        return

    validator = jsonschema.Draft7Validator(questions_schema)
    for path in sorted(q_root.rglob("*.json")):
        rel = path.relative_to(repo_root).as_posix()
        doc = load_json(path)
        for err in sorted(validator.iter_errors(doc), key=lambda e: list(e.path)):
            errors.append(f"[{rel}] Schema 錯誤 ({'/'.join(map(str, err.path))}): {err.message}")
        check_no_double_dollar(doc, rel, errors)

        subject = doc.get("subject", "")
        if known_subjects and subject not in known_subjects:
            errors.append(f"[{rel}] 科目 {subject} 未登錄於 data/subjects.json")
        year = doc.get("year")
        known_chapters = chapters_by_subject.get(subject)
        known_kps = kps_by_subject.get(subject)
        if known_chapters is None:
            errors.append(f"[{rel}] 找不到對應科目課綱 data/curriculum/{subject}.json")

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

        seen_qids: set[str] = set()
        for q in doc.get("questions", []):
            qid = q.get("id", "")
            if qid in seen_qids:
                errors.append(f"[{rel}] 題目 ID 重複：{qid}")
            seen_qids.add(qid)

            q_match = QUESTION_ID_RE.match(qid)
            if not q_match:
                errors.append(f"[{rel}] 題目 ID 格式不合法：{qid}")
            else:
                q_subj = q.get("subject", subject)
                q_yr = q.get("year", year)
                q_num = q.get("questionNumber")
                if q_subj != subject or q_yr != year:
                    errors.append(f"[{rel}] 題目 {qid} subject/year 與檔案不符")
                if (
                    q_match.group(1) != q_subj
                    or int(q_match.group(2)) != q_yr
                    or int(q_match.group(3)) != q_num
                ):
                    errors.append(f"[{rel}] 題目 ID {qid} 與 subject/year/questionNumber 不一致")

                sub_suffix = q_match.group(4)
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
            if known_kps is not None:
                for tag in q.get("topicTags", []):
                    if tag not in known_kps:
                        errors.append(f"[{rel}] 題目 {qid} 引用孤兒 topicTag：{tag}")

            options = q.get("options", [])
            keys = [opt.get("key") for opt in options]
            if keys != EXPECTED_OPTION_ORDER:
                errors.append(f"[{rel}] 題目 {qid} 選項順序必須為 {EXPECTED_OPTION_ORDER}，目前為 {keys}")
            for opt in options:
                for img in opt.get("images", []):
                    validate_image_ref(img, repo_root, f"{rel}#{qid}.option({opt.get('key')})", errors)
            for img in q.get("images", []):
                validate_image_ref(img, repo_root, f"{rel}#{qid}", errors)

        if strict:
            verify_tcte_answers(
                doc,
                rel,
                pdf_cache,
                require_tcte=require_tcte,
                errors=errors,
            )


def run_validation(
    repo_root: Path,
    *,
    strict: bool = False,
    require_tcte: bool = False,
    pdf_cache: Path | None = None,
) -> list[str]:
    root = repo_root.resolve()
    schemas_dir = root / "tools" / "schemas"
    manifest_schema = load_json(schemas_dir / "manifest.schema.json")
    curriculum_schema = load_json(schemas_dir / "curriculum.schema.json")
    questions_schema = load_json(schemas_dir / "questions.schema.json")

    errors: list[str] = []
    known_subjects = validate_subjects_file(root, strict=strict, errors=errors)
    validate_manifest_and_files(
        root, manifest_schema, known_subjects, strict=strict, errors=errors
    )
    chapters_by_subject, kps_by_subject = validate_curriculums(
        root, curriculum_schema, known_subjects, errors
    )
    validate_questions(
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
    return errors


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(
        description="驗證 unified-exam 題庫 Schema、確定性 ID、答案鍵、孤兒知識點 tag、圖片 SHA-256/尺寸與禁止 $$。"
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
    args = parser.parse_args(argv)

    errors = run_validation(
        args.root,
        strict=args.strict,
        require_tcte=args.require_tcte,
        pdf_cache=args.pdf_cache,
    )
    if errors:
        for err in errors:
            print(f"ERROR: {err}", file=sys.stderr)
        print(f"VALIDATION FAILED: {len(errors)} error(s).", file=sys.stderr)
        return 1

    print("VALIDATION PASSED: all checks succeeded.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
