# 統測題庫轉錄、裁圖與驗證規範（RULES）

本文件規範 `unified-exam` 題庫從 TCTE 官方 PDF 轉錄為結構化 JSON 與 WebP 圖檔的所有技術規則與品質標準，所有產物必須通過 `python tools/validate_qbank.py --strict` 方可合併至 `main`。

---

## 一、數學公式與文字格式規則

1. **LaTeX 定界符規範：**
   - 行內數學公式一律使用 `\(...\)`，獨立展示數學公式可使用 `\[...\]`。
   - **嚴禁在任何欄位（`stemMd`、`options[].textMd`、`explanationMd`、`contextMd`、`summaryMd`、`contentMd`）中使用 `$$`**，驗證腳本與 App 匯入器皆會直接拒絕含 `$$` 的資料。
2. **貨幣符號 `$` 保留規則：**
   - 會計學、經濟學等試題中出現之貨幣金額（例如 `$ 3,000`、`$ 6,000`），請**保留純文字 `$`**，勿改寫為全形或包裹進 LaTeX。
   - App 端 `QbankRichText` 已強制設定 `useDollarSignsForLatex: false`，可安全渲染多組貨幣 `$` 而不與公式衝突。
3. **資料表格轉錄規則：**
   - 試題或情境中之會計分錄表、試算表、經濟數值表等**純文字資料表格一律轉錄為標準 Markdown 表格**，不另行裁切為圖片。
   - 僅當內容屬於幾何圖形、函數／供需／PPC 座標曲線、流程圖、組織圖等**無法以文字無損表達的真圖**時，才裁切為 WebP 圖片。

---

## 二、300 DPI 向量裁圖與 WebP 規格

TCTE 歷屆試題本內文圖表大多為 PDF 向量路徑繪圖（無內嵌光柵圖），必須透過 `tools/crop_figures.py` 使用 PyMuPDF 光柵化裁切：

1. **渲染解析度：** 固定以 **300 DPI**（`fitz.Matrix(300 / 72, 300 / 72)`）渲染 PDF 頁面。
2. **白邊留白（Padding）：** 裁切框外圍保留 **16 px** 白色留白，防止座標軸字母（如 `P`、`Q`、`O`）或曲線端點貼邊。
3. **純白不透明背景：** 透過 Pillow 一律合成純白不透明 RGB 底色（`#FFFFFF`，無 alpha 透明通道），確保深色主題下黑線圖表仍維持 100% 清晰對比。
4. **輸出寬度建議：**
   - 一般題幹／情境圖：**800–1200 px**
   - 跨欄寬幅大圖：上限 **1440 px**
   - 純選項小圖：下限 **400 px**
   - **單一高解析度來源：** 不產出 1x / 2x / 3x 多密度變體；App 端 inline 顯示以 `cacheWidth` 控制記憶體，全螢幕檢視則解碼原圖。
5. **WebP 編碼參數：**
   - 優先使用無損壓縮：`lossless=True, method=6`。
   - 若單張檔案超過 **60 KB**（61,440 bytes），自動降轉為高畫質有損壓縮：`quality=88, method=6`。
6. **圖片路徑與命名：**
   - 路徑樣板：`assets/images/{subject}/{year}/{imageId}.webp`（僅限小寫英數、`-`、`_`、`/`）。
   - 命名範例：`ba-prof-2-114-25-fig1.webp`；若為選項圖片則含選項鍵如 `math-b-114-10-opt-a.webp`。
   - JSON 內每張圖片必須精確填寫 `width`、`height`、`sha256`、`role`（`stem` / `option` / `context`），若 `role == "option"` 則必須填寫 `optionKey`（`A`/`B`/`C`/`D`）。

---

## 三、題型、ID 與勘誤規則

1. **支援題型（v1）：** 僅收錄 `single_choice`（單選題，含題組子題）。
2. **選項規則：** 每題必須恰好 4 個選項，且順序嚴格固定為 `A`、`B`、`C`、`D`（**不可亂序**，以維持數字遞增、時間序與會計科目語義）。
3. **科目代碼（Slug）命名規範：**
   - 採用小寫 kebab-case 格式 `^[a-z][a-z0-9]*(?:-[a-z0-9]+)*$`，並以 `data/subjects.json` 作為統測各群類之動態權威科目清單。
   - 首波（商管群）已登錄代碼：
     - `chinese`（國文）
     - `english`（英文）
     - `math-b`（數學(B)）
     - `ba-prof-1`（專業科目(一)）
     - `ba-prof-2`（專業科目(二)）
4. **確定性 ID 命名：**
   - 單題：`{subject}-{year}-{questionNumber}`（例：`ba-prof-2-114-25`）
   - 題組情境：`{subject}-{year}-g{firstQuestionNumber}`（例：`ba-prof-2-114-g49`）
   - 題組子題：`{subject}-{year}-{questionNumber}-s{subIndex}`（例：`ba-prof-2-114-49-s1`、`ba-prof-2-114-50-s2`）
5. **勘誤規則：**
   - 錯字、格式與解析勘誤**不換 ID**，於原物件遞增 `revision`；
   - 答案修正必須維持原 ID、遞增 `revision`、填寫 `errataNote`，並同步記錄於根目錄 `CHANGELOG.md`。

---

## 四、`tools/poc_metrics.csv` 實測工時紀錄規範

每次執行年度試卷轉檔（尤其 PoC 階段 `ba-prof-2` 113 與 114 學年度），須於 `tools/poc_metrics.csv` 新增一列紀錄實際耗時與產出體積，作為後續各群類科目擴充估工依據：

- **CSV 標頭：**
  `subject,year,paper_code,question_count,image_count,extract_minutes,crop_minutes,author_minutes,verify_minutes,total_minutes,json_bytes,images_bytes,notes`
- **欄位說明：**
  - `extract_minutes`：腳本下載與 PDF 文字／標準答案／學習指引抽取時間（分鐘）
  - `crop_minutes`：PDF 圖表定位、裁切 WebP 與檢查時間（分鐘）
  - `author_minutes`：JSON 轉錄、Markdown 表格、LaTeX 公式、知識點對齊與解析撰寫／審校時間（分鐘）
  - `verify_minutes`：執行 `validate_qbank.py --strict` 與人工抽核時間（分鐘）
  - `total_minutes`：單卷總工時（分鐘）
  - `json_bytes` / `images_bytes`：該卷對應 JSON 檔與 WebP 圖檔總位元組數
