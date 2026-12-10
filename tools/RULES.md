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

---

## 五、跨頁題組縫合規則（D-13）

統測試題本中，同一題組（閱讀情境／圖表共用）常跨頁排版，轉錄時依下列規則縫合進既有 `groups[]` 機制（**不動 schema**——縫合是建檔流程層工作）：

1. **共同文本整併：** 題組跨頁的共同情境文本（含表格、引文）一律整併進 `groups[].contextMd`，依官方卷原始順序接續，不重排、不刪減內文。
2. **跨頁頁首頁尾清理：** 縫合時刪除頁面邊界產物——頁碼列（如「- 1 -」「第 2 頁」）、卷首標題列（「113 學年度四技二專統一入學測驗」整列重複出現者）、卷尾／欄外浮水印與注意事項殘行。清理僅限版面產物，**不得**誤刪與題幹內文連續的段落。
3. **連接點排版：** 跨頁斷點若為段落續接，直接合併文字，**不**加入任何人為標記（如「（續上頁）」「[接下頁]」）；若斷點為 Markdown 表格中斷，合併為單一完整表格（表頭以第一頁為準）。
4. **附圖掛載：** 題組共同附圖掛 `groups[].images`（`role: "context"`）；僅單一子題使用的附圖掛該子題 `question.images`。
5. **子題對應：** 各子題以 `-s{n}` 後綴維持既有 ID 規則（`{subject}-{year}-{questionNumber}-s{n}`），`groupOrder` 依官方卷題號順序遞增。

---

## 六、非選題型別與 ID 規則（D-14/D-31）

questions schema v2（`schemaVersion: 2`）支援三種非選題型別；建檔時依下列規則：

1. **一格一作答單位粒度：** 填充題每格＝1 個獨立 question（2 格＝2 題）、句子重組 1 題、中譯英 1 題——與選擇題同構，統計／錯題本／SM-2 粒度一致。
2. **三型別 payload 欄位：**
   - `fill_blank`：`payload.acceptableAnswers` 為**非空字串陣列**（官方公告多個可接受答案全數列出；`answer` 欄填正規化主答案＝`acceptableAnswers[0]`）。
   - `reorder`：`payload.segments` 為字串陣列（**minItems 2**，官方提供的重組片段）＋`payload.referenceAnswer`（正確順序完整句）；`answer` 填正規化主答案。
   - `translate`：`payload.referenceAnswer`（參考翻譯全文）；`answer` 填正規化主答案。
   - 三型別 `options` 一律為**空陣列**（承載語意移至 `payload`，D-31）。
3. **大題號（sectionNumber）：** 非選題必填 `sectionNumber`（integer ≥ 1）＝官方卷大題號（如填充＝Ⅰ、重組＝Ⅱ、翻譯＝Ⅲ）。
4. **nc-form ID 樣式：** `{subject}-{year}-nc{sectionNumber}-{questionNumber}`（例：`english-113-nc1-1`）；`questionNumber` 為**同大題內 1-based 連續子號**（CI 驗連續性；跨大題可重號，ID 全域唯一由 sectionNumber 區隔）。題組子題維持 `-s{n}` 後綴（例：`english-113-nc1-1-s1`）。
5. **多可接受答案規範：** `acceptableAnswers` 依官方卷公告（或標準答案／疑義更正）全列；判定時正規化比對（trim＋合併連續空白＋英文 casefold）——規則由 App 端實作，建檔端只須照錄官方原文。
6. **大題引導語：** 官方卷大題引導說明（如「請將答案寫在答案卷之非選擇題作答區…」作答說明不錄）與命題引導（如「依照下列句子重組」）掛題組 `groups[].contextMd` 或首題 `stemMd` 前綴，不另立欄位。

---

## 七、110 學年度特例規則（D-06/D-16）

110 學年度為 99 課綱最後一年（111 起按 108 課綱命題；商管群專一 110 含計算機概論），且受 COVID 疫情縮減考試範圍（110-02-09 官方公告：計概Ⅳ部分、會計Ⅳ部分、國文應用文部分不考）。建檔規則：

1. **照常建檔：** 110 卷為 QBANK-07 正常批次（D-12 排最後），不為 110 建獨立 schema 版本。
2. **課綱世代註記：** 110 卷 questions 檔頂層加 `curriculumGeneration: "99"`（coverage report 分世代呈現；111 起各卷填 `"108"`，缺欄預設 108）。
3. **主題映射：** 110 題目 `tcteLearningCodes` 只在主題與 108 課綱 index code **重疊**時映射；對不上的題目掛 **`outOfScope: true`**（question 級欄位，D-06）——不硬塞 code。
4. **scopeAdjustment 註記：** 110 卷 questions 檔頂層加 `scopeAdjustment` 物件（`note`＋`sourceUrl`＋`retrievedAt`），`sourceUrl` 引用官方「110 學年度調整考試範圍說明」公告頁。
5. **coverage 誠實呈現：** 110（99 世代）低覆蓋率是**預期結果**，不算建檔失敗——coverage report 分世代呈現，人審不將 110 單獨列為「待補」（Pitfall 8）。
6. **App 端標示：** 110 卷以「舊課綱年」誠實標示（D-27），不干預練習池。

---

## 八、答案鍵人審抽查 checklist（D-11）

答案鍵錯位是數位化最高風險項（鍵號↔題號 off-by-one／漏鍵／多鍵會直接污染錯題本與 SM-2）。CI 的 Gate2 精確對配（鍵號集合 == single_choice 題號集合）之上，**每卷 merge 前須完成人工抽查並留下紀錄**：

1. **抽查流程：**
   - 每卷 merge 前隨機抽 **N = 5** 題（含題幹↔選項↔鍵檔答案三方對照官方標準答案 PDF）。
   - 抽樣題號以隨機方式選取（避免固定取頭尾）；發現任何一題不符即視為整卷不合格，逐題全卷核對後重新鍵入、重新抽查。
   - 抽查者不得為同一 session 內以腳本自動產生鍵檔的直接執行者（避免同源盲點）。
2. **紀錄檔 `tools/key_audit_log.csv`**（欄位定義，固定順序）：
   - `subject,year,sampled_numbers,result,auditor,date`
   - `sampled_numbers`：抽查題號（`-` 分隔，如 `3-17-29-41-50`）；`result`：`pass` 或 `fail`；`auditor`：執行者；`date`：抽查日期（YYYY-MM-DD）。
3. **標準答案 PDF 副本不入 repo（gitignore 機械保證，D-37）：**
   - 官方標準答案 PDF 僅本地留存於 `tools/.cache_pdfs/`（全域 gitignore）；
   - 即使誤置於 `data/papers/`，`.gitignore` 的 `data/papers/**/*-standard.pdf` 規則仍維持忽略；
   - 鍵檔 `provenance` 記官方標準答案頁 URL＋抓取日期；本地 PDF 以 **SHA-256 記於本紀錄**（於 `result` 欄後以備註或 PR 描述留檔），供日後對版本溯源。
4. **勘誤連動：** 抽查或考後官方答案更正（疑義會議）發現錯誤時，照第三節勘誤規則——原 ID 遞增 `revision`、填 `errataNote`、同步 `CHANGELOG.md`，並新增一列 `key_audit_log.csv` 紀錄（`result` 填 `fail→fixed`）。
