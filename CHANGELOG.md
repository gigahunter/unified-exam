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

---

## [v2026.12.06.1] - 2026-12-06

### Added
- 登錄商管群 5 科索引（`data/subjects.json`）與依 108 課綱＋歷屆學習內容代碼細化之 `ba-prof-2` 13 章節知識點（`data/curriculum/ba-prof-2.json`）。
- 完成 `ba-prof-2` 113 學年度（`113-4y-09-2`，50 題＋4 張 300 DPI 白底 WebP 圖檔）與 114 學年度（`114-4y-09-2`，50 題＋3 張 300 DPI 白底 WebP 圖檔）PoC 數位化，全數通過 `validate_qbank.py --strict --require-tcte` 標準答案與雜湊驗證。
- 新增 `tools/poc_metrics.csv` 記錄兩卷 5 階段實測轉檔工時與產出體積。

---

## [v2026.12.11.1] - 2026-12-11

### Added
- 新增國文與英文章節要點課綱：`data/curriculum/chinese.json`（14 章 42 知識點）與 `data/curriculum/english.json`（11 章 34 知識點）。章節依教材內容組織（D-33，不遷就共同科目大綱主題邊界）；每章 `summaryMd` 要點、每知識點 `contentMd` 含定義／要點表格／常見考法／易錯警示，遵守 RULES.md 格式規則。
- 知識點 `tcteCodes` 全數對齊課綱 index codes（chinese 23/23、english 45/45 有筆記，Gate1 referential integrity 硬擋）；統測寫作測驗與英文非選作答技巧等內容型知識點無單一對應大綱條目，依 D-34 原則 `tcteCodes` 留空。
- 兩檔收錄 manifest（`kind: curriculum`）；`minAppSchemaVersion` 維持 2（純 curriculum 批次，D-32——舊版 App 無需更新即可於 /study 瀏覽章節要點）。
- 新增人工校對工作表 `tools/fixtures/proofread/curriculum-proofread-10-07.md`（逐章 KP 數／tcteCodes 引用／內容摘要＋5 項校對旗標＋executor 複核修正紀錄；人工逐章校對為最終閘，T-10-17）。
