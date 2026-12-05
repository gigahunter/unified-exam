# 題庫變更與勘誤紀錄（CHANGELOG）

本檔案記錄 `unified-exam` 題庫版本（`bundleVersion`）發布與歷屆試題勘誤明細。

## 勘誤與版本管理規範

為確保 App 端歷史作答紀錄（`attempts`）與錯題本（`wrong_answers`）之題目引用永不失效，本倉庫嚴格遵守以下原則：

1. **勘誤不換 ID：** 題幹錯字、排版修正、解析補充或圖片重裁，一律維持原本的確定性題目 ID（`{subject}-{year}-{num}` 或 `{subject}-{year}-{num}-s{n}`），不得更改或刪除舊 ID，亦絕不將已用過的 ID 重複指派給其他題目。
2. **答案修正須註記：** 若因 TCTE 官方公告疑義確認（`*-confirm.pdf`）或人工校對發現標準答案更正，須於原題目 JSON 保持同 ID 修正 `answer`、遞增 `revision`、填寫 `errataNote`，並於本 `CHANGELOG.md` 明確註記異動題目 ID、修正前後答案與依據來源。
3. **作廢題標記：** 若官方公告某題送分或停用，維持原 ID 並視情況標記 `isDeprecated: true` 與 `errataNote`，不可從陣列直接移除造成歷史紀錄斷鏈。

---

## [v2026.12.05.1] - 2026-12-05

### Added
- 初始化獨立公開題庫倉庫骨架（`README.md`、`CHANGELOG.md`、`.gitignore`）。
- 建立 `tools/RULES.md` 轉錄與裁圖規範、Python 依賴鎖定檔 `tools/requirements.txt` 及三份 JSON Schema（`manifest.schema.json`、`curriculum.schema.json`、`questions.schema.json`）。
- 建置 `tools/` 轉檔、300 DPI WebP 裁圖、Manifest 建置與嚴格驗證腳本，並啟用 GitHub Actions CI 驗證閘門（`.github/workflows/validate.yml`）。
