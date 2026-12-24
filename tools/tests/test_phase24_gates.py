from __future__ import annotations

import hashlib
import json
import random
import sys
import tempfile
import unittest
from pathlib import Path
from typing import Any

from PIL import Image

TOOLS_DIR = Path(__file__).resolve().parent.parent
if str(TOOLS_DIR) not in sys.path:
    sys.path.insert(0, str(TOOLS_DIR))

import build_manifest
import build_subjects
import validate_qbank


def _write_json(path: Path, data: Any) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")


def _make_webp(path: Path, size: tuple[int, int] = (32, 32), *, noisy: bool = False) -> tuple[str, int, int, int]:
    path.parent.mkdir(parents=True, exist_ok=True)
    if noisy:
        rng = random.Random(2401)
        raw_pixels = bytes(rng.getrandbits(8) for _ in range(size[0] * size[1] * 3))
        im = Image.frombytes("RGB", size, raw_pixels)
        im.save(path, format="WEBP", quality=98, method=0)
    else:
        im = Image.new("RGB", size, color=(64, 128, 192))
        im.save(path, format="WEBP", quality=88, method=6)
    raw = path.read_bytes()
    return hashlib.sha256(raw).hexdigest(), len(raw), size[0], size[1]


def _make_provenance() -> dict[str, str]:
    return {
        "sourceUrl": "https://www.tcte.edu.tw/example/114.pdf",
        "retrievedAt": "2026-12-24",
    }


def _make_group(
    slug: str,
    tcte_code: str,
    *,
    sort_order: int = 1,
    is_cross: bool = False,
    status: str = "active",
    math_slug: str = "math-b",
    subject_slugs: list[str] | None = None,
    generation: str = "108",
    years: list[int] | None = None,
    cross_note: str | None = None,
    historical_note: str | None = None,
) -> dict[str, Any]:
    return {
        "slug": slug,
        "tcteCode": tcte_code,
        "nameZh": f"群類 {tcte_code}",
        "shortNameZh": f"群 {tcte_code}",
        "sortOrder": sort_order,
        "isCrossCategory": is_cross,
        "status": status,
        "mathSlug": math_slug,
        "subjectSlugs": subject_slugs or ["chinese", "english", math_slug],
        "curriculumGeneration": generation,
        "appliesToYears": years or [111, 112, 113, 114],
        "crossCategoryNote": cross_note,
        "historicalNote": historical_note,
    }


def _make_base_subjects() -> dict[str, dict[str, Any]]:
    return {
        "chinese": {"slug": "chinese", "nameZh": "國文", "shortNameZh": "國文", "tcteCode": "0-01", "sortOrder": 1},
        "english": {"slug": "english", "nameZh": "英文", "shortNameZh": "英文", "tcteCode": "0-02", "sortOrder": 2},
        "math-a": {"slug": "math-a", "nameZh": "數學(A)", "shortNameZh": "數學 A", "tcteCode": "0-03", "sortOrder": 3},
        "math-b": {"slug": "math-b", "nameZh": "數學(B)", "shortNameZh": "數學 B", "tcteCode": "0-04", "sortOrder": 4},
        "math-c": {"slug": "math-c", "nameZh": "數學(C)", "shortNameZh": "數學 C", "tcteCode": "0-05", "sortOrder": 5},
        "design-prof-2": {
            "slug": "design-prof-2",
            "nameZh": "專業科目(二)：設計實作",
            "shortNameZh": "專二（實作科）",
            "tcteCode": "4-07-2",
            "kind": "reference",
            "sortOrder": 20,
        },
    }


class Phase24GatesTest(unittest.TestCase):
    def test_01_valid_26_groups_pass(self) -> None:
        subjects = _make_base_subjects()
        groups: list[dict[str, Any]] = []
        for idx in range(1, 21):
            code = f"{idx:02d}"
            is_hist = idx == 8
            math_slug = "math-c" if idx in {1, 2, 3, 4, 5, 6, 8} else ("math-a" if idx in {10, 12, 13, 20} else "math-b")
            groups.append(
                _make_group(
                    f"group-{code}",
                    code,
                    sort_order=idx,
                    status="historical" if is_hist else "active",
                    math_slug=math_slug,
                    historical_note="自 116 學年度起取消本類別。" if is_hist else None,
                )
            )
        for idx in range(51, 57):
            code = f"{idx:02d}"
            groups.append(
                _make_group(
                    f"cross-{code}",
                    code,
                    sort_order=idx,
                    is_cross=True,
                    math_slug="math-b" if idx >= 53 else ("math-a" if idx == 52 else "math-c"),
                    cross_note=f"跨考群 {code} 組合",
                )
            )
        self.assertEqual(len(groups), 26)

        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            _write_json(root / "data" / "groups.json", {"schemaVersion": 1, "groups": groups})
            errors: list[str] = []
            validate_qbank.validate_groups(root, subjects, errors)
            self.assertEqual(errors, [])

    def test_02_invalid_groups_fail_closed(self) -> None:
        subjects = _make_base_subjects()
        bad_groups = {
            "schemaVersion": 2,
            "groups": [
                _make_group("dup-group", "01", sort_order=1, subject_slugs=["chinese", "no-such-subject"]),
                _make_group("dup-group", "01", sort_order=2, status="retired"),
                _make_group("hist-no-note", "08", sort_order=8, status="historical", historical_note=None),
                _make_group("cross-no-note", "51", sort_order=51, is_cross=True, cross_note=None),
            ],
        }
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            _write_json(root / "data" / "groups.json", bad_groups)
            errors: list[str] = []
            validate_qbank.validate_groups(root, subjects, errors)
            joined = "\n".join(errors)
            self.assertIn("schemaVersion", joined)
            self.assertIn("重複群類 slug", joined)
            self.assertIn("重複 tcteCode", joined)
            self.assertIn("no-such-subject", joined)
            self.assertIn("status", joined)
            self.assertIn("historicalNote", joined)
            self.assertIn("crossCategoryNote", joined)

    def test_03_valid_reference_with_empty_gallery_passes(self) -> None:
        subjects = _make_base_subjects()
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            base = root / "data" / "reference" / "design-prof-2"
            sha, size, w, h = _make_webp(base / "images" / "114" / "fig-1.webp")
            _write_json(
                base / "index.json",
                {
                    "schemaVersion": 1,
                    "docType": "index",
                    "subject": "design-prof-2",
                    "noticeText": "實作科，不提供作答",
                    "years": [114],
                    "entries": [
                        {
                            "year": 114,
                            "bookletPath": "data/reference/design-prof-2/booklets/114.json",
                            "rubricPath": "data/reference/design-prof-2/rubrics/114.json",
                            "galleryPath": "data/reference/design-prof-2/galleries/114.json",
                        }
                    ],
                    "provenance": _make_provenance(),
                },
            )
            _write_json(
                base / "booklets" / "114.json",
                {
                    "schemaVersion": 1,
                    "docType": "booklet",
                    "subject": "design-prof-2",
                    "year": 114,
                    "title": "114 設計群專二試題本",
                    "sections": [{"id": "s1", "title": "第一題", "contentMd": "主題說明", "points": 60}],
                    "images": [
                        {
                            "id": "fig-1",
                            "path": "data/reference/design-prof-2/images/114/fig-1.webp",
                            "sha256": sha,
                            "width": w,
                            "height": h,
                            "bytes": size,
                        }
                    ],
                    "provenance": _make_provenance(),
                },
            )
            _write_json(
                base / "rubrics" / "114.json",
                {
                    "schemaVersion": 1,
                    "docType": "rubric",
                    "subject": "design-prof-2",
                    "year": 114,
                    "criteria": [
                        {
                            "aspect": "創意表現",
                            "weight": 60,
                            "description": "構圖與主題契合度",
                            "sourceYear": 114,
                            "sourceLabel": "TCTE 試題本製作規定",
                        }
                    ],
                    "sourceNote": "依 114 試題本整理",
                    "provenance": _make_provenance(),
                },
            )
            _write_json(
                base / "galleries" / "114.json",
                {
                    "schemaVersion": 1,
                    "docType": "gallery",
                    "subject": "design-prof-2",
                    "year": 114,
                    "note": "官方未公開佳作圖冊",
                    "items": [],
                    "provenance": _make_provenance(),
                },
            )
            errors: list[str] = []
            validate_qbank.validate_reference(root, subjects, errors)
            self.assertEqual(errors, [])

    def test_04_invalid_reference_gallery_caught(self) -> None:
        subjects = _make_base_subjects()
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            base = root / "data" / "reference" / "design-prof-2"
            good_sha, good_size, good_w, good_h = _make_webp(base / "images" / "114" / "bad-sha.webp")
            big_sha, big_size, big_w, big_h = _make_webp(
                base / "images" / "114" / "too-big.webp", size=(900, 900), noisy=True
            )
            self.assertGreater(big_size, validate_qbank.MAX_REFERENCE_IMAGE_BYTES)

            _write_json(
                base / "galleries" / "114.json",
                {
                    "schemaVersion": 1,
                    "docType": "gallery",
                    "subject": "design-prof-2",
                    "year": 114,
                    "items": [
                        {
                            "id": "missing-src",
                            "path": "data/reference/design-prof-2/images/114/bad-sha.webp",
                            "sha256": "0" * 64,
                            "width": good_w,
                            "height": good_h,
                            "bytes": good_size,
                            "year": 114,
                            "sourceLabel": "",
                            "sourceUrl": "",
                        },
                        {
                            "id": "oversize",
                            "path": "data/reference/design-prof-2/images/114/too-big.webp",
                            "sha256": big_sha,
                            "width": big_w,
                            "height": big_h,
                            "bytes": big_size,
                            "year": 114,
                            "sourceLabel": "TCTE",
                            "sourceUrl": "https://www.tcte.edu.tw/",
                        },
                        {
                            "id": "traversal",
                            "path": "data/reference/design-prof-2/../escape.webp",
                            "sha256": good_sha,
                            "width": good_w,
                            "height": good_h,
                            "bytes": good_size,
                            "year": 114,
                            "sourceLabel": "TCTE",
                            "sourceUrl": "https://www.tcte.edu.tw/",
                        },
                    ],
                    "provenance": _make_provenance(),
                },
            )
            errors: list[str] = []
            validate_qbank.validate_reference(root, subjects, errors)
            joined = "\n".join(errors)
            self.assertIn("sourceLabel", joined)
            self.assertIn("sourceUrl", joined)
            self.assertIn("SHA-256 不符", joined)
            self.assertIn("超過上限", joined)
            self.assertIn("非法相對路徑", joined)

    def test_05_build_manifest_groups_reference_kind_and_pdf_exclusion(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            _write_json(
                root / "data" / "subjects.json",
                {
                    "schemaVersion": 1,
                    "subjects": [
                        {
                            "slug": "design-prof-2",
                            "nameZh": "專業科目(二)：設計實作",
                            "shortNameZh": "專二（實作科）",
                            "tcteCode": "4-07-2",
                            "kind": "reference",
                            "sortOrder": 20,
                            "availableYears": [],
                            "questionCount": 0,
                        }
                    ],
                },
            )
            _write_json(
                root / "data" / "groups.json",
                {"schemaVersion": 1, "groups": [_make_group("design", "07", sort_order=7, subject_slugs=["design-prof-2"])]},
            )
            ref_dir = root / "data" / "reference" / "design-prof-2"
            _write_json(
                ref_dir / "index.json",
                {
                    "schemaVersion": 1,
                    "docType": "index",
                    "subject": "design-prof-2",
                    "noticeText": "實作科，不提供作答",
                    "years": [114],
                    "provenance": _make_provenance(),
                },
            )
            _make_webp(ref_dir / "images" / "114" / "sample.webp")
            pdf_path = ref_dir / "pdfs" / "114-design-prof-2.pdf"
            pdf_path.parent.mkdir(parents=True, exist_ok=True)
            pdf_path.write_bytes(b"%PDF-1.4 dummy")

            manifest = build_manifest.build_manifest(
                root, bundle_version="2026.12.24.1", min_app_schema_version=10
            )
            self.assertEqual(manifest["subjects"][0]["kind"], "reference")
            self.assertEqual(manifest["files"]["data/groups.json"]["kind"], "groups")
            self.assertEqual(
                manifest["files"]["data/reference/design-prof-2/index.json"]["kind"],
                "reference",
            )
            self.assertEqual(
                manifest["files"]["data/reference/design-prof-2/index.json"]["subject"],
                "design-prof-2",
            )
            img_entry = manifest["files"]["data/reference/design-prof-2/images/114/sample.webp"]
            self.assertEqual(img_entry["kind"], "image")
            self.assertEqual(img_entry["subject"], "design-prof-2")
            self.assertEqual(img_entry["year"], 114)
            self.assertNotIn("data/reference/design-prof-2/pdfs/114-design-prof-2.pdf", manifest["files"])

    def test_06_build_subjects_preserves_reference_defaults(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            _write_json(
                root / "data" / "subjects.json",
                {
                    "schemaVersion": 1,
                    "subjects": [
                        {
                            "slug": "design-prof-2",
                            "nameZh": "專業科目(二)：設計實作",
                            "shortNameZh": "專二（實作科）",
                            "tcteCode": "4-07-2",
                            "kind": "reference",
                            "sortOrder": 20,
                            "availableYears": [114],
                            "questionCount": 99,
                        }
                    ],
                },
            )
            doc = build_subjects.build_subjects_doc(root)
            subj = doc["subjects"][0]
            self.assertEqual(subj["kind"], "reference")
            self.assertEqual(subj["availableYears"], [])
            self.assertEqual(subj["questionCount"], 0)


if __name__ == "__main__":
    unittest.main()
