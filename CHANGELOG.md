# 題庫變更與勘誤紀錄（CHANGELOG）

本檔案記錄 `unified-exam` 題庫版本（`bundleVersion`）發布與歷屆試題勘誤明細。

## 勘誤與版本管理規範

為確保 App 端歷史作答紀錄（`attempts`）與錯題本（`wrong_answers`）之題目引用永不失效，本倉庫嚴格遵守以下原則：

1. **勘誤不換 ID：** 題幹錯字、排版修正、解析補充或圖片重裁，一律維持原本的確定性題目 ID（`{subject}-{year}-{num}` 或 `{subject}-{year}-{num}-s{n}`），不得更改或刪除舊 ID，亦絕不將已用過的 ID 重複指派給其他題目。
2. **答案修正須註記：** 若因 TCTE 官方公告疑義確認（`*-confirm.pdf`）或人工校對發現標準答案更正，須於原題目 JSON 保持同 ID 修正 `answer`、遞增 `revision`、填寫 `errataNote`，並於本 `CHANGELOG.md` 明確註記異動題目 ID、修正前後答案與依據來源。
3. **作廢題標記：** 若官方公告某題送分或停用，維持原 ID 並視情況標記 `isDeprecated: true` 與 `errataNote`，不可從陣列直接移除造成歷史紀錄斷鏈。

---

## [2027.01.01.1] - 2027-01-01

### Changed

- **全題庫 40 科分類檢核與題組章節統一（`validate_qbank.py --strict` 通過；40 科 `mixed_groups=0`、`chapter_tag_mismatch=0`）**：
  - **國文（110–114，更新 89 題，`revision` +1）**：43 個閱讀題組全面收斂為單一主文本章節（`paragraph-structure` / `expository` / `narrative` / `argumentative` / `lyric`；純文化題組 `chinese-112-g22`、`chinese-113-g30` 保留於 `cultural-knowledge`），消除閱讀子題混入 `characters`、`words-idioms`、`sentence-patterns`、`rhetoric`、`applied-writing`、`literary-history`、`thought-and-arts` 等專項區之問題（含原本拉入整組長文的 `chinese-112-27-s4`、`chinese-114-27-s4`、`chinese-114-35-s5`）；修正 `chinese/110.json` 3 題 `chapterId` 與 `topicTags` 不一致，修正單題 `chinese-113-8`（`words-idioms → sentence-patterns`）與 `chinese-114-6`（`sentence-patterns → argumentative`），並清理 113–114 閱讀題組整組聯集複製之 `tcteLearningCodes`。原細項考點標籤保留於次要 `topicTags`。
  - **其餘 23 個含混章節題組之科目（105 組、130 題，60 檔，`revision` +1）**：包含 `fl-eng-prof-2`（18 組 / 28 題）、`ba-prof-1`（12 組 / 15 題）、`home-ec-prof-1`（8 組 / 9 題）、`hosp-prof-1`（7 組 / 9 題）、`hosp-prof-2`（6 組 / 7 題）、`living-prof-2`（5 組 / 9 題）、`mach-prof-1`（5 組 / 5 題）、`ba-prof-2`（4 組 / 4 題，跨科綜合題組 `g49` 會計＋經濟統一歸至會計章節並保留經濟 `topicTags`）、`childcare-prof-2`、`civil-prof-2`、`ee-info-prof-2`、`mach-prof-2` 等；統一為單一主 `chapterId`（多數決，平手取首子題章節），並保留原細項 KP 標籤於次要 `topicTags`。
- **`tools/validate_qbank.py` 新增兩項防回歸門禁**：
  1. 同一 `groupId` 之所有有效子題須具有相同 `chapterId`。
  2. 具 `topicTags` 之有效題目至少須有一個 tag 屬於所屬 `chapterId`。

### Fixed

- **英文 110 學年度（`data/questions/english/110.json` 與 `data/blueprints/english/110.json`）漏包題組修復**：補齊 6 組（20 題）`groups`（克漏字 `g22`、`g27` 與閱讀 `g32`、`g34`、`g36`、`g39`），解決 Q33、Q35、Q38、Q40、Q41 單獨出現時缺少文章之問題；`english-110-36..38`（WFP 閱讀）統一歸入 `english:reading-texts`。**ID 例外異動說明**：依 `validate_qbank.py` 題組子題命名規則，原 `english-110-22`～`english-110-41` 改名為 `english-110-22-s1`～`english-110-41-s3`（`blueprints/english/110.json` 20 個 slot 已同步更新）。

### Notes

- `bundleVersion` 2026.12.29.w7 → **2027.01.01.1**；`minAppSchemaVersion` **維持 10**。

---

## [Unreleased] - 2026-12-27

### Changed

- **批次 AI 補充題 CLI 上移至共用套件倉庫（`moved to exam-packages v1.0.0`，D-26-12 / D-26-20）**：原 `tools/ai_batch_cli/`（19 個已追蹤檔，含 `pubspec.lock`）已整目錄移除，程式碼上移至公開純 Dart workspace `exam-packages/packages/exam_content_tools/`，並以 `BatchPromptConfig` 完成命題模板全面參數化（統測專屬設定留存於本倉庫 `tools/ai_batch/config/`）。
- **新增 `tools/ai_batch/` thin runner**：內容倉庫改以輕量 runner（`bin/ai_batch.dart`）載入本地 `config/code_exclusions.json` 與 `config/batch_prompt_config.json`，轉呼 `exam_content_tools` 之 `runAiBatchCli`（過渡期以本地 `path` 依賴驗證，待 `exam-packages` 發布 `v1.0.0` 後切換為 git+tag 釘版消費）。
- **CI 與協作者 SOP 更新**：`.github/workflows/validate.yml` 新增免 Flutter 之 Dart `ci-verify --repo-root ../..` 品質閘步驟（與既有 Python 驗證並列）；`docs/COLLABORATOR-SOP.md` 更新 `tools/ai_batch` 路徑、`ref: vX.Y.Z` 手動升版流程與三倉庫並排開發約定。

### Fixed

- **土木與建築群專一（`civil-prof-1`）111–114 全面體檢與 21 張圖片人工精修重裁（18 題＋1 題組 `revision` +1）**：逐一檢視全部 104 張圖並對照官方卷 PDF，以 300 DPI 重新量測裁切（題幹、選項與答案均不變；所有 104 張圖外緣皆保持 ≥12 px 純白邊距）：
  - **111 年（8 張、7 題）**：`111-17-fig1`（補全右側三角函數提示）、`111-18-fig1`（補全右側角度與三角函數提示）、`111-27-fig1`（補全右側「“•” 表示極限強度」圖例）、`111-30-fig1`（移除回收標誌兩側「有」「標記」）、`111-4-fig1`／`111-4-opt-a`（移除上方殘留文字與右上角雜點）、`111-6-fig1`／`111-15-fig1`（移除上方殘留文字）。
  - **112 年（4 張、3 題＋1 題組）**：`112-9-fig1`（補全右側遭截切之「C」標號）、`112-4-fig1`（移除左上殘留「者不正確？」）、`112-15-opt-c`（移除左側殘留「)」）、`112-g16-fig1`（邊界重裁整理）。
  - **113 年（4 張、3 題）**：`113-3-fig1`（移除上方殘留文字與左下「)」）、`113-10-fig1`／`113-10-opt-b`（移除 `fig1` 上方殘留文字與 `opt-b` 上方「a」）、`113-21-fig1`（移除上方殘留文字）。
  - **114 年（5 張、5 題）**：`114-20-fig1`（補全左側遭截切之 AB 柱與尺寸標註並移除上下殘留題幹／選項文字）、`114-7-fig1`（移除上方殘留文字）、`114-10-opt-d`（移除左側雜線）、`114-17-fig1`（移除左下「)」）、`114-19-fig1`（移除左下雜線與下方選項邊緣）。
- **國文科 110／112／113／114 歷屆試題 7 張圖片人工精修重裁（`chinese-110-5` `revision` 2 → 3、`chinese-110-8` 1 → 2、`chinese-112-21-s4` 2 → 3、`chinese-113-g16` 1 → 2、`chinese-114-g16` 1 → 2）**：依官方卷 PDF 重新量測並以 300 DPI 精修裁切（題幹、選項與答案均不變）：
  - `chinese-110-5-fig1.webp`（第 2 頁）：移除上方殘留題幹文字（740×713 → 614×606）。
  - `chinese-110-8-fig1.webp`（第 3 頁）：補全上方遭大幅截切之四格漫畫並縮放至寬 1440 px（1472×476 → 1440×707）。
  - `chinese-112-21-fig1.webp`、`chinese-112-21-fig2.webp`（第 7 頁）：移除 `fig1` 上方與 `fig2` 上方／左側殘留文字，並收緊兩圖上緣與左緣留白（766×1149 → 727×1059、1066×1170 → 770×1059）。
  - `chinese-113-g16-fig1.webp`（第 6 頁）：移除下方殘留內文文字（750×1066 → 614×893）。
  - `chinese-114-g16-lamp1.webp`（第 6 頁）：補全上方「ㄅ」標號框上緣並移除底部相鄰外框線（774×724 → 633×719）。
  - `chinese-114-g16-lamp3.webp`（第 6 頁）：補全左側「ㄊ」標號框左緣並清除相鄰對話框尖角殘跡與上方外框線（683×849 → 560×718）。
- **全面體檢批次圖片重裁（288 張、200 題 `revision` +1 並附 `errataNote`）**：以兩階段模板定位（150/75dpi 粗搜＋300dpi 精修）對 2,009 張題庫圖逐一與官方卷 PDF 比對，偵測出 459 張裁切框截失圖形邊緣（深度 0.5–35pt，A 級 281、B 級 178）。對其中通過機械驗證（新裁切框零墨跡跨越）的 288 張，依連通元件邊界自動量測重裁補全（含重度案例：`agri-bio-prof-1-113-g49-fig6` 腎臟圖缺 28.3pt 圖例、`arts-prof-1-113-26-fig1` 瑪麗蓮夢露拼貼缺半幅、`arts-prof-1-113-1` 莫內畫作缺邊）。題幹、選項與答案均不變。未能自動修復之 148 張（定位退化/矩形退化/含相鄰文字）已還原原檔列冊待人工處理。
- **影視藝術專二 111 第 8 題選項圖互換勘誤（`arts-prof-2-111-8`，`revision` 1 → 2）**：`opt-b` 與 `opt-c` 檔案內容互換（opt-b 誤置 (C) 燈具照、opt-c 誤置 (B) 燈具照）。全面體檢以模板定位＋四選項真實位置渲染比對（匈牙利分配、MAD=0）確認後，依官方卷 PDF 第 3 頁四張燈具照 x 順序重裁對位。題幹、選項順序與答案不變。
- **農業生物專一 114 第 18 題圖(四)重裁勘誤（`agri-bio-prof-1-114-18`，`revision` 1 → 2）**：原裁切框上緣（PDF y0=555pt）截失世代交替圖頂「配子體 n」大圓之上弧與標號 ③（圖中 ①②④⑤ 完整而 ③ 缺損）。將裁切框上緣上移至 y0=544pt（圖內容頂緣 y=549.2pt、題幹文字底緣 y=533.9pt，兩側間距充足）以 300 DPI 重新裁切，輸出 1440×534（原 1440×496），③ 標號與配子體圓頂已補全。題幹、選項、答案（A）與解析均不變。
- **影視藝術專二 112 第 11 題選項圖重裁勘誤（`arts-prof-2-112-11`，`revision` 1 → 2）**：四個選項圖檔**內容整體錯位一欄**（`opt-a` 誤為 (D) 耳朵圖示、`opt-b` 誤為 (A) AD 口述影像標誌、`opt-c` 誤為 (B) OK 手勢、`opt-d` 誤為 (C) 閱讀打勾圖示），且原裁切框（y 105–175pt）截失各圓形圖示上下緣、`opt-a` 左緣混入「(A)」標籤殘跡。已依官方卷 PDF 第 4 頁重新量測（圖形墨跡 y 85.2–157.6pt；與題幹文字底 84.9pt、各「(X)」標籤右緣間隙 3.1–3.4pt）逐欄重裁，使 `opt-a..d` 正確對應 (A) AD 口述影像標誌、(B) OK 手勢、(C) 閱讀打勾、(D) 耳朵圖示，輸出 330×329（約）無缺損。題幹、選項順序與答案（A）不變。

### Notes

- 協作者本機若保有未追蹤之 `tools/ai_batch_cli/ai_env.local.ps1`，請手動搬移至 `tools/ai_batch/ai_env.local.ps1`（切勿提交至版本控制）。
- `bundleVersion` 2026.12.24.w5 → **2026.12.29.w2**；`minAppSchemaVersion` **維持 10**。

## [v2026.12.13.3] - 2026-12-13

### Fixed

- **國文寫作 114 學年度「人際邊界」官方佳作 10 篇校潤勘誤（`chinese-writing-114`，`revision` 2 → 3）**：全面校潤 `data/writing/chinese.json` 收錄之 10 篇官方佳作轉錄文本（`佳作範例 1` 至 `佳作範例 10`），修正先前轉錄錯別字、脫漏與語病（含篇 1「我多人→很多人」「依模糊→很模糊」「也的→也有」「難免覺到→很難察覺到」「難摸不清→難以摸清」、篇 2「只的→只得」「那怕→哪怕」「血淋般→血淋淋」「維係→維繫」「形容虛設→形同虛設」、篇 3「清淅明曉→清晰明瞭」「係是→像是」「鬧進→闖進」「那係→那條」「囧境→窘境」「不自如→不自知」「牽譜贏→牽起並譜寫」「交往→交際」、篇 4「服服→服務」「這仿→這份」「堅難→艱難」「即然→既然」、篇 5「得會→才會」「叫的多→表面多」「不止→不僅」「是阿→是啊」「明磬→明鏡」「赴賭→奔赴」、篇 6「相當小學→相當小眾」與主受詞補齊、篇 7「邊線→邊界」「近一步→進一步」「相處地→相處得」「余暉→餘暉」、篇 8「莫虛有→莫須有」「你也會淪落→又怎會淪落」「板機→扳機」「錯折→挫折」「轉換→轉機／轉變」、篇 9「受到縛縛→縷縷」「消沐→沐浴」「在後有→在沒有」「挑剔→挑釁」「拉進→拉近」「練上所述→綜上所述」、篇 10「戰國→三國」「行同默路→形同陌路」「我將關押→我被關押」「日隔天→日子隔天」「便當→便當盒」等），維持原題目 ID 與既有版權／轉錄標示不變。

### Notes

- `bundleVersion` 2026.12.13.2 → **2026.12.13.3**；`minAppSchemaVersion` **維持 7**。
- 僅修訂寫作佳作範例內容與 `errataNote`，選擇題／非選題題庫總題數與章節分佈維持不變。

## [v2026.12.13.2] - 2026-12-13

### Added

- **英文第 4、5 章文法補強 AI 補充題（`batch-20261213-01`，QBANK-09 / G-11-4）**：依 `CoveragePlanner` 章節覆蓋缺口偵測，針對英文第 4 章（`english:grammar-verbs`）與第 5 章（`english:grammar-syntax`）定向產出單句文法補充單選題（`year = 900`、`source = "ai_generated"`），經 `StructuralGate`（R1–R4＋`anchorQuote` 原文接地）與雙趟選項洗牌盲解（`GLM-5.3-Flash` Pass 1 / Pass 2，`agreed == true`）嚴格驗證後，新增 **10 題** `passed` 補充題並增量合併進 `data/questions/english/ai-supplement.json`（完整保留既有 `batch-20261212-01` 之 25 題，英文 AI 補充題合計 **35 題**）：
  - `english:grammar-verbs`（第 4 章，含全部 3 個知識點）：**5 題**（5/6 passed，1 flagged）
  - `english:grammar-syntax`（第 5 章，含全部 3 個知識點）：**5 題**（5/6 passed，1 error）
- **批次稽核與人工審題報告**：產出 `data/ai-batches/batch-20261213-01/{report.json,review.md}`（repo-only 目錄，排除於 `manifest.files` 之外），共處理 12 題目標、通過 10 題、攔截 1 題、逾時失敗 1 題、預去重淘汰 0 題，整批可疑率 **16.67%**（嚴格低於紅線 `25.0%`）；總用量 `41,554` input / `55,648` output tokens（`$0.1042 USD`）。

### Notes

- `bundleVersion` 2026.12.13.1 → **2026.12.13.2**；`minAppSchemaVersion` **維持 7**。
- `build_manifest.py --sync-subjects` 同步更新 `data/subjects.json` 與 `manifest.json`（收錄 151 檔）：英文 `questionCount` 由 254 更新為 **264**（五科總計 **1,189 題**），且 `availableYears` 嚴格維持 `[110, 111, 112, 113, 114]`（不含 `900`）。

## [v2026.12.13.1] - 2026-12-13

### Added

- **全五科首批覆蓋缺口 AI 補充題（`batch-20261212-01`，QBANK-09）**：依課綱覆蓋缺口排程產出跨五科單選補充題（`year = 900`、`source = "ai_generated"`），經 `StructuralGate`（R1–R4＋`anchorQuote` 原文接地）與雙趟選項洗牌盲解（`GLM-5.3-Flash` Pass 1 / Pass 2，`agreed == true`）嚴格過濾後，發布 **135 題** `passed` 補充題至 `data/questions/{subject}/ai-supplement.json`：
  - `chinese`：**2 題**（2/2 passed）
  - `english`：**25 題**（25/28 passed，3 flagged，套用課綱排除／降權名單）
  - `math-b`：**25 題**（25/28 passed，3 error）
  - `ba-prof-1`：**41 題**（41/42 passed，1 flagged）
  - `ba-prof-2`：**42 題**（42/48 passed，2 flagged，4 error）
- **批次稽核與人工審題報告**：產出 `data/ai-batches/batch-20261212-01/{report.json,review.md}`（repo-only 目錄，排除於 `manifest.files` 之外），共處理 148 題目標、通過 135 題、攔截 6 題、截斷失敗 7 題、預去重淘汰 0 題，整批可疑率 **8.78%**（嚴格低於 Pilot 定版紅線 `25.0%`）；總用量 `665,525` input / `1,440,969` output tokens（`$2.4942 USD`）。

### Notes

- `bundleVersion` 2026.12.12.5 → **2026.12.13.1**；`minAppSchemaVersion` **維持 7**（D-03/D-32：`year = 900` 與 `ai_generated` 專軌僅 v7 App 支援）。
- `build_manifest.py --sync-subjects` 同步更新 `data/subjects.json` 與 `manifest.json`（收錄 151 檔）：五科 `questionCount` 分別更新為 **192 / 254 / 150 / 291 / 292**（總計 1,179 題），且 `availableYears` 嚴格維持 `[110, 111, 112, 113, 114]`（不含 `900`）。

## [v2026.12.12.5] - 2026-12-12

### Fixed

- **`chinese-writing-114` 官方佳作十篇重轉錄勘誤**（UAT G-10-4，QBANK-10）：UAT 機器逐字比對（高 DPI 逐欄裁圖＋主對話渲染圖抽查證實）發現十篇全數有差異——結構級：篇 8 段落錯序＋整塊缺漏（「擦去了眼前的淚水…」「生命中的轉捩…游遍太平洋」回補還原，依掃描順序整篇重建五段）、篇 9/1/4/7 整句缺漏或跨欄重組、篇 2/10 段落邊界切錯；字級約 60+ 處（含三個「照錄」反向還原：篇 10 默／關／響）。十篇以掃描讀文重轉錄修正，`revision` **1 → 2**＋`errataNote`（**RULES 三.5：原 ID 不變**、provenance／版權聲明逐字不變）。依據＝UAT 機器逐字比對清單＋**人審複核定稿（2026-12-13）**：21 項不確定字形全數收口——1 項翻案（篇 8「輸落」→「淪落」）、3 項確認照錄（誰／跟／荊棘）、其餘採候選字形（含雙候選裁圖裁決：篇 8「轉換」「迷惘」、篇 4「這仿」與「憶起」逐字終審）或無候選照錄定稿；工作表 `tools/fixtures/proofread/writing-proofread-10-14.md` 已註記逐項複核結果。

### Notes

- `bundleVersion` 2026.12.12.4 → **2026.12.12.5**；`minAppSchemaVersion` **維持 7**（純寫作文本勘誤——零 schema 變更）。`validate_qbank.py --strict` 全綠（146 files）後發布。

## [v2026.12.12.4] - 2026-12-12

### Fixed

- **`data/subjects.json` 過期重生成**（UAT G-10-3 內容側修復，T-10-48）：五科宣告值與實際題庫對齊——`questionCount` 0/0/0/0/100 → **190/229/125/250/250**、`availableYears` 補齊 **[110,111,112,113,114]×5**（與 manifest subjects metadata 同一活算口徑）。舊檔與 App bundled seed 副本 byte-identical（sha256 `fc3ae13b…`），裝置「檢查更新」時被 `syncFromRemote` 的 sha-match 檢查略過，`qbank_subjects.questionCount` 停在 seed 時代值，使 /quiz 科目 chips 誤顯「（建置中）」。重生成後 sha256 變更為 `47659da3…`——**既有裝置僅需開設定頁「檢查更新」即修復，無需 App 發版**。

### Notes

- `bundleVersion` 2026.12.12.3 → **2026.12.12.4**；`minAppSchemaVersion` **維持 7**（純 subjects 索引資料修正＋工具鏈閘門——零 schema 變更、零題庫／寫作／課綱資料檔變動）。`validate_qbank.py --strict` 全綠（146 files）。
- 新增 `tools/build_subjects.py` 機械生成器：以現有 `data/subjects.json` 為身份模板（slug／nameZh／shortNameZh／tcteCode／sortOrder 原樣保留，只重算衍生欄位），掃描 `data/questions/*/*.json` 活算各科 `availableYears`／`questionCount`——活算口徑直接消費 `build_manifest.py` 的 subjects summary（同一程式路徑，杜絕兩份口徑漂移）；CLI 提供 `--root`／`--check`（僅比對、不一致 exit 1）。
- 新增 `validate_qbank.py` subjects↔題庫發布對帳閘 `validate_subjects_vs_questions`（strict 與非 strict 皆檢查）：逐科比對 subjects.json 宣告值與題庫活算值，不一致即擋 CI／發布並提示重生成——「manifest metadata 正確、資料檔過期」的脫鉤自此擋在發布前。負向驗證：任一科 `questionCount` 漂移 → strict 失敗且錯誤訊息可定位該科。

## [v2026.12.12.3] - 2026-12-12

### Changed

- **112 Q17（FVTPL 出售利益）解析定案**（人審裁決，QBANK-05 隨機抽查承接）：官方公告答案 **D（12,500）維持不變**，`revision` 1 → 2——官方計算基礎已查核確認為「每股 $0.5」＝面額 $10 之 **5% 股票股利**（2,100 股）：52,500 － 40,000 ＝ 12,500（育達解析 `FV(25×2,000×1.05)−BV(20×2,000)` 同源）；50% 股利解讀（3,000 股）得 34,900，不在選項中。TCTE 疑義程序 112/5/12 答案確認會議定案、無後續更正公告。`explanationMd` 改以官方基礎逐步計算並新增「歧義說明」段；`errataNote` 由「待人審」框架改為定案記錄。

### Notes

- `bundleVersion` 2026.12.12.2 → **2026.12.12.3**；`minAppSchemaVersion` **維持 7**（純解析文字勘誤——RULES 三.5：不換 ID、遞增 `revision`、同步 CHANGELOG）。`validate_qbank.py --strict` 全綠後 manifest 重算發布（146 files）。

## [v2026.12.12.2] - 2026-12-12

### Added
- **專二（ba-prof-2）110–112 三卷歷屆建檔**（QBANK-07 專二追加批次收口，比照 ba-prof-1／10-15 做法）：`data/questions/ba-prof-2/{110,111,112}.json` 共 **150 題 single_choice**（各 50 題 schema v1）。**110 卷為 99 課綱特例**：頂層 `curriculumGeneration: "99"`＋paper 級 `scopeAdjustment`（note 引官方「110 學年度四技二專統一入學測驗調整考試範圍說明」——COVID 縮減：會計學部分單元不考）；與 108 課綱 index（10-16 擴充後 143 碼）無明確對應之題目掛 `outOfScope: true`＋空 codes（110 Q6 電腦化會計作業——108 會計學大綱無此單元），其餘照 143 碼映射。111/112 卷頂層 `curriculumGeneration: "108"`。
- **既有 113/114 補齊** `"curriculumGeneration": "108"` metadata（題目 ID／答案／題號零變更——T-10-41 持續兌現）。
- **TCTE 對配 150 題零漂移**：三卷答案與官方標準答案 PDF 機器抽取逐題比對一致；建檔當中對配覆檔攔截並修正 4 處初判錯誤（110 Q26 PPC 線內點不具生產效率性、111 Q15 寄銷誤記賒銷之流動資產淨額方向、112 Q8 獨資提取金額之稅額時點、112 Q16 X2–X4 費損含除役負債利息）。
- **110 Q25 官方疑義確認送分題全鏈處理**：標準答案 PDF 之「25 送分」經 `extract_tcte.parse_confirm_errata` 擴充送分題偵測（`sendCreditQuestions`），`validate_qbank` TCTE 對配閘對 `errataNote` 齊備之送分題放行；題檔主答案記原正確選項 B（官方確認說明「第 25 題原正確選項為 B，因分錄借方科目誤植而有瑕疵，公告答案變更為送分」）＋`errataNote` 註記。
- 3 張 300 DPI 純白底 WebP：110 Q26 PPC 圖(一)、110 Q31 MP/AP 曲線圖(二)、112 Q31 短期成本曲線圖(一)（光柵嵌入圖 300 DPI 裁切）；會計分錄表／銀行調節項目／勞動力統計表／所得分配五等分表等資料表格一律 Markdown（RULES 一.3）；跨頁題組（110 g24 銀行調節、111 g23/g49、112 g23/g49）縫合進 `groups[].contextMd`（RULES 五）。
- 新增獨立答案鍵 `data/answer-keys/ba-prof-2/{110,111,112}.json`（自官方標準答案 PDF 獨立鍵入，D-11），Gate2 精確對配全綠（五卷 250 題鍵號集合＝題號集合）。
- `tools/key_audit_log.csv` 補齊 `ba-prof-2` **110–114 全部五卷**抽查列（含原先缺漏之 113、114）：每卷隨機抽 5 題（seed＝20261212＋該卷標準答案 PDF SHA-256 前 8 碼）＋SHA-256 全碼留檔；`result=pending` 待人審抽查（RULES 八.1 同源盲點防護）。
- 試題本副本入庫 `data/papers/ba-prof-2/{110,111,112,114}/`（連同既有 113 齊備五年度，D-37；標準答案 PDF 維持 gitignore 雙層機械忽略——`git check-ignore` 復驗通過）。
- `tools/poc_metrics.csv` 追加 `ba-prof-2` 110–112 三卷實測工時列（D-15）。

### Notes
- `bundleVersion` 2026.12.12.1 → **2026.12.12.2**；`minAppSchemaVersion` **維持 7**（D-32：純 single_choice 批次——manifest 兩段式第十一輪：驗證用以現行版本重算收錄、發布 bump 2026.12.12.2）。**全五科 110–114 共 25 卷歷屆自此齊備**（chinese/english/math-b/ba-prof-1 各 5＋ba-prof-2 5＝25 卷），Phase 10 內容建檔全面收口。
- 112 Q17（FVTPL 出售利益）官方公告答案 12,500 之計算基礎與 IFRS 9 一般算法（淨價款 74,900－成本 40,000＝34,900）存在差異，題檔 `errataNote` 註記並列入 key_audit_log 抽查範圍待人審核對（T-10-44 抽查承接）。

## [v2026.12.12.1] - 2026-12-12

### Added
- **專二（ba-prof-2）課綱 index 補全 92→143 條**（QBANK-05 延伸，比照 ba-prof-1 之 115 大綱 100% 覆蓋基準）：`data/curriculum-index/ba-prof-2.json` 新增 **51 條**（會計學 22＋經濟學 29），總量會計 64（A–Q 十七單元）＋經濟 79（A–S 十九單元）＝143 條。抽取依 10-06 雙引擎法（PyMuPDF rawdict 字元流＋pypdf 全量普查自核）自官方 115 學年度考試大綱【114.08.12 公告】`115-4y-09-2-range.pdf` 逐字建檔；全 143 條補上 `curriculumMapping`（108 課綱部定專業科目「會計學」／「經濟學」——113 學習指引文件碼族 `商管-專-會計`／`商管-專-經濟` 核實）；頂層 provenance 統一 115 大綱 URL。**既有 92 碼零改名零刪減**（officialText/hierarchyPath 逐字不動）。
- **專二章節要點補齊 143/143 碼覆蓋**（QBANK-06 延伸）：`data/curriculum/ba-prof-2.json` 既有 13 章 31 KP **全部保留**（ID 零變更——113/114 既有試題與 App 測試依賴），新增 **15 個知識點**（會計 8＋經濟 7，依 ba-prof-1 密度樣式：Markdown 表格＋`\(\)` 公式＋「常見考法」＋「易錯警示」）、擴充 12 個既有 KP 之 `tcteCodes`＋補強內文（會計 7＋經濟 9 條碼）。頂層 provenance 更新為 115 大綱 URL；9 章 `summaryMd` 隨涵蓋範圍修訂。校對工作表 `tools/fixtures/proofread/ba-prof-2-proofread-10-16.md`（Part 1 index 逐條＋Part 2 KP 變更與機械自檢）。
- coverage report：`ba-prof-2` **143/143 全「有筆記」**（0 無筆記）；全五科 index 0 個 ❌——113/114 既有題目引用與 App 端零影響。

### Notes
- `bundleVersion` 2026.12.11.8 → **2026.12.12.1**；`minAppSchemaVersion` **維持 7**（D-32：純 curriculum 批次，無新內容型別——manifest 兩段式第十輪：驗證用以現行版本重算收錄、發布 bump 2026.12.12.1）。
- `curriculum-index/ba-prof-2.json` 為 repo CI／Phase 11 產線資產，**不進 manifest**（D-07，build_manifest 排除集復驗 PASS）。

## [v2026.12.11.8] - 2026-12-12

### Added
- 新增 110 學年度全科四卷歷屆試題結構化建檔（QBANK-07 D-12 **最後批次——99 課綱末年**，D-06/D-16 特例規則全文落地）：`data/questions/{chinese,english,math-b,ba-prof-1}/110.json` 共 **154 題選擇題＋4 個英文非選作答單位**。四卷頂層 `curriculumGeneration: "99"`＋paper 級 `scopeAdjustment`（note 引官方「110 學年度四技二專統一入學測驗調整考試範圍說明」要點——COVID 縮減：國文應用文部分不考、英文選擇題 42→41 題、數學 B 50→25 題、專一計概部分單元不考；sourceUrl 引 TCTE 官方 110 考試頁＋retrievedAt）。
- 110 題目 tags 依 D-06 主題重疊原則映射：與 108 課綱 index code 明確重疊者照掛（如數學 B 21/25 題、專一商概 25 題全數＋計概 18 題映射數概/數應 codes）；對不上的題目掛 `outOfScope: true`＋空 tcteLearningCodes（數學 B 微分×2／行列式／橢圓／積分共 4 題、專一計概 VB×4／VR／資料處理型態／流程圖共 7 題；chapterId 引最近章節）——**不硬塞 codes**（T-10-33）。coverage report 對 110 卷分「世代 99」獨立區塊呈現，低覆蓋為預期結果非建檔失敗（Pitfall 8）。
- 英文 110 卷為 **questions schema v2**（110 官方卷含非選三大題：填充 1 題 2 格＝2 個 fill_blank、句子重組 1 個 reorder、中譯英 1 個 translate；41 選擇＋4 非選作答單位）——110 不建獨立 schema 版本（D-16 兌現）；**無官方《試題學習指引》之年**，非選參考答案由 executor 對官方卷草擬並於解析註記（比照 111/112，T-10-29 人審抽查時一併目視）。
- 選擇題答案對配：四卷 **154 題與官方標準答案 PDF 機器抽取零漂移**（建檔當中 TCTE 對配閘攔截並修正國文 Q6 語詞多義誤解歸屬、Q18「於」字用法、Q32「目成」承接詞、Q33 祭典空間圖示、專一 Q39 Word 並列文字共 5 處初判錯誤）。
- 新增 17 張 300 DPI 純白底 WebP：國文 Q5 文氏圖／Q8 四格漫畫／Q23 毛豆外銷折線圖／Q33 祭典空間圖示 A–D 逐選項裁圖；數學 B Q1 指數函數圖形 A–D 逐選項裁圖；專一 Q39 Word 文字效果（raster 原生解析）、Q50 物流分揀流程圖＋甲乙元件配對 A–D 逐選項裁圖。資料表格（星座表／溫泉比較表／堂舍營繕上限表／黑熊野放考量表）一律 Markdown（RULES 一.3）。
- 試題本副本入庫 `data/papers/{english,math-b,ba-prof-1}/110/`（著作權法 9(1)(5)，D-37；國文 110 已於 10-14 入庫）。
- 新增獨立答案鍵 `data/answer-keys/{chinese,english,math-b,ba-prof-1}/110.json`（自官方標準答案 PDF 獨立鍵入，D-11；英文僅收錄選擇題 1–41）。Gate2 精確對配全綠。
- `tools/key_audit_log.csv` 追加 110 四卷抽查列：每卷隨機抽 5 題（seed 20261212）＋標準答案 PDF SHA-256 留檔；`result=pending` 待人審抽查（RULES 八.1 同源盲點防護——人工抽查為 end-of-phase UAT 最終閘）。
- `tools/poc_metrics.csv` 追加 110 四卷工時列（含 99 課綱映射的額外觀察）。

### Notes
- `bundleVersion` 2026.12.11.7 → **2026.12.11.8**；`minAppSchemaVersion` **維持 7**（110 含英文非選 v2 已於 10-13 宣告，無需再升版；App 端 /quiz 110 chip 已於 10-03 帶「舊課綱」標記與提示條——本批內容入池後自動生效，零 UI 變更）。
- manifest 兩段式第九輪：Task 1 以現行版本 2026.12.11.7 重算收錄四卷（strict 可輸出）、Task 3 bump 2026.12.11.8 發布。
- **四科 110–114 共 20 卷歷屆建檔至此全部完成**（ba-prof-2 既有 113/114 前例卷另計）——QBANK-07 內容面收束，Phase 10 內容建檔里程碑。

## [v2026.12.11.7] - 2026-12-11

### Added
- 新增國文寫作題庫首發（QBANK-10 內容面）：`data/writing/chinese.json`（writing schema v1 首個真實內容檔）——110–114 五學年度寫作題幹逐字建檔（含引導說明與資料框／話題紀錄之 Markdown 轉錄），kind 依各學年度《國文科寫作測驗評分說明》官方分類：110/111/112/114 為 guided（題意引導寫作）、113 為 info_integration（資訊整合寫作，閱讀包題型首發）。
- 每學年度附該年《寫作測驗評分說明》要點 `payload.scoringGuide`（D-23）：寫作方向要點（directions）＋內容／組織／語言三向度描述（dimensions）＋官方評分說明 PDF 逐卷 provenance（TCTE 非選擇題專區 `{year}Review_CHI.pdf`，retrievedAt 2026-12-11）——Phase 12 WRITING-01/02/03 批改的官方依據文本。
- 113 閱讀包題型 `payload.readingPack`（D-18/D-22）：閱讀文本（IKEA 效應）**全文獨立完整收錄**，provenance.note 註明「與該學年度歷屆選擇題題組同源」（`data/questions/chinese/113.json` chinese-113-37-s1／chinese-113-38-s2 共用文本）＋自用收錄聲明——勘誤須兩處同步（T-10-32）。110–114 實卷核對僅 113 有閱讀包（114 題組 ▲ 標記僅含第 36-38 題，寫作測驗為獨立引導文字；plan must_haves 原述「113／114 閱讀包」經官方卷校正，詳校對工作表）。
- 114 學年度官方佳作範例 1–10 `payload.exemplars`（D-17/D-19/D-21）：手寫答案卷掃描檔 AI 輔助辨識轉錄全文（每篇 `transcribed: true`＋TCTE 公布連結＋retrievedAt＋版權聲明逐字「版權歸原作者／TCTE，僅供個人備考參考」）；executor 自檢一輪，**human-check 終審為最終閘**（T-10-31）；不附掛原稿掃描圖（A5 決策）。收錄範圍照字面僅 114 十篇（Deferred：113 佳作不收）。
- `tcteCodes` 對應國文課綱 index codes（D-34）：110/112 掛 chinese-2-4-x（議論）、111/114 掛 chinese-2-1-1＋(2-4-1／2-2-1)、113 掛 chinese-2-3-x＋2-1-1——executor 判斷掛碼，對照表與理由見 `tools/fixtures/proofread/writing-proofread-10-14.md`（人審可翻案）。
- 試題本副本入庫 `data/papers/chinese/110/110-4y-00-c.pdf`（著作權法 9(1)(5)，D-37；111–114 已於 10-12 入庫）。
- `tools/poc_metrics.csv` 追加寫作題庫建檔工時列。

### Notes
- `bundleVersion` 2026.12.11.6 → **2026.12.11.7**；`minAppSchemaVersion` **維持 7**（D-32：寫作檔僅 v7 App 可載，10-13 已宣告，無需再升版）。
- manifest 兩段式第八輪：Task 1 以現行版本 2026.12.11.6 重算收錄 writing 檔（strict 可輸出）、Task 3 bump 2026.12.11.7 發布。
- 轉錄校對工作表：`tools/fixtures/proofread/writing-proofread-10-14.md`（題幹／kind 依據／tcteCodes 理由／佳作逐篇轉錄信心與待核點；114 學年度《評分說明》官方引文與 4 篇佳作逐字對照）。

## [v2026.12.11.6] - 2026-12-11

### Added
- 新增英文（english）111–114 學年度四卷歷屆試題結構化建檔（QBANK-07 D-12 國英數輪流第四批）：`data/questions/english/{111,112,113,114}.json`，各卷 **questions schema v2**——選擇題 42 題（每題 2 分共 84 分，single_choice）＋**非選擇題三大題 16 分**（第Ⅰ題填充 1 題 2 格＝2 個 fill_blank 作答單位、第Ⅱ題句子重組 1 個 reorder、第Ⅲ題中譯英 1 個 translate，D-14 一格一作答單位粒度；nc-form ID 如 `english-113-nc1-1`）。四卷共 168 題選擇＋16 個非選作答單位，為 **questions schema v2 的第一個真實內容批次**。
- 非選題 payload：fill_blank `acceptableAnswers`（官方公告可接受答案，answer 欄＝acceptableAnswers[0]）、reorder `segments`（官方 5 段提示詞）＋`referenceAnswer`、translate `referenceAnswer`。113/114 參考答案採官方《試題學習指引》非選擇題「公告答案」逐字收錄（113：prefer/wallet、It is good to see that more people work on solving pollution problems.、Some experts say (that) this year will be hotter and wetter than last year.；114：concerts/sold、Knives or scissors are a bad gift choice…、If you receive calls from unknown numbers…）；111/112 無指引之年由 executor 對照官方卷草擬（卷內解析註記，待人審抽查核對，T-10-29）。
- `tcteLearningCodes`：113/114 逐題依官方《試題學習指引》（各 35 頁）之 108 課綱英語文碼（Ac-V-3／B-V-1／C-V-6／D-V-7 式）經 index officialText **逐字對應**為 english-X-Y-Z index code（學習指引公告答案 42×2 題與標準答案 PDF 交叉核對全數一致）；111/112 無指引卷由 executor 對照 index 45 碼映射。
- 選擇題答案對配：四卷 168 題與官方標準答案 PDF 機器抽取**零漂移首次全綠**（建檔當中攔截並修正 112 Q21 連接詞 for 表原因、113 Q30 時刻表條件判讀、114 Q31 對話主客歸屬共 3 處初判錯誤）。
- 新增 9 張 300 DPI 純白底 WebP 附圖：111 Diamond Hotel 住房折線圖（題組 context）＋Jim/Molly 電子郵件 UI mock 裁圖 2 張；112 Monthly Expenses 分組長條圖；113 Hotelcomparison 瀏覽器視窗（兩旅館比較表）UI mock；114 Q35 颱風年份圖 (A)-(D) **逐選項裁圖**（role=option＋optionKey，比照 math-b 114 Q4 慣例）。時刻表、運動社團表、藥品標籤、求職防詐公告、颱風資料表、資費表、女科學家海報等資料面板全數轉 Markdown（RULES 一.3）。
- 新增獨立答案鍵 `data/answer-keys/english/{111,112,113,114}.json`（自官方標準答案 PDF 獨立鍵入，D-11；僅收錄選擇題 1–42——非選三大題為評閱制不進鍵檔）。Gate2 精確對配（鍵號集合＝single_choice 題號集合、無孤兒鍵）全綠。
- 新增 `tools/key_audit_log.csv` english 四卷抽查列：每卷隨機抽 5 題（seed 20261211+year）＋標準答案 PDF SHA-256 留檔；`result=pending` 待人審抽查（抽查者不得為鍵檔產出者，同源盲點防護——人工抽查為 end-of-phase UAT 最終閘；抽查時一併目視非選題參考答案合理性，T-10-29）。
- 試題本 PDF 副本入庫 `data/papers/english/{year}/`（著作權法 9(1)(5)，D-37）；標準答案 PDF 不入 repo（gitignore 機械保證）。
- `tools/extract_tcte.py` 修正：`DEFAULT_PAPER_CODES["english"]` 由 `00-en` 改為 `00-e`（TCTE 下載頁實名，`00-en` 回 HTTP 404——四卷下載全數被擋後經探測釐正）。
- `tools/poc_metrics.csv` 追加 english 四列實測工時（68/63/67/71 分/卷——對話題逐句轉錄與非選題 payload 建檔工時高於字彙題；官方指引碼逐題核實加計 113/114 各約 4 分）。

### Changed
- `manifest.json` bundleVersion bump 至 `2026.12.11.6`（118 files：4 questions＋9 images 收錄），**`minAppSchemaVersion` 由 2 升至 7**（D-32 版本時序——非選題內容首發批次一次宣告：questions schema v2 內容須 App 端 schema v7 方可匯入。v6 舊版 App 經既有 minApp guard 正確拒載並提示升級，避免「不支援的題型」造成整包匯入失敗（Pitfall 2）；v7 App 端 validator 對 questions schemaVersion 1/2 雙接受，bundled seed（v1）不受影響）。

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

## [v2026.12.11.5] - 2026-12-11

### Added
- 新增國文（chinese）111–114 學年度四卷歷屆試題選擇題結構化建檔（QBANK-07 D-12 國英數輪流第三批）：`data/questions/chinese/{111,112,113,114}.json`，各卷 38 題純 single_choice（questions schema v1，每題 2 分共 76 分），寫作測驗（24 分）不進 questions 檔（QBANK-10 由 10-14 以 writing kind 檔承載）；四卷共 152 題、8+9+8+7=32 個閱讀文本題組（`groups[].contextMd` 整併跨欄／框註文本）。
- 長文本轉錄：國文卷以長閱讀文本題組為主（111 應用文之教授/鷗堂日記/華德箱/福鈞茶業/諧鐸/手工具留言板/甲乙煤文/唐太宗特雷默/大唐狄公案；112 孔乙己甲乙文/銘福城市礦山/宏道流瓶史/清代罰則/智囊/銅鏡/宋枕/鞋業王國/論吃飯；113 梅花宴/薩賓婦女/望遠鏡拿反/嚴禁自盡圖賴碑/自行車王國/納貓契/擬人化漁獵/IKEA 效應；114 賴和甲乙文/三個燈具/壯夫縛虎/韓國士大夫岳陽樓/臺灣遠洋漁業/蘭芳公司/冷鏈物流）；資料表格全數轉 Markdown（人生態度量表、茶葉貿易表、藏書目錄檢索、銅鏡演變簡圖、經濟部產量表、遠洋漁業產量表等）；版面殘留（頁碼/浮水印/公告啟事欄/【以下空白】）零殘留。
- 新增 27 張 300 DPI 純白底 WebP 附圖（111 四張：題辭網絡圖、福鈞行程地圖、手工具出口長條圖、彼得原理示意圖；112 七張：李清照／東坡笠屐兩畫、孔乙己觀察圖、宏道流插花圖書影、甲乙插花圖、臺灣人喜歡吃飯的原因圖；113 九張：儒家對聯、五種策略圖、魚骨圖、梅花宴歌詞圖、薩賓雕塑與繪畫、納貓契、IKEA 效應二圖；114 七張：雙氣泡圖、三個燈具圖、世界漁場地圖、漁業產量折線圖、婆羅洲位置圖）；裁圖殘留的選項氣泡指示線與鄰題文字以白底矩形覆蓋清理（比照 math-b 殘留字元清理慣例）。
- 新增獨立答案鍵 `data/answer-keys/chinese/{111,112,113,114}.json`（自官方標準答案 PDF 獨立鍵入，D-11；四卷皆單一答案）。Gate2 精確對配（鍵號集合＝single_choice 題號集合 1–38、無孤兒鍵）＋strict TCTE 對配（152 題答案與官方標準答案 PDF 逐題一致）首次全綠零漂移。
- 新增 `tools/key_audit_log.csv` chinese 四卷抽查列：每卷隨機抽 5 題（seed 20261211+year）＋標準答案 PDF SHA-256 留檔；`result=pending` 待人審抽查（抽查者不得為鍵檔產出者，同源盲點防護——人力抽查為 end-of-phase UAT 最終閘）。
- 試題本 PDF 副本入庫 `data/papers/chinese/{year}/`（著作權法 9(1)(5)，D-37）；標準答案 PDF 不入 repo（gitignore 機械保證）。
- `tcteLearningCodes`：113/114 逐題依官方《試題學習指引》（113 共 29 頁、114 共 27 頁）之 108 課綱學習內容碼（Ab-V-1 式）經 index officialText 逐字對應為 chinese-X-Y-Z index code（單題取該題碼、題組取指引載明之題組碼集合）；111/112 無指引卷由 executor 對照 index 23 碼映射。coverage：chinese 23/23 碼全數有題（國文 index 首度全覆蓋）。
- `tools/extract_tcte.py` 修正：①`DEFAULT_PAPER_CODES["chinese"]` 由 `00-ch` 改為 `00-c`（TCTE 下載頁實名，00-ch 回 HTTP 404）；②`parse_standard_answers` 對全形字母 Ａ–Ｆ 正規化為 ASCII（112 國文 Q36「36 Ｃ」為 U+FF23，原 regex 漏判致 112 僅得 37 答案）。
- `tools/poc_metrics.csv` 追加 chinese 四列實測工時（66/74/79/71 分/卷——長文本題組轉錄工時高於數學 B 13–17 分/卷與專一 16–18 分/卷）。
- `manifest.json` bundleVersion bump 至 `2026.12.11.5`（105 files：4 questions＋27 images 收錄），`minAppSchemaVersion` 維持 2（D-32——純 single_choice 批次，舊版 App 免更新即可於 /quiz 練習國文 111–114 歷屆選擇題）。

---

## [v2026.12.11.4] - 2026-12-11

### Added
- 新增數學 B（math-b）111–114 學年度四卷歷屆試題結構化建檔（QBANK-07 D-12 第二批）：`data/questions/math-b/{111,112,113,114}.json`，各卷 25 題純 single_choice（questions schema v1，每題 4 分共 100 分），無題組（四卷皆獨立單題）；數學公式全數 `\( \)` 定界（禁 `$$`，RULES.md 第一節，CI check_no_double_dollar 硬擋通過）。
- 數學格式轉錄：上標／分數／根號／積分式以 LaTeX 逐字轉錄（如 `\(\frac{31}{64}\)`、`\(\sin^2 10^\circ\)`、`\(\sqrt[3]{a}\)`）、選項內公式同慣例；分段函數與表格（111 表(一)、112 戰績表、113 表(一)、114 表(一)(二)）轉 Markdown。
- 新增 19 張 300 DPI 純白底 WebP 附圖（111 三張：正弦曲線圖／時鐘示意圖／心形招牌圖；112 兩張：倒 V 平板架示意圖／大橋仰角示意圖；113 六張：扇形公園／平行線正方形／三拋物線／繞路三角／聯立不等式帶狀區域／地圖向量；114 八張：擦板平行四邊形（題幹＋四選項逐選項裁圖）、TAIWAN 舉牌三角、三內切圓、黃色網狀線道路示意）；坐標軸與方程式標籤為 PDF 文字層者（113 圖(五)）保留裁圖呈現。
- 新增獨立答案鍵 `data/answer-keys/math-b/{111,112,113,114}.json`（自官方標準答案 PDF 獨立鍵入，D-11；四卷皆單一答案無多可接受答案）。Gate2 精確對配（鍵號集合＝single_choice 題號集合、無孤兒鍵）＋strict TCTE 對配（100 題答案與官方標準答案 PDF 逐題一致）全綠。
- 新增 `tools/key_audit_log.csv` math-b 四卷抽查列：每卷隨機抽 5 題＋標準答案 PDF SHA-256 留檔；`result=pending` 待人審抽查（抽查者不得為鍵檔產出者，同源盲點防護——人力抽查為 merge 前最終閘）。
- 試題本 PDF 副本入庫 `data/papers/math-b/{year}/`（著作權法 9(1)(5)，D-37）；標準答案 PDF 不入 repo（gitignore 機械保證）。
- 每題 `chapterId` 引用 math-b 13 章課綱、`topicTags` 引用 KP id、`tcteLearningCodes` ⊆ math-b index 46 碼（Gate1）；113/114 全 50 題 codes 依官方《試題學習指引》逐題核實（官方 N-10-10 等學習內容碼對應 index code），111/112 由 executor 對照 index 46 碼映射（無指引卷，比照 10-10 先例）。coverage：math-b 42/46 碼有題（本次新增 40 個 code 首度有題）。
- `tools/poc_metrics.csv` 追加 math-b 四列實測工時（D-15 校準：數學科 13–15 分/卷，低於專一 16–18 分/卷——題數減半且題組為零）。
- `manifest.json` bundleVersion bump 至 `2026.12.11.4`（74 files：4 questions＋19 images 收錄），`minAppSchemaVersion` 維持 2（D-32——純 single_choice 批次，舊版 App 免更新即可於 /quiz 練習數學 B 111–114 歷屆）。

---

## [v2026.12.11.3] - 2026-12-11

### Added
- 新增專一（ba-prof-1）111–114 學年度四卷歷屆試題結構化建檔（QBANK-07 D-12 第一批）：`data/questions/ba-prof-1/{111,112,113,114}.json`，各卷 50 題純 single_choice（questions schema v1），跨頁題組縫合進 `groups[].contextMd`（頁碼列／卷首標題清理、表格合併，D-13），每題 `chapterId` 引用 ba-prof-1 24 章課綱、`tcteLearningCodes` ⊆ 專一 index 77 碼（Gate1；113/114 依官方《試題學習指引》逐題核實）。
- 新增 32 張 300 DPI 純白底 WebP 附圖（111 三張曲線／Excel 格／radio 模擬；112 十張含 ABC 柏拉圖、CC 授權標章、Word 直書示範、Excel 畫面與 Q46 四選項截圖；113 十五張含文繞圖／行距／YouTube 操作示範、影像處理四宫格與檔案結構；114 四張含雷達圖、包裝層次、訂購流程與插入表格對話窗）；純文字資料表格依 RULES.md 一.3 轉錄 Markdown、程式碼轉 code block。
- 新增獨立答案鍵 `data/answer-keys/ba-prof-1/{111,112,113,114}.json`（自官方標準答案 PDF 獨立鍵入，D-11）；113 第 7、22 題記錄官方多可接受答案 `["B","C"]`（公告答案變更為 B 或 C 皆可）。Gate2 精確對配（鍵號集合＝single_choice 題號集合、無孤兒鍵）全綠。
- 新增 `tools/key_audit_log.csv` 首批抽查紀錄：每卷隨機抽 5 題（避免固定取頭尾）＋標準答案 PDF SHA-256 留檔；`result=pending` 待人審抽查（抽查者不得為鍵檔產出者，同源盲點防護——人力抽查為 merge 前最終閘）。
- 試題本 PDF 副本入庫 `data/papers/ba-prof-1/{year}/`（著作權法 9(1)(5)，D-37 三層 negation）；標準答案 PDF 不入 repo（`git check-ignore` 於 `tools/.cache_pdfs` 與 `data/papers/**/*-standard.pdf` 雙層機械驗證，T-10-25）。
- 新增 `tools/poc_metrics.csv` 四列實測工時（D-15 校準：四卷批次含跨卷 TCTE 對配修正循環）。

### Changed
- `tools/extract_tcte.py` `parse_standard_answers` 支援官方連寫多可接受答案形式（`7 BC` → `["B","C"]`）——修正後 113 卷 50 題標準答案全數可機器抽取並供 strict TCTE 對配。
- manifest：`bundleVersion` 2026.12.11.2 → 2026.12.11.3，收錄 4 個 questions 檔（`kind: questions`）＋32 張附圖（`kind: image`）；`minAppSchemaVersion` 維持 2（D-32——純 single_choice 批次，舊版 App 免更新即可於 /quiz 練習專一歷屆）；CI-only 的 answer-keys／curriculum-index／papers 不入 manifest。

---

## [v2026.12.11.2] - 2026-12-11

### Added
- 新增數學 B 與專一（商管群）章節要點課綱：`data/curriculum/math-b.json`（13 章 35 知識點，subSubject 分四域：代數與函數／三角函數／幾何與向量／排列組合與機率統計）與 `data/curriculum/ba-prof-1.json`（24 章 57 知識點，subSubject 三分：商業概論 10 章／數位科技概論 7 章／數位科技應用 7 章）。四科章節要點（國文／英文／數學 B／專一）自此全數建檔（QBANK-06 完成點）。
- 數學 B 知識點 `contentMd` 全程採 `\( \)` LaTeX 行內公式（特殊角值表、正餘弦定理、求和公式、對數律、期望值與標準差等），遵守 RULES.md 一（嚴禁 `$$`）；專一依官方課綱 code 體系以五段式全碼引用（商管-專-商概／商管-專-數概／商管-實-數應）。
- 知識點 `tcteCodes` 全數對齊課綱 index codes（math-b 46/46、ba-prof-1 77/77 有筆記，Gate1 referential integrity 硬擋）；coverage report 五科（chinese 23、english 45、math-b 46、ba-prof-1 77、ba-prof-2 92）有筆記節齊備，題數節待歷屆 questions 建檔（10-10 起）填充。
- 兩檔收錄 manifest（`kind: curriculum`）；`minAppSchemaVersion` 維持 2（純 curriculum 批次，D-32——舊版 App 無需更新即可於 /study 瀏覽四科章節要點）。
- 新增人工校對工作表 `tools/fixtures/proofread/curriculum-proofread-10-09.md`（逐章 KP 數／tcteCodes 引用／內容摘要＋5 項校對旗標＋executor 複核修正紀錄；人工逐章校對為最終閘——數學 B 公式密集科加重抽樣 T-10-21、專一 subSubject 歸屬 T-10-22）。

---

## [v2026.12.11.1] - 2026-12-11

### Added
- 新增國文與英文章節要點課綱：`data/curriculum/chinese.json`（14 章 42 知識點）與 `data/curriculum/english.json`（11 章 34 知識點）。章節依教材內容組織（D-33，不遷就共同科目大綱主題邊界）；每章 `summaryMd` 要點、每知識點 `contentMd` 含定義／要點表格／常見考法／易錯警示，遵守 RULES.md 格式規則。
- 知識點 `tcteCodes` 全數對齊課綱 index codes（chinese 23/23、english 45/45 有筆記，Gate1 referential integrity 硬擋）；統測寫作測驗與英文非選作答技巧等內容型知識點無單一對應大綱條目，依 D-34 原則 `tcteCodes` 留空。
- 兩檔收錄 manifest（`kind: curriculum`）；`minAppSchemaVersion` 維持 2（純 curriculum 批次，D-32——舊版 App 無需更新即可於 /study 瀏覽章節要點）。
- 新增人工校對工作表 `tools/fixtures/proofread/curriculum-proofread-10-07.md`（逐章 KP 數／tcteCodes 引用／內容摘要＋5 項校對旗標＋executor 複核修正紀錄；人工逐章校對為最終閘，T-10-17）。
