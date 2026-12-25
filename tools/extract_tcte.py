from __future__ import annotations

import argparse
import base64
import json
import re
import sys
import urllib.error
import urllib.request
from pathlib import Path
from typing import Any

from pypdf import PdfReader

TCTE_EXAM_URL_TEMPLATE = (
    "https://web1.tcte.edu.tw/EXAM/{year}_4y/downloader.php?obj={obj}"
)

DEFAULT_PAPER_CODES = {
    # 國文試題檔名為 00-c（TCTE 下載頁實名；00-ch 回 HTTP 404）
    "chinese": "{year}-4y-00-c",
    # 英文試題檔名為 00-e（TCTE 下載頁實名；00-en 回 HTTP 404）
    "english": "{year}-4y-00-e",
    "math-a": "{year}-4y-00-ma",
    "math-b": "{year}-4y-00-mb",
    "math-c": "{year}-4y-00-mc",
    "ba-prof-1": "{year}-4y-09-1",
    "ba-prof-2": "{year}-4y-09-2",
    "hosp-prof-1": "{year}-4y-17-1",
    "hosp-prof-2": "{year}-4y-17-2",
    "design-prof-1": "{year}-4y-07-1",
    "mach-prof-1": "{year}-4y-01-1",
    "mach-prof-2": "{year}-4y-01-2",
    "ee-prof-1": "{year}-4y-04-1",
    "ee-elec-prof-2": "{year}-4y-03-2",
    "ee-info-prof-2": "{year}-4y-04-2",
    "pm-prof-1": "{year}-4y-02-1",
    "pm-prof-2": "{year}-4y-02-2",
    "health-bio-prof-1": "{year}-4y-10-1",
    "health-prof-2": "{year}-4y-10-2",
    "home-ec-prof-1": "{year}-4y-12-1",
    "childcare-prof-2": "{year}-4y-12-2",
    "living-prof-2": "{year}-4y-13-2",
    "agri-bio-prof-1": "{year}-4y-14-1",
    "agri-prof-2": "{year}-4y-14-2",
    "chem-prof-1": "{year}-4y-05-1",
    "chem-prof-2": "{year}-4y-05-2",
    "civil-prof-1": "{year}-4y-06-1",
    "civil-prof-2": "{year}-4y-06-2",
    "food-prof-1": "{year}-4y-11-1",
    "food-prof-2": "{year}-4y-11-2",
    "fl-eng-prof-2": "{year}-4y-15-2",
    "fl-jpn-prof-2": "{year}-4y-16-2",
    "em-prof-1": "{year}-4y-08-1",
    "em-prof-2": "{year}-4y-08-2",
    "maritime-prof-1": "{year}-4y-18-1",
    "maritime-prof-2": "{year}-4y-18-2",
    "fish-prof-1": "{year}-4y-19-1",
    "fish-prof-2": "{year}-4y-19-2",
    "arts-prof-1": "{year}-4y-20-1",
    "arts-prof-2": "{year}-4y-20-2",
}

SAFE_FILENAME_RE = re.compile(r"^[A-Za-z0-9._-]+\.pdf$")


def validate_safe_pdf_filename(filename: str) -> str:
    if not filename or ".." in filename or "/" in filename or "\\" in filename:
        raise ValueError(f"Unsafe PDF filename: {filename}")
    if not SAFE_FILENAME_RE.match(filename):
        raise ValueError(f"Filename does not match TCTE PDF whitelist: {filename}")
    return filename


def resolve_cache_path(cache_root: Path, year: int, filename: str) -> Path:
    validate_safe_pdf_filename(filename)
    root_resolved = cache_root.resolve()
    target = (root_resolved / str(year) / filename).resolve()
    if root_resolved not in target.parents:
        raise ValueError(f"Resolved path escapes cache directory: {target}")
    return target


def build_tcte_download_url(year: int, filename: str) -> str:
    if year < 100 or year > 999:
        raise ValueError(f"Invalid ROC exam year: {year}")
    validate_safe_pdf_filename(filename)
    encoded = base64.b64encode(filename.encode("ascii")).decode("ascii")
    return TCTE_EXAM_URL_TEMPLATE.format(year=year, obj=encoded)


def download_tcte_pdf(
    year: int,
    filename: str,
    cache_root: Path,
    *,
    optional: bool = False,
    timeout: int = 30,
) -> Path | None:
    target = resolve_cache_path(cache_root, year, filename)
    if target.exists() and target.stat().st_size > 0:
        if target.read_bytes()[:4] == b"%PDF":
            return target

    url = build_tcte_download_url(year, filename)
    req = urllib.request.Request(
        url,
        headers={"User-Agent": "UnifiedExam-QbankTools/1.0"},
    )
    try:
        with urllib.request.urlopen(req, timeout=timeout) as resp:
            data = resp.read()
    except urllib.error.HTTPError as exc:
        if optional and exc.code in (404, 410):
            return None
        raise RuntimeError(f"Failed downloading {url}: HTTP {exc.code}") from exc
    except urllib.error.URLError as exc:
        if optional:
            return None
        raise RuntimeError(f"Failed downloading {url}: {exc.reason}") from exc

    if not data.startswith(b"%PDF"):
        if optional:
            return None
        raise RuntimeError(
            f"Downloaded payload from {url} is not a valid PDF ({len(data)} bytes)"
        )

    target.parent.mkdir(parents=True, exist_ok=True)
    target.write_bytes(data)
    return target


def parse_standard_answers(pdf_path: Path) -> dict[int, list[str]]:
    reader = PdfReader(str(pdf_path))
    full_text = "\n".join((page.extract_text() or "") for page in reader.pages)
    answers: dict[int, list[str]] = {}

    # 官方公告答案可能以全形字母呈現（112 國文 Q36「36 Ｃ」為 U+FF23），
    # 統一正規化為 ASCII A-D 後再比對。
    fullwidth_map = {0xFF21 + i: chr(ord("A") + i) for i in range(6)}  # Ａ-Ｆ → A-F
    full_text = full_text.translate(fullwidth_map)

    # 官方公告答案可能為單一字母（7 A）、多可接受答案（7 B 或 C）或連寫形式（7 BC、25 ACD）。
    # 連寫形式之字母間無分隔符，故允許 [A-D] 出現 1-4 次（D-11）。
    pair_re = re.compile(r"\b([1-9]\d?)\s+([A-D]{1,4}(?:\s*[,、或/]\s*[A-D])*)\b")
    for match in pair_re.finditer(full_text):
        q_num = int(match.group(1))
        if not 1 <= q_num <= 60:
            continue
        raw_opts = re.findall(r"[A-D]", match.group(2))
        if raw_opts and q_num not in answers:
            answers[q_num] = raw_opts

    return dict(sorted(answers.items()))


def parse_confirm_errata(pdf_path: Path) -> dict[str, Any]:
    reader = PdfReader(str(pdf_path))
    pages = [(page.extract_text() or "").strip() for page in reader.pages]
    text = "\n".join(pages).strip()
    overrides: dict[int, list[str]] = {}
    notes: list[str] = []
    send_credit: list[int] = []
    current_q: int | None = None

    for line in text.splitlines():
        stripped = line.strip()
        if not stripped:
            continue
        if any(k in stripped for k in ("更正", "送分", "均給分", "一律給分", "無異議")):
            notes.append(stripped)
        q_match = re.search(r"題號\s*(\d+)", stripped)
        if q_match:
            current_q = int(q_match.group(1))
        q_match2 = re.search(r"第\s*(\d+)\s*題.*?(?:更正為|答案為)\s*([A-D](?:\s*[,、或/]\s*[A-D])*)", stripped)
        if q_match2:
            q_num = int(q_match2.group(1))
            overrides[q_num] = re.findall(r"[A-D]", q_match2.group(2))
        # 官方疑義確認之「送分」公告（如 110 專二 Q25：公告答案變更為送分）——
        # 記錄題號供 validate_qbank TCTE 對配閘在 errataNote 齊備時放行。
        if current_q is not None and "送分" in stripped and "公告答案" in stripped:
            if current_q not in send_credit:
                send_credit.append(current_q)

    return {
        "rawText": text,
        "notes": notes,
        "answerOverrides": {str(k): v for k, v in sorted(overrides.items())},
        "sendCreditQuestions": sorted(send_credit),
    }


def parse_guide_pdf(pdf_path: Path) -> dict[int, dict[str, Any]]:
    reader = PdfReader(str(pdf_path))
    guides: dict[int, dict[str, Any]] = {}
    code_re = re.compile(r"([一-龥A-Za-z0-9]+-[一-龥A-Za-z0-9]+-[一-龥A-Za-z0-9]+-[A-Za-z]-[a-z0-9]+)")
    q_header_re = re.compile(r"第\s*(\d+)\s*題")

    for idx, page in enumerate(reader.pages, start=1):
        text = (page.extract_text() or "").strip()
        if not text:
            continue
        q_match = q_header_re.search(text)
        q_num = int(q_match.group(1)) if q_match else idx
        codes = list(dict.fromkeys(code_re.findall(text)))
        guides[q_num] = {
            "page": idx,
            "learningCodes": codes,
            "rawText": text,
        }

    return dict(sorted(guides.items()))


def parse_paper_pages(pdf_path: Path) -> list[dict[str, Any]]:
    reader = PdfReader(str(pdf_path))
    pages: list[dict[str, Any]] = []
    for idx, page in enumerate(reader.pages, start=1):
        pages.append(
            {
                "page": idx,
                "text": (page.extract_text() or "").strip(),
            }
        )
    return pages


def extract_exam(
    subject: str,
    year: int,
    cache_root: Path,
    *,
    paper_code: str | None = None,
    download: bool = True,
) -> dict[str, Any]:
    resolved_code = paper_code or DEFAULT_PAPER_CODES[subject].format(year=year)
    files = {
        "paper": f"{resolved_code}.pdf",
        "standard": f"{resolved_code}-standard.pdf",
        "guide": f"{resolved_code}-guide.pdf",
        "confirm": f"{resolved_code}-confirm.pdf",
    }

    paths: dict[str, Path | None] = {}
    for kind, fname in files.items():
        if download:
            paths[kind] = download_tcte_pdf(
                year,
                fname,
                cache_root,
                optional=(kind in ("guide", "confirm")),
            )
            if kind == "guide" and paths[kind] is None:
                legacy_guide = f"{resolved_code}-LearnGuide.pdf"
                paths[kind] = download_tcte_pdf(
                    year, legacy_guide, cache_root, optional=True
                )
        else:
            candidate = resolve_cache_path(cache_root, year, fname)
            if not candidate.exists() and kind == "guide":
                legacy = resolve_cache_path(
                    cache_root, year, f"{resolved_code}-LearnGuide.pdf"
                )
                candidate = legacy if legacy.exists() else candidate
            paths[kind] = candidate if candidate.exists() else None

    if paths["standard"] is None:
        raise FileNotFoundError(f"Missing standard answer PDF: {files['standard']}")
    if paths["paper"] is None:
        raise FileNotFoundError(f"Missing exam paper PDF: {files['paper']}")

    standard_answers = parse_standard_answers(paths["standard"])
    confirm_data = (
        parse_confirm_errata(paths["confirm"])
        if paths["confirm"] is not None
        else {"rawText": "", "notes": [], "answerOverrides": {}}
    )
    guide_data = (
        parse_guide_pdf(paths["guide"])
        if paths["guide"] is not None
        else {}
    )
    paper_pages = parse_paper_pages(paths["paper"])

    return {
        "subject": subject,
        "year": year,
        "tctePaperCode": resolved_code,
        "files": {k: (str(v) if v else None) for k, v in paths.items()},
        "standardAnswers": {str(k): v for k, v in standard_answers.items()},
        "confirm": confirm_data,
        "guides": {str(k): v for k, v in guide_data.items()},
        "paperPages": paper_pages,
    }


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(
        description="下載並解析 TCTE 歷屆統測試題、標準答案、學習指引與疑義確認 PDF。"
    )
    parser.add_argument(
        "--subject",
        required=True,
        choices=sorted(DEFAULT_PAPER_CODES.keys()),
        help="科目代碼 slug",
    )
    parser.add_argument(
        "--year",
        required=True,
        type=int,
        help="三位數統測學年度（例如 113、114）",
    )
    parser.add_argument(
        "--paper-code",
        default=None,
        help="覆寫 TCTE 試題檔名前綴（預設依 subject 與 year 推算，例如 114-4y-09-2）",
    )
    parser.add_argument(
        "--cache-dir",
        type=Path,
        default=Path(__file__).resolve().parent / ".cache_pdfs",
        help="暫存原始 PDF 目錄（預設 tools/.cache_pdfs）",
    )
    parser.add_argument(
        "--no-download",
        action="store_true",
        help="僅解析已存在於快取目錄的 PDF，不進行網路下載",
    )
    parser.add_argument(
        "--out",
        type=Path,
        default=None,
        help="輸出解析草稿 JSON 路徑（預設寫入快取目錄 {paper_code}.extracted.json）",
    )
    args = parser.parse_args(argv)

    result = extract_exam(
        args.subject,
        args.year,
        args.cache_dir,
        paper_code=args.paper_code,
        download=not args.no_download,
    )

    out_path = args.out or (
        resolve_cache_path(
            args.cache_dir,
            args.year,
            f"{result['tctePaperCode']}.pdf",
        ).with_suffix(".extracted.json")
    )
    out_path.parent.mkdir(parents=True, exist_ok=True)
    with out_path.open("w", encoding="utf-8", newline="\n") as fh:
        fh.write(json.dumps(result, ensure_ascii=False, indent=2) + "\n")
    print(
        json.dumps(
            {
                "output": str(out_path),
                "paperCode": result["tctePaperCode"],
                "standardCount": len(result["standardAnswers"]),
                "guideCount": len(result["guides"]),
                "pageCount": len(result["paperPages"]),
            },
            ensure_ascii=False,
        )
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
