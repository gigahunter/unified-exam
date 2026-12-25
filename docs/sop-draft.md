# 統測題庫擴充協作者 SOP 草稿（Wave 1）

本文件為 `24-06`（Wave 1）執行期間累積之實務 SOP 草稿，供 Phase 25 `MANUAL-02` 正式成文使用。所有步驟皆遵循 `tools/RULES.md` 與專案安全守衛（D-37、A1、A2）。

## 一、環境準備

- Python 執行環境：本機 Python 3.9.13 / CI Python 3.12，所有 `.py` 腳本須含 `from __future__ import annotations` 並維持 Python 3.9 相容語法。
- 必裝套件：`pypdf`、`PyMuPDF`（`fitz`）、`Pillow`、`jsonschema`。
- 內容倉庫：`R:/unified-exam`（`main` 分支；勿提交 `.planning/` 或 `clean.bat`）。
- AI 補充題工具：`tools/ai_batch_cli/`（供 `source: "ai_generated"` 補充題使用；官方歷屆試題轉錄仍以 `extract_tcte.py`＋`crop_figures.py`＋人工／視覺校對為主）。若載入 `ai_env.local.ps1`，切勿於日誌、commit 或報告輸出 API key。

## 二、課綱世代邊界（Locked Override）

- **110 學年度統一不做（非 108 課綱）**：Wave 1 及後續群類波次僅建置 **111–114 學年度**（`curriculumGeneration: "108"`、`appliesToYears: [111, 112, 113, 114]`）。
- 不下載、不建立 110 試題、答案鍵、藍圖、課綱或 `design-prof-2` 參考資料。

## 三、官方試題與課綱來源核實（Wave 1 實測）

| 科目 slug | 官方代碼 | 官方科目名稱（111–114） | 題數／配分 | TCTE 檔名樣式 |
|---|---|---|---|---|
| `math-a` | `4-00-MA` | 數學(A) | 25 題 × 4 分 = 100 分，80 分鐘，單選 | `{year}-4y-00-ma` |
| `math-c` | `4-00-MC` | 數學(C) | 25 題 × 4 分 = 100 分，80 分鐘，單選 | `{year}-4y-00-mc` |
| `hosp-prof-1` | `4-17-1` | 專業科目(一)：觀光餐旅業導論 | 50 題 × 2 分 = 100 分，100 分鐘，單選 | `{year}-4y-17-1` |
| `hosp-prof-2` | `4-17-2` | 專業科目(二)：餐飲服務技術、飲料實務 | 50 題 × 2 分 = 100 分，100 分鐘，單選 | `{year}-4y-17-2` |
| `design-prof-1` | `4-07-1` | 專業科目(一)：色彩原理、造形原理、設計概論 | 50 題 × 2 分 = 100 分，100 分鐘，單選 | `{year}-4y-07-1` |
| `design-prof-2` | `4-07-2` | 專業科目(二)：基本設計實習、繪畫基礎實習、基礎圖學實習（術科） | 2 大題（60 + 40 = 100 分），`kind: "reference"` | `{year}-4y-07-2` |

### 實測踩坑紀錄

1. **學習指引檔名世代差異：** 113–114 為 `{code}-guide.pdf`（另附 `-feature.pdf`），111–112 為 `{code}-LearnGuide.pdf`。`tools/extract_tcte.py` 已補 fallback。
2. **三字母連寫複數答案：** `112-4y-17-1` 第 25 題標準答案為 `ACD`（無分隔符）。原本 `parse_standard_answers` 僅允許 1–2 字母連寫導致漏抓，已修正為 `[A-D]{1,4}`。
3. **官方疑義送分與複選：**
   - `111-4y-17-1` Q31：`A` 或 `C` 皆可
   - `112-4y-17-1` Q25：`A` 或 `C` 或 `D` 皆可
   - `111-4y-17-2` Q47：`A` 或 `D` 皆可
   - `114-4y-17-2` Q2：官方變更為「送分」（轉錄時須填 `errataNote`，以配合 `validate_qbank.py` `verify_tcte_answers` 放行規則）。
4. **康熙部首字元：** `114-4y-07-2.pdf` 抽取文字含康熙部首（如 `年`、`度`、`不`），轉錄前應執行 `unicodedata.normalize('NFKC', text)`。
5. **內嵌影像密度差異：** `design-prof-1` 114 試題本偵測到 898 張內嵌影像（多為切片／裝飾元素），裁圖必須以整題頁面渲染裁切，避免誤用原始內嵌小圖。
6. **設計群專二官方評閱指標備註：** Task 1 鎖定採試題本內之「製作規定與配分說明」轉錄至 `rubrics/{year}.json`；另於 TCTE 官網發現通則文件 `index.php?mod=TVETest/desel/dn/desel_DESIGN/fn/設計群專業科目(二)「基本設計實習、繪畫基礎實習」評閱指標.pdf`，留供後續審閱決定是否補充收錄。
7. **設計群專二佳作圖冊（A2）：** 官方無公開佳作圖冊，`galleries/{year}.json` 一律維持 `items: []`，嚴禁抓取或收錄任何非官方第三方學生作品。

## 四、D-37 標準答案 PDF 隔離與稽核流程

1. 試題本 PDF 可入 repo：`data/papers/{subject}/{year}/{code}.pdf`（`design-prof-2` 入 `data/reference/design-prof-2/pdfs/`）。
2. 標準答案 PDF（`*-standard.pdf`）**僅下載至本機** `tools/.cache_pdfs/{year}/`（`.gitignore` 阻擋）。
3. 每次新增前必驗：
   - `git check-ignore data/papers/{subject}/{year}/{code}-standard.pdf`
   - `git ls-files '*standard.pdf'`（輸出必須為空）
4. 計算本機 SHA-256 並登記至 `tools/key_audit_log.csv`；**未經獨立人工隨機抽查 5 題前**，`result` 與 `auditor` 須誠實標記 `pending_human_audit` / `pending`，絕不可偽造 `pass`。

## 五、課綱索引與課綱建檔流程

1. 官方考試大綱來源：`https://www.tcte.edu.tw/doc/115Range_4y/`（`115-4y-{00-ma,00-mc,17-1,17-2,07-1}-range.pdf`）。
2. `data/curriculum-index/{subject}.json`（CI-only，不進 manifest）：
   - 共同科使用 kebab-case 代碼（如 `math-a-1-1`）。
   - 專業科使用五段式代碼（如 `餐旅-專-觀光-A-a`、`餐旅-專-餐服-A-a`、`餐旅-專-飲料-A-a`、`設計-專-色彩-A-a`、`設計-專-造形-A-a`、`設計-專-設概-A-a`）。
   - 必填 `curriculumGeneration: "108"`、`generation: "108"`、`appliesToYears: [111, 112, 113, 114]`。
3. `data/curriculum/{subject}.json`：覆蓋 100% 索引條目，無 `$$` 定界符。
   - **目前狀態：** Wave 1 五科已建立官方大綱結構骨架（235 條官方學習重點 100% 對應），完整教學詳解文字待後續批次深化。

## 六、實作科參考資料（`data/reference/`）建檔流程

目錄結構（`design-prof-2`）：

- `pdfs/{year}-4y-07-2.pdf`（官方試題本副本）
- `index.json`（`docType: "index"`、`noticeText: "實作科，不提供作答"`）
- `booklets/{year}.json`（`docType: "booklet"`，結構化轉錄題目、製作規格與參考圖）
- `rubrics/{year}.json`（`docType: "rubric"`，僅轉錄官方試題本「製作規定與配分說明」）
- `galleries/{year}.json`（`docType: "gallery"`，`items: []`）
- `images/{year}/*.webp`（純白 RGB 底、WebP 壓縮，每張嚴格 `≤ 512,000 bytes`，JSON 精確紀錄 `width`、`height`、`bytes`、`sha256`）

`design-prof-2` 試題本內未印製 `durationMinutes`，故誠實填入 `null`。

## 七、驗證與 A1 發布守衛

1. 單獨驗證非 manifest 結構時可執行：
   `python tools/validate_qbank.py --coverage-report`
2. 嚴格全掃驗證：
   `python tools/validate_qbank.py --strict --coverage-report`
3. **A1 發布守衛：** 在 Wave 1 全部 20 份題庫試卷（800 題＋300 DPI 圖表＋答案鍵＋藍圖＋人審抽查）補齊、通過 `--strict --coverage-report` 零 error、且確認 App v10 已就緒發布之前：
   - **禁止**將含 `groups.json` / `reference/` 的 `manifest.json` 推送至遠端 `main`。
   - 就緒後方執行：`python tools/build_manifest.py --bundle-version 2026.12.24.w1 --min-app-schema-version 10`。
   - Wave 1 已於 App v10 就緒後推送（`dede9f6..9b5837b`，含 `design-prof-2` TCTE「基本設計實習、繪畫基礎實習」評閱指標 PDF 轉錄）。

---

## 八、Wave 2（工業核心群 `01`/`03`/`04`＋跨考 `51`）補充紀錄

### 官方試題與共用專一核實（僅 111–114，108 課綱）

| 科目 slug | 官方代碼 | 官方科目名稱（111–114） | 題數／配分 | TCTE 檔名樣式 |
|---|---|---|---|---|
| `mach-prof-1` | `4-01-1` | 專業科目(一)：機件原理、機械力學 | 40 題 × 2.5 分 = 100 分，100 分鐘，單選 | `{year}-4y-01-1` |
| `mach-prof-2` | `4-01-2` | 專業科目(二)：機械製造、機械基礎實習、機械製圖實習 | 50 題 × 2 分 = 100 分，100 分鐘，單選 | `{year}-4y-01-2` |
| `ee-prof-1` | `4-04-1` | 專業科目(一)：基本電學、基本電學實習、電子學、電子學實習（03/04 共用） | 50 題 × 2 分 = 100 分，100 分鐘，單選 | `{year}-4y-04-1` |
| `ee-elec-prof-2` | `4-03-2` | 專業科目(二)：電工機械、電工機械實習 | 50 題 × 2 分 = 100 分，100 分鐘，單選 | `{year}-4y-03-2` |
| `ee-info-prof-2` | `4-04-2` | 專業科目(二)：微處理機、數位邏輯設計、程式設計實習 | 50 題 × 2 分 = 100 分，100 分鐘，單選 | `{year}-4y-04-2` |

- **共用專一核實（D-24-15）**：111–114 皆無 `{year}-4y-03-1.pdf`；`{year}-4y-04-1.pdf` 封面均載明「電機與電子群電機類／資電類」共用 → 統一採用單一來源 slug `ee-prof-1`，跨考群 `51` 直接引用 `["chinese", "english", "math-c", "ee-prof-1", "ee-elec-prof-2", "ee-info-prof-2"]`，零檔案複製。
- **獨立 `bundleVersion`**：`2026.12.24.w2`（`--min-app-schema-version 10`）。

### Wave 2 實測踩坑與驗證經驗

1. **向量工程圖／電路圖裁切**：工業群試卷大多僅含 2 張內嵌點陣圖（多數製圖與電路為 PDF 向量繪圖），必須採 **300 DPI 整頁渲染 PNG → 聯絡表二次目視複檢 → 純白 RGB 底 16 px 留白無損 WebP**；裁圖邊界常出現零高度線段（接地符號、電源線）或鄰近選項弧線殘影，須特別目視複核。
2. **Schema `imageRef` 欄位**：`tools/schemas/questions.schema.json` 中 `imageRef` 設 `additionalProperties: false` 且不含 `bytes` 欄位（`reference.schema.json` 才含 `bytes`）。
3. **學習指引舊代碼映射**：111–114 部分 `-LearnGuide.pdf` / `-guide.pdf` 使用舊前綴（如 `機械-實-機實-*`、`電電-實-基電-*`、`電電-實-電子-*`、`電電-技-電機III-*`），轉錄時須依學習重點標題映射至 `data/curriculum/{subject}.json` 權威代碼（`機械-實-基實-*`、`電電-實-基電實-*`、`電電-實-電子實-*`、`電機-實-電工實-*`）。
4. **雙重驗算策略**：電學／力學計算題以 Python／SymPy 驗算；資電類 `ee-info-prof-2` 之 C/C++ 程式題直接以 `gcc`/`g++` 實機編譯執行核對。
5. **官方複數答案／送分題清單（Wave 2）**：
   - `mach-prof-1` 111 Q40：官方送分（`"40": ["A","B","C","D"]`＋`errataNote`）
   - `mach-prof-2` 111 Q28(`["A","B"]`)、Q33(`["B","C"]`)、Q35(`["C","D"]`)、Q44(`["A","B"]`)、Q45(`["B","C"]`)；Q48 公告更正為 `A`
   - `mach-prof-2` 114 Q26：官方送分（`"26": ["A","B","C","D"]`＋`errataNote`）
   - `ee-elec-prof-2` 112 Q8：官方送分（`"8": ["A","B","C","D"]`＋`errataNote`）
   - `ee-info-prof-2` 112 Q3：複數答案（`"3": ["A","C"]`＋`errataNote`）
6. **人工抽查紀錄**：Wave 2 新增 20 筆 SHA-256 已登記 `tools/key_audit_log.csv`（總計 65 列，40 列待獨立人工 5 題抽查）。
