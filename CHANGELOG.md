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
