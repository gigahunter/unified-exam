# 統測題庫建檔協作者操作手冊（COLLABORATOR-SOP）

本文件為 `unified-exam` 內容倉庫之正式建檔協作者標準作業程序（SOP），整合 Wave 1（`24-06`）與 Wave 2（`24-07`）實測草稿而成，並取代已移除之 `docs/sop-draft.md`（單一事實來源）。

- **轉錄、裁圖與答案鍵稽核機械規格附件：** [`tools/RULES.md`](../tools/RULES.md)（SOP 為流程文件，`RULES.md` 為技術規格，兩者分層引用、不互吞）。
- **版權聲明與侵權下架管道：** [`NOTICE`](../NOTICE)。
- **勘誤與版本歷史：** [`CHANGELOG.md`](../CHANGELOG.md)。
- **權威 JSON Schema 目錄：** [`tools/schemas/`](../tools/schemas/)（本文件不複製完整 schema 本體）。

> **併發基準紀錄（2026-12-25）：** 整併前已核對 `git status` 與 `git log -n 5`（最新提交 `b3d3046` 為 Wave 3 `24-08` 歸檔 111–114 試題本與課綱建檔，未改動 `docs/sop-draft.md`）。草稿中 Wave 1 與 Wave 2 全部表格與踩坑紀錄皆已完整併入本文件。

---

## 紅線清單（所有協作者開工前必讀）

1. **標準答案 PDF 任何路徑皆嚴禁入庫（D-37）：**
   - 試題本 PDF 依《著作權法》第 9 條第 1 項第 5 款可入 repo（`data/papers/` 或 `data/reference/*/pdfs/`）。
   - 標準答案 PDF（`*-standard.pdf`）**不在免責範圍內**，僅可下載至本機 `tools/.cache_pdfs/{year}/`（已 `.gitignore`），並受 `.gitignore` 之 `data/papers/**/*-standard.pdf` 與 `data/reference/**/*-standard.pdf` 雙重阻擋。
   - 本機 SHA-256 雜湊值須登記至 `tools/key_audit_log.csv`；未經獨立人工隨機抽查 5 題前，`result` 與 `auditor` 必須誠實標記 `pending_human_audit` / `pending`。
2. **API Key 絕不寫進任何檔案與 Commit：**
   - 禁止將真實金鑰寫入程式碼、設定檔、日誌、報告、PR 描述或對話紀錄。
   - 本機環境變數設定檔（如 `tools/ai_batch/ai_env.local.ps1`）已納入 `.gitignore`，僅供本機執行使用；切勿以 `git add -f` 強制暫存。
3. **轉載標示原則與下架管道（見 [`NOTICE`](../NOTICE)）：**
   - 術科評閱指標、佳作圖錄與國文寫作佳作等非試題免責內容，著作權歸原權利人所有，必須完整標示年度、`sourceLabel`/`copyrightNote` 與 `sourceUrl`。
   - 若接獲權利人透過 GitHub Issue `[Takedown / 下架通知]` 通報，須依 `NOTICE` 儘速移除受影響檔案並重算 `manifest.json`。

---

## 1. 總覽與倉庫地圖（`overview`）

本倉庫讀者為**建檔協作者**，因此本文照實使用內部 TCTE 官方科目代碼、科目 `slug` 與 schema 欄位名稱（與考生使用手冊「隱藏內部代碼」之定位區隔）。

### 內容倉庫目錄地圖

```text
unified-exam/
├── data/
│   ├── groups.json                 # 統測群類與科目映射清單（v10 App 動態消費）
│   ├── subjects.json               # 動態權威科目清單（含題數與 availableYears）
│   ├── curriculum-index/           # 課綱索引（CI-only，不進 manifest）
│   ├── curriculum/                 # 課綱學習重點與章節（進 manifest）
│   ├── papers/{subject}/{year}/    # 官方試題本 PDF（禁止放 *-standard.pdf）
│   ├── questions/{subject}/        # 歷屆試題 {year}.json 與 ai-supplement.json
│   ├── answer-keys/{subject}/      # 答案鍵 {year}.json（僅鍵值與 provenance，不含 PDF）
│   ├── blueprints/{subject}/       # 藍圖 {year}.json
│   ├── writing/chinese.json        # 國文寫作測驗題目、評分說明與佳作
│   ├── reference/{subject}/        # 術科實作科參考資料（如 design-prof-2）
│   ├── manual/                     # 考生使用手冊 index.json 與 7 章繁中 .md
│   └── ai-batches/{batchId}/       # AI 補充題稽核報告（repo-only，不進 manifest）
├── assets/
│   └── images/{subject}/{year}/    # 300 DPI 轉裁純白底 WebP 題目圖檔
├── docs/
│   └── COLLABORATOR-SOP.md         # 本文件（唯一協作者 SOP）
├── tools/
│   ├── RULES.md                    # 轉錄、裁圖、非選題與抽查技術規範附件
│   ├── requirements.txt            # Python 驗證與 PDF 工具相依套件
│   ├── schemas/                    # JSON Schema 單一事實來源
│   ├── extract_tcte.py             # TCTE 試題／學習指引抽取工具
│   ├── crop_figures.py             # 300 DPI 向量裁圖與 WebP 壓縮工具
│   ├── build_subjects.py           # 科目清單建置工具
│   ├── build_manifest.py           # manifest.json 與 SHA-256 產生工具
│   ├── validate_qbank.py           # CI 品質閘驗證器（--strict / --coverage-report）
│   ├── key_audit_log.csv           # 標準答案 SHA-256 與 5 題人工抽查紀錄
│   ├── poc_metrics.csv             # 單卷轉錄工時與體積紀錄
│   ├── tests/                      # Python 品質閘單元測試（unittest）
│   └── ai_batch/                   # Dart thin runner 批次 AI 補充題產線（消費 exam-packages）
├── manifest.json                   # App 增量下載與 SHA-256 清單
├── NOTICE                          # 著作權、轉載原則與下架通知管道
└── CHANGELOG.md                    # 版本發布與勘誤明細
```

> **工作區紀律：** 切勿將本機 `.planning/`、`clean.bat`、未追蹤 `tools/.cache_pdfs/` 或 `tools/ai_batch/ai_env.local.ps1` 提交至 `main`。

---

## 2. 環境建置（`environment`）

假設新協作者為**零基線環境**（Windows PowerShell `pwsh` 範例，macOS/Linux 可對應調整路徑與啟用指令）。以下指令可依序複製貼上，一路跑到第一次 `validate_qbank.py --strict --coverage-report` 全綠。

### 2.1 Clone 倉庫並安裝 Python 環境

需求：Python **3.9+**（本機開發實測 `3.9.13`）或 **3.12**（CI 環境）。所有 `.py` 腳本須保留 `from __future__ import annotations` 並維持 Python 3.9 相容語法。

```powershell
# 1. Clone 內容倉庫（若需執行 tools/ai_batch，請一併於同層並排放置 exam-packages）
git clone https://github.com/gigahunter/unified-exam.git
cd unified-exam

# 2. 建立並啟用虛擬環境
python -m venv .venv
.\.venv\Scripts\Activate.ps1

# 3. 安裝必要套件（pymupdf、pillow、jsonschema、pypdf，版本條件已鎖定於 requirements.txt）
python -m pip install --upgrade pip
pip install -r tools/requirements.txt
```

- **裁圖工具說明：** `tools/crop_figures.py` 依賴 `pymupdf`（`fitz`）以 300 DPI 光柵化 PDF 向量圖表，並透過 `pillow` 合成純白 RGB 底與編碼 WebP。不需額外安裝外部系統執行檔；如要核對 C/C++ 程式題輸出，建議本機選裝 `gcc`/`g++`。

### 2.2 第一次驗證（確認零錯誤綠燈）

```powershell
# 執行 Python 品質閘單元測試
python -m unittest discover -s tools/tests -p 'test_*.py' -v

# 執行嚴格模式全掃與覆蓋率報告
python tools/validate_qbank.py --strict --coverage-report
```

看到所有單元測試 `OK` 且 `validate_qbank.py` 正常結束（exit code `0`），即代表本機建檔驗證環境就緒。

### 2.3 設定 Dart SDK 與 AI 批次出題工具（僅產製 AI 補充題需要）

需求：Dart SDK **`^3.13.0`**（對應 `tools/ai_batch/pubspec.yaml`）。若僅進行官方歷屆試題轉錄，可跳過本節。

```powershell
# 1. 確認 Dart 版本
dart --version

# 2. 進入 AI thin runner 目錄並取得相依套件
#    （目前採並排本地路徑 ../../../exam-packages/packages/...；未來發布 private repo 後改用 git+tag）
cd tools/ai_batch
dart pub get

# 3. 複製環境變數範本（或參考 exam-packages/packages/exam_content_tools/example/ai_env.example.ps1）為 gitignored 本機檔（切勿提交 ai_env.local.ps1）
Copy-Item ai_env.example.ps1 ai_env.local.ps1

# 4. 依提示安全輸入金鑰（預設 Scope 為 User，或加 -Scope Process 僅限當前工作階段）
.\ai_env.local.ps1 -Scope Process

# 5. 確認 CLI 說明可用
dart run bin/ai_batch.dart --help

# 返回倉庫根目錄
cd ..\..
```

> **安全性確認：** `tools/ai_batch/ai_env.local.ps1` 已被 `.gitignore` 忽略（規則 `tools/ai_batch/*.local.ps1`）。若要驗證：`git check-ignore tools/ai_batch/ai_env.local.ps1`。

> **三倉庫並排本地開發約定：** 若需同時修改共用套件、App 與內容倉庫，建議於同一上層目錄並排 clone：
>
> ```text
> R:/
> ├── exam-packages/    # 純 Dart workspace（exam_core / exam_data / exam_content_tools / ai_question_validation，目前本地模式／未來 private repo）
> ├── UnifiedExam/      # 主 App 倉庫（本地開發可用 pubspec_overrides.yaml 指向 ../exam-packages/...）
> └── unified-exam/     # 內容倉庫（tools/ai_batch 透過 pubspec_overrides.yaml 指向 ../../../exam-packages/...）
> ```

---

## 3. 新群類接入流程（`onboarding`）

### 3.1 課綱世代邊界（Locked Override）

- **110 學年度統一不做（非 108 課綱）：** Wave 1 及後續新增群類波次僅建置 **111–114 學年度**（`curriculumGeneration: "108"`、`appliesToYears: [111, 112, 113, 114]`）。
- 不下載、不建立 110 試題、答案鍵、藍圖、課綱或 `design-prof-2` 參考資料。
- 商管群既有之 110 學年度資料維持原狀，相關規則見 [`tools/RULES.md`](../tools/RULES.md) 第七節。

### 3.2 標準接入步驟

1. **TCTE 簡章與科目代碼核實：** 下載並核對 111–114 學年度官方試題本 PDF 封面名稱、題數、配分、作答時長與共用專一科目情形。確認 `*-standard.pdf` **僅存於 `tools/.cache_pdfs/{year}/`**，試題本 PDF 歸檔至 `data/papers/{subject}/{year}/`。
2. **登記 `data/groups.json`：** 新增群類與跨考群對應科目 `slug` 陣列（共用科目單一來源、零複製），遵守 [`tools/schemas/groups.schema.json`](../tools/schemas/groups.schema.json)。
3. **建立課綱索引與課綱：**
   - 官方考試大綱來源：`https://www.tcte.edu.tw/doc/115Range_4y/`。
   - `data/curriculum-index/{subject}.json`（CI-only，不進 manifest）：共同科採 kebab-case 代碼（如 `math-a-1-1`）；專業科採五段式代碼（如 `餐旅-專-觀光-A-a`、`設計-專-色彩-A-a`），必填 `curriculumGeneration: "108"`、`generation: "108"`、`appliesToYears: [111, 112, 113, 114]`。
   - `data/curriculum/{subject}.json`：100% 覆蓋索引條目，禁含 `$$` 定界符。
4. **建置藍圖與答案鍵：** 產出 `data/blueprints/{subject}/{year}.json` 與 `data/answer-keys/{subject}/{year}.json`；計算本機 `*-standard.pdf` SHA-256 並登記至 `tools/key_audit_log.csv`（人工獨立抽查前標記 `pending_human_audit` / `pending`）。
5. **實作科參考資料（若該群類含術科實作考科，如 `design-prof-2`）：** 建立 `data/reference/{subject}/`：
   - `pdfs/{year}-4y-07-2.pdf`（官方試題本副本）
   - `index.json`（`docType: "index"`、`noticeText: "實作科，不提供作答"`）
   - `booklets/{year}.json`（`docType: "booklet"`；試題本未印製 `durationMinutes` 時誠實填 `null`）
   - `rubrics/{year}.json`（`docType: "rubric"`，僅轉錄官方「製作規定與配分說明」或官方評閱指標 PDF）
   - `galleries/{year}.json`（`docType: "gallery"`，無官方公開佳作圖冊時一律維持 `items: []`，嚴禁抓取第三方學生作品）
   - `images/{year}/*.webp`（純白 RGB 底、WebP 壓縮、單張 `<= 512,000 bytes`，JSON 精確紀錄 `width`、`height`、`bytes`、`sha256`）
6. **波次驗證與發布：** 通過 `python tools/validate_qbank.py --strict --coverage-report` 零錯誤，且確認目標 App 版本支援後，才執行 `python tools/build_manifest.py --bundle-version <版本> --min-app-schema-version <版本>` 並推送。

### 3.3 Wave 1 核實表（數學 A/C、餐旅群、設計群，111–114）

| 科目 slug | 官方代碼 | 官方科目名稱（111–114） | 題數／配分 | TCTE 檔名樣式 |
|---|---|---|---|---|
| `math-a` | `4-00-MA` | 數學(A) | 25 題 × 4 分 = 100 分，80 分鐘，單選 | `{year}-4y-00-ma` |
| `math-c` | `4-00-MC` | 數學(C) | 25 題 × 4 分 = 100 分，80 分鐘，單選 | `{year}-4y-00-mc` |
| `hosp-prof-1` | `4-17-1` | 專業科目(一)：觀光餐旅業導論 | 50 題 × 2 分 = 100 分，100 分鐘，單選 | `{year}-4y-17-1` |
| `hosp-prof-2` | `4-17-2` | 專業科目(二)：餐飲服務技術、飲料實務 | 50 題 × 2 分 = 100 分，100 分鐘，單選 | `{year}-4y-17-2` |
| `design-prof-1` | `4-07-1` | 專業科目(一)：色彩原理、造形原理、設計概論 | 50 題 × 2 分 = 100 分，100 分鐘，單選 | `{year}-4y-07-1` |
| `design-prof-2` | `4-07-2` | 專業科目(二)：基本設計實習、繪畫基礎實習、基礎圖學實習（術科） | 2 大題（60 + 40 = 100 分），`kind: "reference"` | `{year}-4y-07-2` |

### 3.4 Wave 2 核實表（工業核心群 `01`/`03`/`04`＋跨考 `51`，111–114）

| 科目 slug | 官方代碼 | 官方科目名稱（111–114） | 題數／配分 | TCTE 檔名樣式 |
|---|---|---|---|---|
| `mach-prof-1` | `4-01-1` | 專業科目(一)：機件原理、機械力學 | 40 題 × 2.5 分 = 100 分，100 分鐘，單選 | `{year}-4y-01-1` |
| `mach-prof-2` | `4-01-2` | 專業科目(二)：機械製造、機械基礎實習、機械製圖實習 | 50 題 × 2 分 = 100 分，100 分鐘，單選 | `{year}-4y-01-2` |
| `ee-prof-1` | `4-04-1` | 專業科目(一)：基本電學、基本電學實習、電子學、電子學實習（03/04 共用） | 50 題 × 2 分 = 100 分，100 分鐘，單選 | `{year}-4y-04-1` |
| `ee-elec-prof-2` | `4-03-2` | 專業科目(二)：電工機械、電工機械實習 | 50 題 × 2 分 = 100 分，100 分鐘，單選 | `{year}-4y-03-2` |
| `ee-info-prof-2` | `4-04-2` | 專業科目(二)：微處理機、數位邏輯設計、程式設計實習 | 50 題 × 2 分 = 100 分，100 分鐘，單選 | `{year}-4y-04-2` |

- **共用專一核實（D-24-15）：** 111–114 皆無 `{year}-4y-03-1.pdf`；`{year}-4y-04-1.pdf` 封面皆載明「電機與電子群電機類／資電類」共用 → 統一採用單一來源 slug `ee-prof-1`，跨考群 `51` 直接引用 `["chinese", "english", "math-c", "ee-prof-1", "ee-elec-prof-2", "ee-info-prof-2"]`，零檔案複製。
- **Wave 1 / Wave 2 `bundleVersion`：** Wave 1 為 `2026.12.24.w1`（`--min-app-schema-version 10`；已於 App v10 就緒後推送，含 `design-prof-2` 評閱指標 PDF 轉錄）；Wave 2 為 `2026.12.24.w2`（`--min-app-schema-version 10`）。

### 3.5 Wave 1 & Wave 2 實測踩坑紀錄

1. **學習指引檔名世代差異：** 113–114 為 `{code}-guide.pdf`（另附 `-feature.pdf`），111–112 為 `{code}-LearnGuide.pdf`；`tools/extract_tcte.py` 已補 fallback。
2. **三字母連寫複數答案：** `112-4y-17-1` Q25 標準答案為 `ACD`（無分隔符）；`parse_standard_answers` 已修正為 `[A-D]{1,4}`。
3. **官方疑義送分與複選清單（須填 `errataNote` 配合 `verify_tcte_answers` 放行）：**
   - Wave 1：`111-4y-17-1` Q31（`A`/`C`）、`112-4y-17-1` Q25（`A`/`C`/`D`）、`111-4y-17-2` Q47（`A`/`D`）、`114-4y-17-2` Q2（官方變更送分）。
   - Wave 2：`mach-prof-1` 111 Q40（送分 `["A","B","C","D"]`）；`mach-prof-2` 111 Q28(`["A","B"]`)、Q33(`["B","C"]`)、Q35(`["C","D"]`)、Q44(`["A","B"]`)、Q45(`["B","C"]`)、Q48（更正為 `A`）；`mach-prof-2` 114 Q26（送分）；`ee-elec-prof-2` 112 Q8（送分）；`ee-info-prof-2` 112 Q3（`["A","C"]`）。
4. **康熙部首字元：** `114-4y-07-2.pdf` 抽取文字含康熙部首（如 `年`、`度`、`不`），轉錄前應執行 `unicodedata.normalize('NFKC', text)`。
5. **內嵌影像密度差異與向量工程圖／電路圖：** `design-prof-1` 114 試題本含 898 張切片／裝飾小圖，工業群試卷大多僅含 2 張點陣圖（製圖與電路多為 PDF 向量繪圖）；一律採 **300 DPI 整頁渲染 PNG → 聯絡表二次目視複檢 → 純白 RGB 底 16 px 留白無損 WebP**，並特別目視複核接地符號、電源線與鄰近選項弧線殘影。
6. **Schema `imageRef` 差異：** `tools/schemas/questions.schema.json` 中 `imageRef` 設 `additionalProperties: false` 且**不含** `bytes` 欄位（`reference.schema.json` 才含 `bytes`）。
7. **學習指引舊代碼映射：** 111–114 部分 `-LearnGuide.pdf` / `-guide.pdf` 使用舊前綴（如 `機械-實-機實-*`、`電電-實-基電-*`、`電電-實-電子-*`、`電電-技-電機III-*`），轉錄時須依學習重點標題映射至 `data/curriculum/{subject}.json` 權威代碼（`機械-實-基實-*`、`電電-實-基電實-*`、`電電-實-電子實-*`、`電機-實-電工實-*`）。
8. **雙重驗算策略：** 電學／力學計算題以 Python／SymPy 驗算；資電類 `ee-info-prof-2` 之 C/C++ 程式題直接以 `gcc`/`g++` 實機編譯執行核對。
9. **設計群專二佳作圖冊（A2）：** 官方無公開佳作圖冊，`galleries/{year}.json` 一律維持 `items: []`，嚴禁抓取或收錄非官方第三方學生作品。

---

## 4. 逐題與非選題規範（`question-spec`）

本節提供**建檔者視角操作規範**；完整欄位型別、正則與必填定義請直接查閱 [`tools/schemas/`](../tools/schemas/) 與 [`tools/RULES.md`](../tools/RULES.md)（單一事實來源，不於此複製 schema 本體）。

- 單選題、`imageRef`、跨頁題組縫合、貨幣 `$` 保留與禁止 `$$` 規則：詳見 `tools/RULES.md` 第一至五節及 `tools/schemas/questions.schema.json`。
- 非選題三型（`fill_blank` / `reorder` / `translate`）須宣告檔案頂層 `schemaVersion: 2`，採 `nc-form` ID（`{subject}-{year}-nc{sectionNumber}-{questionNumber}`）、`options: []` 並填入 `payload`。以下為最小可用 JSON 範例：

### 4.1 填充題（`fill_blank`）

每格一個獨立作答單位；官方公告多個可接受答案須全數列入 `payload.acceptableAnswers`，`answer` 填正規化主答案（`acceptableAnswers[0]`）。

```json
{
  "id": "english-111-nc1-1",
  "subject": "english",
  "year": 111,
  "questionNumber": 1,
  "sectionNumber": 1,
  "type": "fill_blank",
  "chapterId": "english:non-choice-skills",
  "topicTags": ["english:non-choice-skills:fill-blank"],
  "tcteLearningCodes": ["english-1-3-3"],
  "stemMd": "This m ①____ is assigned to people.\n\n（本題作答格：①）",
  "options": [],
  "payload": {
    "acceptableAnswers": ["mission"]
  },
  "answer": "mission",
  "explanationMd": "中文提示對應 m 開頭名詞 mission。",
  "images": [],
  "isDeprecated": false,
  "revision": 1,
  "errataNote": null
}
```

- **品質閘會攔什麼：** `schemaVersion` 非 `2`、缺少 `sectionNumber` 或 `nc{n}-` ID 前綴、同大題 `questionNumber` 不連續、`options` 非空、`payload.acceptableAnswers` 為空陣列、`stemMd`/`explanationMd` 出現 `$$`、`tcteLearningCodes` 不在 `curriculum-index` 內。

### 4.2 句子重組（`reorder`）

提供官方片段陣列 `payload.segments`（至少 2 項）與完整參考句 `payload.referenceAnswer`。

```json
{
  "id": "english-111-nc2-1",
  "subject": "english",
  "year": 111,
  "questionNumber": 1,
  "sectionNumber": 2,
  "type": "reorder",
  "chapterId": "english:non-choice-skills",
  "topicTags": ["english:non-choice-skills:reorder"],
  "tcteLearningCodes": ["english-1-3-3"],
  "stemMd": "are conducting research / fatal diseases / to stop / Many scientists / the spread of",
  "options": [],
  "payload": {
    "segments": [
      "are conducting research",
      "fatal diseases",
      "to stop",
      "Many scientists",
      "the spread of"
    ],
    "referenceAnswer": "Many scientists are conducting research to stop the spread of fatal diseases."
  },
  "answer": "Many scientists are conducting research to stop the spread of fatal diseases.",
  "explanationMd": "依主詞＋進行式動詞＋目的不定詞結構重組。",
  "images": [],
  "isDeprecated": false,
  "revision": 1,
  "errataNote": null
}
```

- **品質閘會攔什麼：** `payload.segments` 少於 2 項或含空白字串、缺少 `payload.referenceAnswer`、`options` 非空、ID 格式不符 `nc{sectionNumber}-{questionNumber}`、出現 `$$`。

### 4.3 翻譯題（`translate`）

以 `payload.referenceAnswer` 記錄官方或審定參考譯文，`answer` 填正規化主答案。

```json
{
  "id": "english-111-nc3-1",
  "subject": "english",
  "year": 111,
  "questionNumber": 1,
  "sectionNumber": 3,
  "type": "translate",
  "chapterId": "english:non-choice-skills",
  "topicTags": ["english:non-choice-skills:translate"],
  "tcteLearningCodes": ["english-1-3-3"],
  "stemMd": "健行和露營是兩項非常受歡迎的戶外活動。",
  "options": [],
  "payload": {
    "referenceAnswer": "Hiking and camping are two very popular outdoor activities."
  },
  "answer": "Hiking and camping are two very popular outdoor activities.",
  "explanationMd": "動名詞並當主語視為複數概念，動詞用 are。",
  "images": [],
  "isDeprecated": false,
  "revision": 1,
  "errataNote": null
}
```

- **品質閘會攔什麼：** 缺少 `payload.referenceAnswer`、`options` 非空、缺少 `sectionNumber` 或題號不連續、出現 `$$`、`tcteLearningCodes` 參照失效。

### 4.4 國文寫作（`data/writing/chinese.json`）

國文寫作不放在 `data/questions/`，獨立存放於 `data/writing/chinese.json`，權威定義見 [`tools/schemas/writing.schema.json`](../tools/schemas/writing.schema.json)。每個 `topic` 為 `guided` 或 `info_integration`；若有官方佳作範例，其 `provenance.copyrightNote` 必須逐字填寫 `"版權歸原作者／TCTE，僅供個人備考參考"`。

```json
{
  "id": "chinese-writing-111",
  "year": 111,
  "title": "111 學年度寫作測驗（題意引導寫作）——心眼",
  "kind": "guided",
  "source": "official",
  "tcteCodes": ["chinese-2-1-1", "chinese-2-4-1"],
  "revision": 1,
  "isDeprecated": false,
  "payload": {
    "promptMd": "題目引導全文（完整 Markdown，禁含 $$）",
    "scoringGuide": {
      "directions": ["評分要點說明"],
      "dimensions": {
        "內容": "上／中／下卷標準摘要",
        "組織": "上／中／下卷標準摘要",
        "語言": "上／中／下卷標準摘要"
      },
      "provenance": {
        "sourceUrl": "https://www.tcte.edu.tw/...",
        "retrievedAt": "2026-12-11"
      }
    }
  }
}
```

- **品質閘會攔什麼：** `subject` 非 `"chinese"`、缺少 `provenance`（含 `retrievedAt` 格式非 `YYYY-MM-DD`）、`exemplars` 缺少或改寫固定 `copyrightNote` 逐字聲明、`readingPack` 缺少 `provenance.note` 同源註記、出現 `$$` 或無效 `tcteCodes`。

### 4.5 考生手冊（`data/manual/**`）五處管線守衛與部署序

考生手冊採極簡兩件式契約：`data/manual/index.json`（`schemaVersion: 1`、章節 `id`/`titleZh`/`file`/`order`/`targetRoute`）與 7 份純文字繁體中文 `.md`（檔名須符合 `^[a-z0-9\-]+\.md$`）。五處管線守衛缺一不可：

1. `tools/schemas/manifest.schema.json`：`propertyNames.pattern` 允許 `.md`，`kind.enum` 包含 `"manual"`。
2. `tools/build_manifest.py`：`classify_file` 僅對 `data/manual/index.json` 與合規章節 `.md` 核發 `kind: "manual"`，拒絕其他路徑的 `.md`。
3. `tools/validate_qbank.py`：`validate_manual_index` 驗證 `schemaVersion`（嚴格 `int`）、必填欄、唯一性、防路徑穿越、磁碟實體檔、`$$`、外部圖片與 `route://` 阻擋；並設 A1 同型轉場豁免。
4. App 端 `QbankSchemaValidator` 與 `QbankImporter`：雙重鎖死 `.md` 僅限 `kind == 'manual'` 與 `^data/manual/[a-z0-9\-]+\.md$`，維持 Drift v10、`index.json` fail-closed、`seed` 略過寫快取、`remote` 交易提交後寫入/刪除快取。
5. App 端 `tool/sync_qbank_seed.py`：無條件納入 `data/manual/**`（不套用 `SEED_SUBJECTS` 商管白名單），納入 `MAX_SEED_BYTES`（5 MB）上限防護並提供唯讀 `--check-only`。

> **部署先後硬規則（D-25-01，禁止提前推 `manifest.json`）：** 含 `kind: "manual"` 的新版 `manifest.json` **絕不可**在舊版 v10 App 尚未升級前推上 `origin/main`（否則既有 App 會拒收同步）。正確順序：**① 部署含 `kind: "manual"` 支援之 Phase 25 App build → ② 推送含 `manual` 條目之內容 repo `manifest.json` → ③ 執行 `tool/sync_qbank_seed.py` 正式同步 seed manifest**。

---

## 5. AI 補充題產線（`ai-pipeline`）

本產線位於 `tools/ai_batch/`（消費 `exam-packages/packages/exam_content_tools` 之 Dart thin runner，統測專屬設定置於 `tools/ai_batch/config/{code_exclusions,batch_prompt_config}.json`），專責產製 `source: "ai_generated"`、`year = 900` 之覆蓋缺口補充單選題。官方歷屆試題仍須走 PDF 轉錄＋裁圖＋人工抽查流程。

### 5.1 標準操作流程

```powershell
# 先確認已載入 gitignored 的 ai_env.local.ps1（AI_BATCH_API_KEY / AI_BATCH_BASE_URL / AI_BATCH_MODEL）
cd tools/ai_batch

# 1. 缺口排程（產出待補知識點計畫，可加 --json 輸出）
dart run bin/ai_batch.dart plan --subject english --help
dart run bin/ai_batch.dart plan --subject english

# 2. 批次生成（含 StructuralGate 與雙趟盲解，預設寫入 JSONL checkpoint；支援 --dry-publish 預覽）
dart run bin/ai_batch.dart generate --batch-id batch-YYYYMMDD-01 --subject english --dry-publish

# 3. 斷點續跑（網路中斷或額度中止後自既有 JSONL checkpoint 接續）
dart run bin/ai_batch.dart generate --batch-id batch-YYYYMMDD-01 --subject english --resume

# 4. 檢視批次報告與產出人審檔 data/ai-batches/<batchId>/{report.json,review.md}
dart run bin/ai_batch.dart report --batch-id batch-YYYYMMDD-01

# 5. 執行產線端 AI-08 雙層品質閘驗證（目前採本地執行，未於公開 CI 呼叫 private/local exam-packages）
dart run bin/ai_batch.dart ci-verify --help
```

### 5.2 雙層品質閘與人工審題原則

- **第一層（結構與原文接地）：** `StructuralGate` 檢查格式規則、禁用 `$$`、無圖片、無題組、且 `anchorQuote` 須接地於課綱原文。
- **第二層（雙趟選項洗牌盲解＋CI 驗證）：** Pass 1 / Pass 2 盲解結果須一致（`agreed == true`），`provenance` 須具 `model`、`specVersion`、`pipelineVersion`、`curriculumIndexVersion`，並通過 `validate_qbank.py --strict`（`year = 900` 不計入官方 `availableYears`）。
- **人審抽查與禁止自動修補：**
  - 合併前須檢視 `data/ai-batches/{batchId}/review.md` 與 `report.json`；若批次可疑率高於紅線（Pilot 定版 `25.0%`），須先停下檢討 prompt 或課綱材料。
  - **嚴禁**對被閘門攔截（`flagged`）或失敗（`error`）的 AI 題目以腳本自動改答案、繞過 `StructuralGate` 或強行放行。

### 5.3 共用套件版本升版流程（`ref: vX.Y.Z` 手動 bump）

- **升版責任：** `tools/ai_batch/pubspec.yaml` 之 `ref: vX.Y.Z` 由**建檔協作者手動升版**；主 App 端（`UnifiedExam`）之 `ref` 由 App 維護者手動升版。兩端獨立釘版、不強制同步對齊（以內容產線穩定為優先）。
- **操作步驟：**
  1. 確認 `exam-packages` 已發布新版本 tag（例如 `v1.1.0`）且其 CI 通過。
  2. 同步更新 `tools/ai_batch/pubspec.yaml` 中 `exam_content_tools` 與 `ai_question_validation` 的 `ref:` 為目標 tag（兩者維持同一 tag 版本）。
  3. 執行以下指令驗證並連同更新後的 `tools/ai_batch/pubspec.lock` 一併提交：
     ```powershell
     cd tools/ai_batch
     dart pub get
     dart run bin/ai_batch.dart ci-verify --repo-root ../..
     ```
  4. 本機若仍保留 `tools/ai_batch/pubspec_overrides.yaml`，驗證正式釘版解析前請先暫移或刪除，避免覆蓋 `git`+`tag` 解析結果。

---

## 6. 勘誤流程（`errata`）

為確保 App 端歷史作答紀錄（`attempts`）與錯題本（`wrong_answers`）之題目引用永不失效，所有勘誤一律依 [`CHANGELOG.md`](../CHANGELOG.md) 三原則辦理：

1. **勘誤不換 ID：** 錯字、排版、解析補充或圖片重裁，一律維持原確定性 ID（`{subject}-{year}-{num}`、`-s{n}` 或 `nc{section}-{num}`），嚴禁刪除或改名舊 ID，亦絕不重用舊 ID。
2. **遞增 `revision` 並填寫 `errataNote`：** 若屬官方疑義確認（`*-confirm.pdf`）或人工校對更正標準答案，須在原物件保持同 ID 修改 `answer`、遞增 `revision`、填寫清楚的 `errataNote`（說明修正前後內容與依據來源）。
3. **作廢／送分題處理：** 官方公告送分或停用題不得自陣列刪除；送分題依官方公告記錄複數答案並填 `errataNote`，停用題標記 `isDeprecated: true` 與 `errataNote`。
4. **連動稽核與重算 manifest：**
   - 答案修正時同步於 `tools/key_audit_log.csv` 新增一列紀錄（`result` 標 `fail→fixed`）。
   - 於 `CHANGELOG.md` 記錄新 `bundleVersion` 與受影響題目 ID 明細。
   - 若涉跨來源同源內容（如國文寫作 `readingPack` 與歷屆選擇題題組），須兩處同步修訂。
   - 執行 `python tools/validate_qbank.py --strict --coverage-report` 通過後，重跑 `tools/build_manifest.py` 更新 `manifest.json` 與 SHA-256。
5. **侵權／下架通知管道：** 接獲 GitHub Issue `[Takedown / 下架通知]` 時，依 [`NOTICE`](../NOTICE) 儘速檢視、移除受影響檔案（含必要參照更新），並重算 `manifest.json`。

---

## 7. 發布對帳清單（`release-checklist`）

本清單刻意採用**純 Markdown checkbox 人工與 CI 雙軌核對**（不建立 `release_check.sh` 等發布自動化腳本）。發布任何新 `bundleVersion` 前請逐項勾選，並注意每個項目標註之 `【已由 CI 擋】` 或 `【人工確認】`。

### A. 內容與官方核實

- [ ] `【人工確認】` **TCTE 官方核實：** 新年度／新群類的科目代碼、題數、配分、作答時長與共用科目已對照官方試題本封面與簡章核實（111–114 維持 `curriculumGeneration: "108"`，不做 110 擴充）。
- [ ] `【人工確認】` **疑義與送分題：** 已核對官方疑義確認公告，所有送分／複數答案／更正題皆已保留原 ID、遞增 `revision` 並填寫 `errataNote`。
- [ ] `【已由 CI 擋】` **Schema 與參照完整性：** `python tools/validate_qbank.py --strict --coverage-report` 零錯誤通過（含非選題 `nc-form` 連號、無 `$$`、`curriculum-index` 對應、`reference` 欄位與 `manual` 索引驗證）。
- [ ] `【已由 CI 擋】` **Python 品質閘測試：** `python -m unittest discover -s tools/tests -p 'test_*.py' -v` 全數通過（含 `test_manual_gates.py` 與 `test_phase24_gates.py`）。
- [ ] `【人工確認】` **跨頁縫合、圖片與計算驗算：** 向量工程圖／電路圖已確認無殘影與白邊充足，計算題已驗算、程式題已實機編譯驗證；術科 `galleries` 無官方圖冊時維持 `items: []`。

### B. 紅線、版權與稽核

- [ ] `【人工確認】` **D-37 標準答案隔離：** 確認 `git check-ignore data/papers/<subject>/<year>/<code>-standard.pdf` 有命中忽略規則，且 `git ls-files '*standard.pdf'` 輸出完全為空。
- [ ] `【人工確認】` **無金鑰與本機暫存外洩：** `git status` 與 `git diff --staged` 確認未納入 `ai_env.local.ps1`、API key、`tools/.cache_pdfs/`、`.planning/` 或 `clean.bat`。
- [ ] `【人工確認】` **`key_audit_log.csv` 獨立抽查：** 每卷已記錄本機標準答案 SHA-256，並完成**獨立人工隨機抽查 5 題**（不得由同 session 產檔執行者自審；未抽查者須誠實維持 `pending_human_audit`）。
- [ ] `【人工確認】` **轉載與版權聲明：** `NOTICE`、寫作佳作 `copyrightNote` 與術科評閱指標 `sourceLabel`/`sourceUrl` 皆已完整標示。
- [ ] `【人工確認】` **CHANGELOG 紀錄：** 新 `bundleVersion` 與所有勘誤／AI 批次／新增群類明細已更新至 `CHANGELOG.md`。

### C. 考生手冊雙源與文案對照（D-25-17、D-25-19）

- [ ] `【已由 CI 擋】` **手冊結構與安全閘：** `data/manual/index.json` 與 7 份 `.md` 通過 `validate_manual_index`（無 `$$`、無外部圖片、無 `route://` 連結、檔名符合 kebab-case）。
- [ ] `【人工確認】` **手冊雙源檢查清單（規則數字與 App 規則頁逐字對照）：**
  - `data/manual/daily-loop.md` 提及之連續學習保護規則（例如 **Freeze 上限 2 枚**、**48 小時免費贖回**）已逐字對照 App `lib/features/today/widgets/streak_rules_bottom_sheet.dart`。
  - `data/manual/mock-exam.md` 未寫死模考時長／配分數字表，且完整保留「原始分僅供自我檢核——本 App 不提供、不換算、不預測任何級距／PR 值／落點預估」。
  - `data/manual/writing.md` 保留「趨勢對照，非評分」；`data/manual/stats-review.md` 保留「練習正確率 ≠ 考試成績」。
  - `data/manual/data-privacy.md` 三行資料流向表與 App 實際行為一致（API key 僅存 Android Keystore、學習資料僅同步使用者 Google Drive appDataFolder、題庫來自公開 GitHub repo；無後端伺服器）。
- [ ] `【人工確認】` **手冊與 App 實際文案逐字對照：** 人工逐頁對照 walkthrough 章節中之按鈕名稱、分頁名稱、設定項目與提示語是否與當前 App 實碼逐字一致（不採自動化元素抽取測試；並於條件允許時請家人實讀 `getting-started.md` 完成首次設定）。

### D. 雙倉庫部署順序（D-25-01，嚴禁顛倒）

- [ ] `【人工確認】` **步驟 1 — App build 先行：** 若本次更新含新 `kind`（如 `manual`）、新 schema 或新 `minAppSchemaVersion`，確認對應之 App build（如含 `kind: "manual"` 的 Phase 25 App build）已完成驗證並安裝／發布。
- [ ] `【人工確認】` **步驟 2 — 內容 repo 建置並推送 `manifest.json`：** 執行 `python tools/build_manifest.py --bundle-version <版本> --min-app-schema-version <版本>`，確認差異無誤後再推送至 `origin/main`。
- [ ] `【人工確認】` **步驟 3 — App 端正式同步 seed：** 推送完成後於 App 倉庫執行 `python tool/sync_qbank_seed.py` 同步 `assets/qbank_seed/`（含 `manifest.json`）與 `pubspec.yaml`，確認總容量 `<= 5 MB`（`5,242,880 bytes`）並通過 `python tool/sync_qbank_seed.py --check-only`。
