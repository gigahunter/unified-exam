from __future__ import annotations

import hashlib
import json
import sys
import tempfile
import unittest
from pathlib import Path
from typing import Any

import jsonschema

TOOLS_DIR = Path(__file__).resolve().parent.parent
if str(TOOLS_DIR) not in sys.path:
    sys.path.insert(0, str(TOOLS_DIR))

import build_manifest
import validate_qbank


def _write_json(path: Path, data: Any) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    with path.open("w", encoding="utf-8", newline="\n") as fh:
        fh.write(json.dumps(data, ensure_ascii=False, indent=2) + "\n")


def _write_text(path: Path, text: str) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    with path.open("w", encoding="utf-8", newline="\n") as fh:
        fh.write(text)


def _manifest_entry(path: Path, kind: str) -> dict[str, Any]:
    raw = path.read_bytes()
    return {
        "kind": kind,
        "sha256": hashlib.sha256(raw).hexdigest(),
        "bytes": len(raw),
    }


def _create_base_repo(root: Path, *, include_manual: bool = True) -> dict[str, Any]:
    subjects_doc = {
        "schemaVersion": 1,
        "subjects": [
            {
                "slug": "chinese",
                "nameZh": "國文",
                "shortNameZh": "國文",
                "tcteCode": "0-01",
                "sortOrder": 1,
                "availableYears": [],
                "questionCount": 0,
            }
        ],
    }
    _write_json(root / "data" / "subjects.json", subjects_doc)
    if include_manual:
        _write_json(
            root / "data" / "manual" / "index.json",
            {
                "schemaVersion": 1,
                "chapters": [
                    {
                        "id": "getting-started",
                        "titleZh": "快速開始",
                        "file": "getting-started.md",
                        "order": 1,
                        "targetRoute": "/settings/group",
                    },
                    {
                        "id": "faq",
                        "titleZh": "常見問題（FAQ）",
                        "file": "faq.md",
                        "order": 2,
                        "targetRoute": None,
                    },
                ],
            },
        )
        _write_text(root / "data" / "manual" / "getting-started.md", "# 快速開始\n\n歡迎使用。\n")
        _write_text(root / "data" / "manual" / "faq.md", "# 常見問題\n\n無後端伺服器。\n")
    return build_manifest.build_manifest(
        root,
        bundle_version="2026.12.25.test",
        min_app_schema_version=10,
    )


def _load_manifest_schema() -> dict[str, Any]:
    return json.loads((TOOLS_DIR / "schemas" / "manifest.schema.json").read_text(encoding="utf-8"))


class ManualGatesTest(unittest.TestCase):
    def test_manual_valid_index_and_chapters_pass(self) -> None:
        schema = _load_manifest_schema()
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            manifest = _create_base_repo(root, include_manual=True)
            _write_json(root / "manifest.json", manifest)

            self.assertEqual(manifest["files"]["data/manual/index.json"]["kind"], "manual")
            self.assertEqual(manifest["files"]["data/manual/getting-started.md"]["kind"], "manual")
            self.assertEqual(manifest["files"]["data/manual/faq.md"]["kind"], "manual")
            self.assertNotIn("subject", manifest["files"]["data/manual/getting-started.md"])
            self.assertNotIn("year", manifest["files"]["data/manual/getting-started.md"])

            jsonschema.Draft7Validator(schema).validate(manifest)

            errors: list[str] = []
            validate_qbank.validate_manifest_and_files(
                root, schema, {"chinese"}, strict=True, errors=errors
            )
            validate_qbank.validate_manual_index(root, manifest["files"], errors)
            self.assertEqual(errors, [])

    def test_manual_a1_transition_guard_skips_unlisted_manual_only(self) -> None:
        schema = _load_manifest_schema()
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            manifest = _create_base_repo(root, include_manual=False)
            _write_json(root / "manifest.json", manifest)
            _write_text(root / "data" / "manual" / "getting-started.md", "# 快速開始\n")

            errors: list[str] = []
            validate_qbank.validate_manifest_and_files(
                root, schema, {"chinese"}, strict=True, errors=errors
            )
            self.assertEqual(errors, [])

            _write_text(root / "data" / "rogue.md", "# not allowed\n")
            errors = []
            validate_qbank.validate_manifest_and_files(
                root, schema, {"chinese"}, strict=True, errors=errors
            )
            self.assertTrue(any("data/rogue.md" in e for e in errors), errors)

    def test_manual_strict_catches_extra_unlisted_once_manual_in_manifest(self) -> None:
        schema = _load_manifest_schema()
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            manifest = _create_base_repo(root, include_manual=True)
            _write_json(root / "manifest.json", manifest)
            _write_text(root / "data" / "manual" / "extra.md", "# extra\n")

            errors: list[str] = []
            validate_qbank.validate_manifest_and_files(
                root, schema, {"chinese"}, strict=True, errors=errors
            )
            self.assertTrue(any("data/manual/extra.md" in e for e in errors), errors)

    def test_manual_rejects_md_outside_manual_directory(self) -> None:
        with self.assertRaises(ValueError):
            build_manifest.classify_file("data/notes.md")
        with self.assertRaises(ValueError):
            build_manifest.classify_file("data/manual/sub/chapter.md")

        schema = _load_manifest_schema()
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            manifest = _create_base_repo(root, include_manual=True)
            bad_path = root / "data" / "notes.md"
            _write_text(bad_path, "# rogue\n")
            manifest["files"]["data/notes.md"] = _manifest_entry(bad_path, "manual")
            _write_json(root / "manifest.json", manifest)

            errors: list[str] = []
            validate_qbank.validate_manifest_and_files(
                root, schema, {"chinese"}, strict=True, errors=errors
            )
            self.assertTrue(any("data/notes.md" in e for e in errors), errors)

            manifest["files"]["data/notes.md"] = _manifest_entry(bad_path, "reference")
            _write_json(root / "manifest.json", manifest)
            errors = []
            validate_qbank.validate_manifest_and_files(
                root, schema, {"chinese"}, strict=True, errors=errors
            )
            self.assertTrue(any("data/notes.md" in e for e in errors), errors)

    def test_manual_rejects_unknown_schema_version(self) -> None:
        for bad_version in (2, "1", True):
            with self.subTest(schemaVersion=bad_version):
                with tempfile.TemporaryDirectory() as tmp:
                    root = Path(tmp)
                    manifest = _create_base_repo(root, include_manual=True)
                    index_path = root / "data" / "manual" / "index.json"
                    doc = json.loads(index_path.read_text(encoding="utf-8"))
                    doc["schemaVersion"] = bad_version
                    _write_json(index_path, doc)

                    errors: list[str] = []
                    validate_qbank.validate_manual_index(root, manifest["files"], errors)
                    self.assertTrue(any("schemaVersion" in e for e in errors), errors)

    def test_manual_rejects_missing_chapter_file(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            manifest = _create_base_repo(root, include_manual=True)
            (root / "data" / "manual" / "faq.md").unlink()

            errors: list[str] = []
            validate_qbank.validate_manual_index(root, manifest["files"], errors)
            self.assertTrue(any("faq.md" in e and "不存在" in e for e in errors), errors)

    def test_manual_rejects_duplicate_id_and_order(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            manifest = _create_base_repo(root, include_manual=True)
            index_path = root / "data" / "manual" / "index.json"
            doc = json.loads(index_path.read_text(encoding="utf-8"))
            doc["chapters"][1]["id"] = doc["chapters"][0]["id"]
            doc["chapters"][1]["order"] = doc["chapters"][0]["order"]
            _write_json(index_path, doc)

            errors: list[str] = []
            validate_qbank.validate_manual_index(root, manifest["files"], errors)
            self.assertTrue(any("重複的 id" in e for e in errors), errors)
            self.assertTrue(any("重複的 order" in e for e in errors), errors)

    def test_manual_rejects_path_traversal_in_file_field(self) -> None:
        for bad_file in ("../secret.md", "sub/a.md", "UPPER.md"):
            with self.subTest(file=bad_file):
                with tempfile.TemporaryDirectory() as tmp:
                    root = Path(tmp)
                    manifest = _create_base_repo(root, include_manual=True)
                    index_path = root / "data" / "manual" / "index.json"
                    doc = json.loads(index_path.read_text(encoding="utf-8"))
                    doc["chapters"][0]["file"] = bad_file
                    _write_json(index_path, doc)

                    errors: list[str] = []
                    validate_qbank.validate_manual_index(root, manifest["files"], errors)
                    self.assertTrue(any("純檔名" in e for e in errors), errors)

    def test_manual_rejects_double_dollar_external_image_and_route_scheme(self) -> None:
        cases = [
            ("$$", "含公式 $$x+1$$ 內容。\n"),
            ("外部圖片", "![logo](https://example.com/pixel.png)\n"),
            ("外部圖片", '<img src="https://example.com/pixel.png" />\n'),
            ("route://", "請點 [這裡](route://today) 前往。\n"),
        ]
        for expected_kw, body in cases:
            with self.subTest(body=body.strip()):
                with tempfile.TemporaryDirectory() as tmp:
                    root = Path(tmp)
                    manifest = _create_base_repo(root, include_manual=True)
                    _write_text(root / "data" / "manual" / "getting-started.md", body)

                    errors: list[str] = []
                    validate_qbank.validate_manual_index(root, manifest["files"], errors)
                    self.assertTrue(any(expected_kw in e for e in errors), errors)


if __name__ == "__main__":
    unittest.main()
