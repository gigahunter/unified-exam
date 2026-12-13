# 批次 AI 補充題審題報告：pilot-001

- **產出日期**：2026-12-13
- **Batch Token**：`pilot001`
- **模式**：Dry-Publish（未寫入發布檔）
- **Spec / Pipeline 版本**：1.0.0 / 1.0.0

## 統計摘要

| 項目 | 數值 |
|---|---|
| 總處理題數 | 30 |
| 通過（passed） | 25 |
| 攔截（flagged） | 1 |
| 失敗（error） | 4 |
| 預去重淘汰（dedup_rejected） | 0 |
| 可疑率（(flagged+error)/evaluated） | 16.67% |
| Token 用量（in / out） | 127210 / 297568 |
| 累計費用 | $0.5100 USD |

## 通過題目明細（共 25 題）

### `ai-ba-prof-1-pilot001-1`（ba-prof-1 / 商管-實-數應-A-c）

- **章節 / 知識點**：`ba-prof-1:shuying-documents` / 商業文書排版之應用與通用文件格式轉換 (`ba-prof-1:shuying-documents:layout-and-conversion`)
- **模型（Pass 1 / Pass 2）**：`glm-5.3-flash` / `glm-5.3-flash`
- **雙趟答案**：Pass 1 = `B`｜Pass 2 = `B`｜agreed = `true`

**題幹**

小林任職於企管顧問公司，使用文書處理軟體完成一份對外提案文件後，主管要求輸出的檔案須符合下列需求：(1) 收件者無論使用何種軟體或裝置開啟，版面皆須與原稿一致；(2) 須設定密碼保護，避免未經授權者開啟文件。下列做法何者最適當？

**選項**

- (A) 另存新檔為 ODF（.odt）格式，並設定文件開啟密碼
- (B) 匯出為 PDF 格式，並設定密碼保護與禁止編輯
- (C) 轉存為 HTML 格式，並將檔案發布於公司網站
- (D) 轉存為 JPEG 圖檔，並調整匯出之影像品質

**Pass 1 正解與解析**

**關鍵觀念：** 通用文件格式的特徵與用途配對，以及匯出 PDF 時的安全性設定。

1. PDF 的特徵為跨平台版面固定、不可（易）編輯，用途為對外正式文件與列印稿；匯出 PDF 時可設定密碼保護、禁止編輯等安全性選項，可同時滿足題幹「版面與原稿一致」與「密碼保護」兩項需求。
2. 選項 (A)：ODF（.odt）為開放文件格式，主要用於政府與開源環境交換檔案，檔案本身仍屬可編輯格式，且不同軟體開啟時版面可能改變，無法保證版面與原稿一致。
3. 選項 (C)：HTML 為網頁格式，適合線上發布；將檔案發布於網站供人瀏覽，並無密碼保護機制，不符需求 (2)。
4. 選項 (D)：JPEG 等圖檔屬影像化格式，用途為縮圖預覽、社群發布；將文件轉為圖片僅便於預覽，無法設定密碼保護，亦不適合作為正式對外文件。

故選 (B)。

**Pass 2 盲解理由**

PDF 具跨平台版面固定、不易被編輯的特性，無論收件者使用何種軟體或裝置開啟皆能保持與原稿一致，且匯出 PDF 時可設定密碼保護、禁止編輯等安全性選項，完全符合兩項需求。JPEG 僅是影像化檔案無法設定文件開啟密碼，ODF 版面會隨軟體環境而異，HTML 更無法固定版面與加密，皆不符合要求。

**anchorQuote 原文對照**

> 輸出與列印設定：列印範圍（全部／頁數／選取）、雙面列印、多頁合併列印、匯出 PDF 時的品質與安全性（密碼保護、禁止編輯）。

---

### `ai-ba-prof-1-pilot001-2`（ba-prof-1 / 商管-實-數應-C-b）

- **章節 / 知識點**：`ba-prof-1:shuying-spreadsheet` / 商業實務報表製作 (`ba-prof-1:shuying-spreadsheet:business-reports`)
- **模型（Pass 1 / Pass 2）**：`glm-5.3-flash` / `glm-5.3-flash`
- **雙趟答案**：Pass 1 = `D`｜Pass 2 = `D`｜agreed = `true`

**題幹**

小楊在一家貿易公司實習，被交代以試算表軟體製作公司全年度的銷售報表，內容包含各產品各期的銷售彙總與成長率。關於其報表製作的作法，下列敘述何者錯誤？

**選項**

- (A) 應先確認報表目的與欄位，再規劃資料輸入區與計算區，且兩者宜分離管理
- (B) 可使用樞鈕分析表做多維度彙總，並搭配折線圖呈現銷售趨勢
- (C) 金額欄的千分位格式應以儲存格格式設定，不須逐格手動修改數字
- (D) 原始資料與計算結果應存放於同一區域，以便同時修改與維護

**Pass 1 正解與解析**

**關鍵觀念：** 商業實務報表的品質要點在於原始資料與計算結果「分區管理」，避免公式被資料覆寫；數字格式以儲存格格式設定，而非手動改數字。

1. (A) 正確：報表製作流程應先確認報表目的與欄位，再規劃資料輸入區與計算區（分離），故兩者宜分離管理。
2. (B) 正確：銷售報表常用樞鈕表做多維度彙總，並搭配折線圖呈現銷售趨勢。
3. (C) 正確：千分位等數字格式應透過儲存格格式設定，不會改變原始數值，無須逐格手動修改。
4. (D) 錯誤：原始資料與計算結果應分區管理（避免覆寫公式），若存放於同一區域，輸入資料時容易覆寫公式，是報表出錯的常見原因。

故選 (D)。

**Pass 2 盲解理由**

報表製作品質要點明確指出原始資料與計算結果應分區管理，以避免資料覆寫公式導致報表出錯，故「存放於同一區域以便同時修改與維護」的敘述錯誤。其餘選項：樞鈕分析表搭配折線圖呈現趨勢、千分位以儲存格格式設定、先確認報表目的再規劃輸入區與計算區分離管理，皆為教材所述的正確作法。

**anchorQuote 原文對照**

> 原始資料與計算結果分區管理（避免覆寫公式）；使用儲存格格式（千分位、日期）而非手動改數字；條件格式標示異常（低庫存紅字）；列印設定（標題列重複、縮放至一頁寬）。

---

### `ai-ba-prof-1-pilot001-3`（ba-prof-1 / 商管-實-數應-D-c）

- **章節 / 知識點**：`ba-prof-1:shuying-cloud` / 雲端影音資源之應用與行動裝置 App 之應用 (`ba-prof-1:shuying-cloud:media-and-mobile-apps`)
- **模型（Pass 1 / Pass 2）**：`glm-5.3-flash` / `glm-5.3-flash`
- **雙趟答案**：Pass 1 = `B`｜Pass 2 = `B`｜agreed = `true`

**題幹**

小華剛買新手機，在安裝 App 與使用雲端影音平台的過程中，出現下列 ① 至 ⑤ 的情境敘述，下列哪一個選項的組合完全正確？
① App 應從官方商店（如 Google Play、App Store）下載安裝，避免安裝來路不明的程式
② 計算機 App 安裝時要求取得「位置」權限，與其功能相符，應直接同意授權
③ App 推出更新版本時應定期更新，以修補已知的安全漏洞
④ 為方便同學課後複習，可將串流平台上的付費教學影片錄製後重製轉傳給同班同學
⑤ 使用串流平台觀看影片時，必須將影片完整下載到手機後才能開始播放

**選項**

- (A) ①、②
- (B) ①、③
- (C) ③、④
- (D) ③、⑤

**Pass 1 正解與解析**

**關鍵觀念：** 行動裝置 App 的安全使用原則與雲端影音的版權、串流觀念。

1. ① 正確：App 應從官方商店安裝，避免下載來路不明的程式而遭植入惡意軟體。
2. ③ 正確：定期更新 App 可取得安全修補，避免殘留已知漏洞。
3. ② 錯誤：App 的權限要求應與功能相符，計算機不需要位置資訊，要求「位置」權限即不合理，不應直接同意授權。
4. ④ 錯誤：串流影片的版權屬平台與權利人，錄製重製轉傳可能構成侵權，即使僅供同學複習，也不屬於合理使用。
5. ⑤ 錯誤：串流是指不需完整下載即可線上播放；若需離線觀看，應使用平台提供的離線下載功能。
6. 完全正確的組合為 ①、③，故選 (B)。

**Pass 2 盲解理由**

①從官方商店安裝 App 可避免來路不明程式，③定期更新可修補已知安全漏洞，兩者均正確。②計算機 App 要求位置權限與功能不符、違反最小權限原則；④錄製重製轉傳付費串流影片可能侵權；⑤串流的特點是線上邊播邊看、不需完整下載即可播放，故僅①③正確。

**anchorQuote 原文對照**

> 串流影片的版權屬平台與權利人——錄製重製轉傳可能侵權；App 權限應與功能相符（計算機要求位置權限即不合理）；未更新的 App 可能殘留已知漏洞。

---

### `ai-ba-prof-1-pilot001-4`（ba-prof-1 / 商管-實-數應-E-b）

- **章節 / 知識點**：`ba-prof-1:shuying-image` / 影像處理軟體操作、修補美化與輸出列印 (`ba-prof-1:shuying-image:editing-and-output`)
- **模型（Pass 1 / Pass 2）**：`glm-5.3-flash` / `glm-5.3-flash`
- **雙趟答案**：Pass 1 = `A`｜Pass 2 = `A`｜agreed = `true`

**題幹**

小凱以數位相機拍攝旅遊合照，事後發現照片角落有路人入鏡，且朋友眼睛因閃光燈照射出現紅色反光，遂以影像處理軟體進行修補。關於其修補操作的敘述，下列何者正確？

**選項**

- (A) 可使用仿製印章工具取樣周圍像素，將入鏡的路人修除
- (B) 可使用色階與曲線工具調整明暗對比，藉此移除眼睛的紅色反光
- (C) 為保留原始影像完整，所有修補動作應直接在背景圖層上進行
- (D) 修補完成後若要保留圖層供日後修改，應將檔案匯出成 JPEG 格式

**Pass 1 正解與解析**

**關鍵觀念：** 相片修補與美化工具的用途、圖層概念與檔案管理方式。

1. 仿製印章工具可取樣周圍像素進行覆蓋修復，常用於修除照片中的雜物或入鏡路人，(A) 正確。
2. 色階與曲線的功能是調整影像的明暗對比；移除紅眼應使用紅眼移除工具，兩者用途不同，(B) 錯誤。
3. 在背景圖層直接修改會破壞原始影像，修補動作應於新增圖層上進行，才能獨立編輯、互不干擾，(C) 錯誤。
4. JPEG 為合併壓縮後的交付檔格式，無法保留圖層；欲保留圖層供日後修改，應儲存原始檔（保留圖層），(D) 錯誤。故選 (A)。

**Pass 2 盲解理由**

仿製印章工具的用途正是透過取樣周圍像素來覆蓋並修除畫面中的雜物（如入鏡路人），符合選項D的敘述。選項A錯誤，因為直接在背景圖層修改會破壞原始影像；選項B錯誤，JPEG不支援圖層，保留圖層應存原始檔格式；選項C錯誤，色階與曲線用於調整明暗對比，紅眼應使用紅眼移除等專門修補功能處理。

**anchorQuote 原文對照**

> 仿製印章修雜物、紅眼移除、瑕疵修復、人像柔膚。

---

### `ai-ba-prof-1-pilot001-5`（ba-prof-1 / 商管-實-數應-F-c）

- **章節 / 知識點**：`ba-prof-1:shuying-web` / 網頁檔案格式、網站規劃、版面設計、表單製作與網站架設管理 (`ba-prof-1:shuying-web:design-and-site-management`)
- **模型（Pass 1 / Pass 2）**：`glm-5.3-flash` / `glm-5.3-flash`
- **雙趟答案**：Pass 1 = `A`｜Pass 2 = `A`｜agreed = `true`

**題幹**

某手作烘焙工作室完成產品形象網頁的設計後，準備將網站正式上線營運。下列有關網站架設與管理維護的敘述，何者正確？

**選項**

- (A) 註冊網域名稱後，應將 DNS 指向存放網頁檔案的主機，使用者才能透過該網址瀏覽網站
- (B) 網頁檔案以 FTP 上傳至主機、網站成功上線後，即無須再進行資料備份與安全更新
- (C) 網頁檔案僅能儲存於自購的實體伺服器，租用虛擬主機或雲端伺服器無法存放網頁檔
- (D) 流量分析是網頁設計階段的版面美化工作，應於網站上架前完成，與上線後的管理維護無關

**Pass 1 正解與解析**

**關鍵觀念：** 網站架設流程為「申請網址 → 租用主機 → 上傳檔案 → 管理維護」，其中管理維護包含內容更新、資料備份、安全更新與流量分析。

1. 註冊網域名稱後，須將 DNS 指向存放網頁檔案的主機，使用者才能透過該網址連上網站瀏覽內容，故 (A) 正確。
2. (B) 錯誤：網站上線只是開始，定期資料備份與安全更新是上線後必要的管理維護工作，並非上線即完成所有工作。
3. (C) 錯誤：租用虛擬主機或雲端伺服器即可存放網頁檔案，不須自購實體伺服器。
4. (D) 錯誤：流量分析屬於網站上線後的管理維護工作，用以掌握訪客行為與網站營運狀況，並非設計階段的版面美化工作。
5. 故選 (A)。

**Pass 2 盲解理由**

註冊網域名稱後必須將 DNS 指向存放網頁檔案的主機，使用者才能透過該網址連到網站，這正是網站架設流程中「申請網址」步驟的正確做法。其餘敘述皆錯：網站上線後仍須定期備份與安全更新，流量分析屬於上線後的管理維護工作，且網頁檔亦可存放於租用的虛擬主機或雲端伺服器。

**anchorQuote 原文對照**

> 網站上線只是開始——定期備份與更新是管理工作的一部分。

---

### `ai-ba-prof-1-pilot001-6`（ba-prof-1 / 商管-專-商概-E-a）

- **章節 / 知識點**：`ba-prof-1:shangai-chains-and-micro` / 傳統商店經營與連鎖經營管理 (`ba-prof-1:shangai-chains-and-micro:traditional-store-and-chains`)
- **模型（Pass 1 / Pass 2）**：`glm-5.3-flash` / `glm-5.3-flash`
- **雙趟答案**：Pass 1 = `D`｜Pass 2 = `D`｜agreed = `true`

**題幹**

阿川伯在社區經營雜貨店二十多年，近年因連鎖超市進駐商圈，業績逐漸下滑，決定加入某連鎖超市體系以提升競爭力。雙方約定：店面與營運資金均由阿川伯自行負擔，除向總部集中採購並懸掛統一品牌招牌外，其餘商品陳列、營業時間與員工雇用等日常經營決策，均保留高度自主權而不受總部規範限制。此種連鎖經營型態應屬於下列何者？

**選項**

- (A) 直營連鎖
- (B) 委託加盟
- (C) 特許加盟
- (D) 自願加盟

**Pass 1 正解與解析**

**關鍵觀念：** 自願加盟（VC）的經營權與所有權均屬於加盟店，各店保留高度自主，僅在採購與品牌上與總部合作。

1. 題幹指出「店面與營運資金均由阿川伯自行負擔」，門市所有權屬於加盟店，可先排除由總部直接投資經營各門市的直營連鎖，以及店面為總部所有、總部將既有門市委託加盟主經營的委託加盟。
2. 「僅向總部集中採購並懸掛統一品牌招牌」，且商品陳列、營業時間、員工雇用等日常決策保留高度自主權、不受總部規範限制，完全符合自願加盟「各店保留高度自主，僅採購與品牌合作」的特徵。
3. 特許加盟雖同樣由加盟主自費開店並使用總部品牌，但須遵循總部規範（如標準作業程序、商品結構等），自主權明顯低於自願加盟，與題幹「不受總部規範限制」的描述不符，為本題主要誘答選項。
4. 依上述判斷，此連鎖經營型態為自願加盟，故選 (D)。

**Pass 2 盲解理由**

題幹中店面與營運資金均由阿川伯自行負擔，所有權與經營權皆屬加盟店，且僅向總部集中採購並懸掛統一品牌招牌，其餘商品陳列、營業時間、員工雇用等日常決策保留高度自主而不受總部規範限制，正符合自願加盟「各店保留高度自主、僅採購與品牌合作」的特徵。特許加盟雖也是加盟主自費開店並使用總部品牌，但須遵循總部規範與SOP，與題幹所述「不受總部規範限制」不符，故選自願加盟。

**anchorQuote 原文對照**

> 自願加盟保留最大自主權，與特許加盟（須遵循總部規範）不同；直營連鎖員工是總部雇用，與加盟主自聘不同。

---

### `ai-ba-prof-2-pilot001-1`（ba-prof-2 / 商管-專-會計-A-a）

- **章節 / 知識點**：`ba-prof-2:acct-basics` / 會計的意義、功能與種類 (`ba-prof-2:acct-basics:accounting-meaning-function`)
- **模型（Pass 1 / Pass 2）**：`glm-5.3-flash` / `glm-5.3-flash`
- **雙趟答案**：Pass 1 = `A`｜Pass 2 = `A`｜agreed = `true`

**題幹**

甲公司會計人員小華於 X1 年度執行下列工作：
① 將當年度發生的銷貨、進貨等交易事項，依發生時間先後順序完整記載於日記簿
② 期末根據總分類帳各帳戶餘額，編製資產負債表及綜合損益表，傳達給銀行、投資人等使用者
③ 將日記簿中各筆分錄，按會計項目分別過入總分類帳各帳戶，歸類整理
④ 計算並分析該年度財務報表數字變動的原因，提出建議供管理階層作成決策參考
上述 ①②③④ 依序分別屬於會計的哪一項功能？

**選項**

- (A) 記錄功能、報導功能、分類彙總、解釋功能
- (B) 記錄功能、分類彙總、報導功能、解釋功能
- (C) 記錄功能、報導功能、分類彙總、資訊傳達
- (D) 分類彙總、報導功能、記錄功能、解釋功能

**Pass 1 正解與解析**

**關鍵觀念：** 會計係以貨幣為衡量單位，對交易事項加以辨認、記錄、衡量、彙總與報導的資訊系統（服務性活動），其功能包括記錄、分類彙總、報導、解釋與資訊傳達；判斷時應抓住各項工作的核心動作（記載、歸類、編表傳達、分析）。

1. ① 依時間先後順序將交易完整記載於日記簿 → **記錄功能**（將交易事項依序完整記載於帳簿）。
2. ② 編製資產負債表、綜合損益表傳達給銀行、投資人 → **報導功能**（編製財務報表傳達資訊）。
3. ③ 將分錄按會計項目過入總分類帳歸類整理（過帳） → **分類彙總**（將雜亂資料按會計項目歸類整理）。
4. ④ 分析報表數字變動原因並提出建議供決策參考 → **解釋功能**（分析報表數字供決策參考），故選 (A)。

**誘答解析：**
- (B) 誤將「編製報表」當成分類彙總：分類彙總指將雜亂資料按會計項目歸類整理（過帳階段），依帳戶餘額編製報表並對外傳達屬報導功能。
- (C) 誤將 ④ 當成資訊傳達：資訊傳達係會計將處理結果傳達給使用者以助其作成決策之整體目的；針對報表數字加以分析並提出建議，屬解釋功能。
- (D) 誤將「記載日記簿」當成分類彙總、將「過帳」當成記錄功能：日記簿係按交易發生順序逐筆記載，屬記錄功能；過帳係按會計項目歸類整理，屬分類彙總。

**Pass 2 盲解理由**

① 依時間先後順序將交易完整記載於日記簿屬「記錄功能」；② 期末編製資產負債表與綜合損益表傳達給使用者屬「報導功能」；③ 將分錄按會計項目過入總分類帳歸類整理屬「分類彙總」。④ 計算並分析報表數字變動原因、提出建議供決策參考，屬「解釋功能」而非僅單純提供資訊的「資訊傳達」，故選項 B 的對應完全正確。

**anchorQuote 原文對照**

> 係以貨幣為衡量單位，對經濟活動之交易事項加以辨認、記錄、衡量、彙總與報導，並將結果傳達給使用者以助其作成決策的資訊系統（服務性活動）。

---

### `ai-ba-prof-2-pilot001-2`（ba-prof-2 / 商管-專-會計-B-a）

- **章節 / 知識點**：`ba-prof-2:acct-basics` / 會計循環的基本認識 (`ba-prof-2:acct-basics:cycle-overview`)
- **模型（Pass 1 / Pass 2）**：`glm-5.3-flash` / `glm-5.3-flash`
- **雙趟答案**：Pass 1 = `D`｜Pass 2 = `D`｜agreed = `true`

**題幹**

有關會計循環之會計程序，下列敘述何者錯誤？

**選項**

- (A) 調整與結帳均屬期末辦理之會計工作，試算表則可於期間中隨時編製
- (B) 迴轉分錄係於次期期初將上期應計收入、應計費用等特定調整分錄沖回，使次期記帳簡化
- (C) 期末編製財務報表前，應先完成調整程序，以允當表達各帳戶之餘額
- (D) 所有期末調整分錄均應於次期期初作迴轉分錄，使虛帳戶餘額歸零並將實帳戶結轉

**Pass 1 正解與解析**

**關鍵觀念：** 會計循環各步驟辦理時點之區分（期間內工作 vs. 期末工作），以及迴轉分錄之適用對象與目的。

1. 依會計循環步驟，調整（應計、遞延、估計項目）與結帳（虛帳戶結清、實帳戶結轉）均屬期末步驟；試算表可於期間中隨時編製，以檢查帳簿記載有無錯誤，(A) 敘述正確（誤將試算表與「結帳後試算表」之編製時點混淆者，易誤選本選項）。
2. 迴轉分錄係於次期期初將上期特定調整分錄（應計收入、應計費用）沖回，使次期記帳簡化，(B) 敘述正確。
3. 期末應先完成調整程序，使各帳戶餘額允當後，再依工作底稿編製財務報表，(C) 敘述正確。
4. 非所有調整均需迴轉，僅應計收入、應計費用等應計項目宜於次期期初迴轉，估計項目（如各項折舊）之調整不宜迴轉；且「使虛帳戶餘額歸零並結轉實帳戶」係結帳分錄之目的，並非迴轉分錄之功能，(D) 敘述錯誤。

故選 (D)。

**Pass 2 盲解理由**

選項 A 錯誤：迴轉分錄僅適用於應計收入、應計費用等應計項目之調整分錄，估計項目（如折舊、呆帳）不宜迴轉，並非所有調整分錄均需於次期期初沖回；且使虛帳戶歸零、實帳戶結轉屬「結帳」程序之功能，與迴轉分錄之目的（簡化次期記帳）不符。選項 B、C、D 分別正確描述調整先於編表、期末與期間工作之區分，以及迴轉分錄之定義。

**anchorQuote 原文對照**

> 迴轉分錄係於次期期初將上期特定調整分錄（應計收入、應計費用）沖回，使次期記帳簡化；非所有調整均需迴轉。

---

### `ai-ba-prof-2-pilot001-3`（ba-prof-2 / 商管-專-會計-I-a）

- **章節 / 知識點**：`ba-prof-2:acct-01` / 結帳、結帳後試算表與綜合損益表 (`ba-prof-2:acct-01:closing-and-statements`)
- **模型（Pass 1 / Pass 2）**：`glm-5.3-flash` / `glm-5.3-flash`
- **雙趟答案**：Pass 1 = `C`｜Pass 2 = `C`｜agreed = `true`

**題幹**

乙公司 X5 年 1 月 1 日「保留盈餘」為貸餘 $ 120,000，X5 年度調整後之收益與費損資料如下：營業收入合計 $ 500,000、營業成本及費用合計 $ 420,000、營業外收益 $ 30,000、營業外費損 $ 45,000；X5 年底經董事會決議宣告現金股利 $ 50,000，惟尚未發放。該公司期末已依權責發生基礎完成調整，並將各項收益與費損等虛帳戶結清轉入「本期損益」，則該公司 X5 年底結帳後試算表中「保留盈餘」之餘額為何？

**選項**

- (A) $ 15,000
- (B) $ 165,000
- (C) $ 135,000
- (D) $ 185,000

**Pass 1 正解與解析**

**關鍵觀念：** 結帳時各項收益與費損等虛帳戶結清轉入「本期損益」後，本期損益餘額再結轉保留盈餘；宣告現金股利之借餘（虛帳戶）於結帳時亦結轉借記保留盈餘，而「應付股利」為實帳戶（負債），留存於結帳後試算表。

**正確算式：**
1. 營業利益 \( = 500,000 - 420,000 = 80,000 \)。
2. 本期淨利 \( = 80,000 + 30,000 - 45,000 = 65,000 \)。
3. 結帳後「保留盈餘」\( = 120,000 + 65,000 - 50,000 = 135,000 \)，故選 (C)。

**誘答分析：**
- (A) $ 15,000：期間／邊界誤算，漏加期初保留盈餘 $ 120,000，僅誤計 \( 65,000 - 50,000 = 15,000 \)。
- (B) $ 165,000：借貸方向顛倒，誤將營業外費損 $ 45,000 加回、營業外收益 $ 30,000 扣除，淨利誤為 \( 80,000 + 45,000 - 30,000 = 95,000 \)，期末保留盈餘誤為 \( 120,000 + 95,000 - 50,000 = 165,000 \)。
- (D) $ 185,000：係數遺漏，漏減宣告現金股利 $ 50,000，誤為 \( 120,000 + 65,000 = 185,000 \)。

**Pass 2 盲解理由**

本期淨利 = 營業收入 $500,000 − 營業成本及費用 $420,000 + 營業外收益 $30,000 − 營業外費損 $45,000 = $65,000。結帳後保留盈餘 = 期初 $120,000 + 本期淨利 $65,000 − 已宣告現金股利 $50,000（宣告即認列為應付股利負債並減少保留盈餘）= $135,000，故選擇 $135,000 的選項。

**anchorQuote 原文對照**

> 結帳將收益與費損等**虛帳戶**結清轉入「本期損益」後再結轉資本／保留盈餘；資產、負債與權益等**實帳戶**則結轉下期，故結帳後試算表僅包含實帳戶。

---

### `ai-ba-prof-2-pilot001-4`（ba-prof-2 / 商管-專-會計-I-b）

- **章節 / 知識點**：`ba-prof-2:acct-02` / 年數合計法與直線法折舊 (`ba-prof-2:acct-02:depreciation`)
- **模型（Pass 1 / Pass 2）**：`glm-5.3-flash` / `glm-5.3-flash`
- **雙趟答案**：Pass 1 = `B`｜Pass 2 = `B`｜agreed = `true`

**題幹**

甲公司於 X1 年 1 月 1 日購入機器一部，成本 $ 360,000，估計耐用年限 5 年，殘值 $ 60,000，購入當日即投入使用並開始計提折舊。若分別採直線法與年數合計法提列折舊，則下列敘述何者正確？

**選項**

- (A) 採年數合計法，X2 年之折舊費用為 $ 100,000
- (B) 採兩種方法計算之 X3 年折舊費用金額相等
- (C) 採直線法，X4 年底之帳面金額為 $ 240,000
- (D) 採年數合計法，X4 年折舊費用較 X3 年減少 $ 40,000

**Pass 1 正解與解析**

**關鍵觀念：** 年數合計法第 \(k\) 年折舊費用 \(= (C - S) \times \frac{n - k + 1}{n(n+1)/2}\)，直線法每年折舊費用 \(= \frac{C - S}{n}\)。耐用年限 5 年時，年數合計法第 3 年分數 \(\frac{3}{15} = \frac{1}{5}\)，恰與直線法每年折舊分數相等，故兩法折舊費用于第 3 年交叉相等。

1. 可折舊成本 \(= 360,000 - 60,000 = 300,000\)，直線法每年折舊費用 \(= 300,000 \div 5 = 60,000\)。
2. 年數合計法分母 \(= \frac{5 \times (5+1)}{2} = 15\)。
3. 年數合計法各年折舊費用：X1 年 \(= 300,000 \times \frac{5}{15} = 100,000\)；X2 年 \(= 300,000 \times \frac{4}{15} = 80,000\)；X3 年 \(= 300,000 \times \frac{3}{15} = 60,000\)；X4 年 \(= 300,000 \times \frac{2}{15} = 40,000\)；X5 年 \(= 300,000 \times \frac{1}{15} = 20,000\)。
4. X3 年直線法與年數合計法之折舊費用均為 $ 60,000，金額相等，選 (B)。

**誘答設計：**
- (A) 期間錯位：誤將 X1 年之分數 \(\frac{5}{15}\) 套用於 X2 年，X2 年正確折舊費用應為 $ 80,000。
- (C) 觀念混淆：誤將 X4 年底累計折舊 \(60,000 \times 4 = 240,000\) 當作帳面金額，正確帳面金額 \(= 360,000 - 240,000 = 120,000\)。
- (D) 係數誤用：年數合計法每年遞減金額 \(= 300,000 \div 15 = 20,000\)，故 X4 年較 X3 年減少 $ 20,000，非誤用兩年分數差 \(\frac{2}{15}\) 所得之 $ 40,000。

**Pass 2 盲解理由**

直線法每年折舊為 \( (360,000-60,000)/5 = 60,000 \)，年數合計法 X3 年折舊為 \( 300,000 \times 3/15 = 60,000 \)，兩法 X3 年折舊費用相等。其餘選項：直線法 X4 年底帳面金額應為 \( 360,000-60,000 \times 4 = 120,000 \)（非 240,000）；年數合計法 X4 年折舊 40,000 較 X3 年 60,000 僅減少 20,000；X2 年折舊應為 \( 300,000 \times 4/15 = 80,000 \)（非 100,000），故僅選項 C 正確。

**anchorQuote 原文對照**

> 年數合計法分母為 \(\frac{n(n+1)}{2}\)，第 \(k\) 年折舊費用為 \((C - S) \times \frac{n - k + 1}{n(n+1)/2}\)。

---

### `ai-chinese-pilot001-1`（chinese / chinese-1-1-3）

- **章節 / 知識點**：`chinese:words-idioms` / 成語的理解與運用 (`chinese:words-idioms:idiom-usage`)
- **模型（Pass 1 / Pass 2）**：`glm-5.3-flash` / `glm-5.3-flash`
- **雙趟答案**：Pass 1 = `C`｜Pass 2 = `C`｜agreed = `true`

**題幹**

下列文句中的成語，何者使用最恰當？

**選項**

- (A) 這篇文章「文不加點」，全篇未加任何標點符號，讀來十分吃力。
- (B) 這次反毒宣導活動，由班長「首當其衝」，率先上臺宣讀誓詞。
- (C) 詐騙集團「處心積慮」，假冒檢察官誘騙民眾匯款，終究難逃法網。
- (D) 弟弟正值「豆蔻年華」，生得眉清目秀，頗受同學歡迎。

**Pass 1 正解與解析**

**正解：(C)**

- (C) 「處心積慮」為貶義成語，指千方百計、**蓄謀已久**（多指籌畫壞事）；句中主語「詐騙集團」屬負面對象，褒貶色彩與適用對象皆恰當，故為正確選項。
- (A) 「文不加點」的「點」指**塗改**，形容寫作一氣呵成、不需修改，並非「不加標點符號」；選項誤解其字面義。
- (B) 「首當其衝」指**最先受到攻擊或遭受災難**，並非「率先、首先」；選項誤作「第一個上臺」。
- (D) 「豆蔻年華」**專指女子十三四歲**，不適用於男性，句中用於「弟弟」屬對象誤用。

解題關鍵：判斷成語運用時，應先確認其**褒貶色彩**與**適用對象**，再檢查字面義是否被誤解。

**Pass 2 盲解理由**

「處心積慮」為貶義成語，指蓄謀已久、千方百計地算計，用於形容詐騙集團假冒檢察官誘騙民眾，貶義色彩與對象皆恰當。A 選項「豆蔻年華」僅適用於十三四歲的女子，不能形容弟弟；C 選項「文不加點」的「點」指塗改，意為寫作一氣呵成無需修改，並非「未加標點」；D 選項「首當其衝」指最先受到攻擊或遭受災難，並非「率先、首先」之意。

**anchorQuote 原文對照**

> 判斷褒貶與對象是第一優先——先問「此處該褒或貶」「適用對象為何」，再檢查字面義是否被誤解。

---

### `ai-chinese-pilot001-2`（chinese / chinese-2-5-2）

- **章節 / 知識點**：`chinese:applied-writing` / 應用文本的表達要領 (`chinese:applied-writing:expression-tips`)
- **模型（Pass 1 / Pass 2）**：`glm-5.3-flash` / `glm-5.3-flash`
- **雙趟答案**：Pass 1 = `A`｜Pass 2 = `A`｜agreed = `true`

**題幹**

應用文寫作講究語體得體，稱呼對方須用敬辭，稱呼自己須用謙辭。小華撰寫邀請函，邀請同學小玲全家出席父親的壽宴，信稿中寫了下列四句，何者的用語完全正確？

**選項**

- (A) 家父七十壽宴訂於本週六中午，敬請令尊、令堂撥冗蒞臨。
- (B) 屆時舍兄將在門口迎接，令妹與同窗好友亦歡迎一同前來。
- (C) 壽宴結束後，歡迎令弟撥空到寒舍，與家弟一起複習功課。
- (D) 壽宴流程已寫成一篇短文，這篇大作將隨喜帖附上，敬請過目。

**Pass 1 正解與解析**

**正解：(A)**
- **(A) 正確**：稱自己的父親用謙辭「家父」；稱對方（小玲）的父母用敬辭「令尊」、「令堂」，敬謙方向無誤。
- **(B) 錯誤**：「舍」用於較自己年幼的平輩或晚輩親屬，兄長是長於自己的親屬，應稱「家兄」而非「舍兄」；「令妹」敬稱對方的妹妹則正確。
- **(C) 錯誤**：「令弟」敬稱對方的弟弟、「寒舍」謙稱自己的住處皆正確，但稱自己的弟弟屬平輩親屬，應用「舍弟」而非「家弟」。
- **(D) 錯誤**：「大作」是敬稱他人作品的敬辭，稱自己的作品應用謙辭「拙作」，敬謙方向顛倒。

**Pass 2 盲解理由**

「家父」是稱自己父親的謙辭，「令尊」、「令堂」是稱對方父母的敬辭，故B句用語完全正確。A稱自己兄長應用「家兄」而非「舍兄」，C稱自己弟弟應用「舍弟」而非「家弟」，D稱自己的文章應用謙辭「拙作」而非敬辭「大作」。

**anchorQuote 原文對照**

> 常見考法：敬謙辭選用——先判「稱誰」，再判「敬或謙」的方向。易錯警示：家父／舍弟的區分——長輩用「家」（家父、家兄），晚輩用「舍」（舍弟、舍妹）；同輩親屬「舍」、長輩親屬「家」。

---

### `ai-english-pilot001-1`（english / english-1-3-1）

- **章節 / 知識點**：`english:core-vocabulary` / 常見英文標示與生活用語 (`english:core-vocabulary:signs-and-daily`)
- **模型（Pass 1 / Pass 2）**：`glm-5.3-flash` / `glm-5.3-flash`
- **雙趟答案**：Pass 1 = `A`｜Pass 2 = `A`｜agreed = `true`

**題幹**

When Nancy saw the sign "________" on the door of the meeting room, she knew that her manager was having a meeting inside, so she decided to come back later.

**選項**

- (A) Occupied
- (B) Staff Only
- (C) On Sale
- (D) No Smoking

**Pass 1 正解與解析**

**關鍵觀念：** Occupied＝「使用中」，表示該空間目前正有人在使用。

題幹指出經理正在會議室裡開會，因此門上的標示應為 Occupied（使用中），Nancy 才會決定稍後再來，故選 (A)。

(B) Staff Only（員工專用）表示該處僅限員工進入，說明的是「進入資格」，並未表示房間「正在使用中」，為本題最強誘答選項；(C) On Sale（特價）用於商品促銷情境；(D) No Smoking（禁止吸菸）屬於禁止類標示，皆與「經理在內開會、稍後再來」的語境不符。

**Pass 2 盲解理由**

門上標示「Occupied（使用中）」表示該空間正在被使用，Nancy 看到後得知經理正在裡面開會，因此決定稍後再來。Staff Only（員工專用）、On Sale（特價中）與 No Smoking（禁止吸菸）均無法表達「房間目前有人正在使用」的語意，故不選。

**anchorQuote 原文對照**

> Staff Only（員工專用）、Occupied（使用中）。

---

### `ai-english-pilot001-2`（english / english-1-3-4）

- **章節 / 知識點**：`english:core-vocabulary` / 職場常用詞語 (`english:core-vocabulary:workplace`)
- **模型（Pass 1 / Pass 2）**：`glm-5.3-flash` / `glm-5.3-flash`
- **雙趟答案**：Pass 1 = `C`｜Pass 2 = `C`｜agreed = `true`

**題幹**

Before asking the client for payment, the company usually sends out the ________, which lists the price of each product and the total amount to be paid.

**選項**

- (A) agenda
- (B) interview
- (C) invoice
- (D) promotion

**Pass 1 正解與解析**

**關鍵觀念：** invoice＝「發票、帳單」，指公司出貨後寄給客戶、列明各項產品價格與應付總額的付款文件。

「向客戶收款前，公司會先寄出發票，上面列有每項產品的價格與應付總金額」，故選 (C) invoice；(A) agenda（議程）、(B) interview（面試）、(D) promotion（升遷；促銷）雖皆為職場常見詞語，但與「列明價格與總金額」的付款情境無關。

**Pass 2 盲解理由**

題幹描述公司在向客戶請款前寄出、列明各項產品價格與應付總額的文件，這正是 invoice（發票／帳單）的定義。agenda 指會議議程，interview 指面試，promotion 指促銷或晉升，均與請款文件無關，故選 invoice。

**anchorQuote 原文對照**

> resume（履歷）、interview、deadline、colleague／coworker、supervisor、salary、promotion、meeting agenda（議程）、order（訂單）、invoice（發票）、shipment（出貨）、customer service（客服）、overtime（加班）

---

### `ai-english-pilot001-3`（english / english-1-5-10）

- **章節 / 知識點**：`english:reading-texts` / 書信 Email 與故事情節 (`english:reading-texts:letters-and-stories`)
- **模型（Pass 1 / Pass 2）**：`glm-5.3-flash` / `glm-5.3-flash`
- **雙趟答案**：Pass 1 = `C`｜Pass 2 = `C`｜agreed = `true`

**題幹**

Last summer, Kevin took his first solo train trip from Taipei to Hualien to visit his grandmother. At the station, he checked his ticket so many times that he nearly missed the train. Halfway through the journey, a heavy rain stopped the train for almost two hours, and Kevin grew more and more anxious, fearing that his grandmother was waiting alone in the dark. Then an old lady sitting beside him handed him a cup of hot tea and began to share her stories of riding the same line for forty years. Listening to her, Kevin slowly relaxed. When he finally stepped off the train, his grandmother was waiting at the exit with a big smile. Kevin then understood that even a delayed journey could end in warmth.

Which of the following is the turning point of this story?

**選項**

- (A) Kevin nearly missed his train because he kept checking his ticket at the station.
- (B) A heavy rain delayed Kevin's train for almost two hours on the way to Hualien.
- (C) An old lady next to Kevin offered him tea and shared her travel stories.
- (D) Kevin's grandmother greeted him with a big smile when he got off the train.

**Pass 1 正解與解析**

**轉折點判讀：** 轉折點是使情感或情節發生逆轉的那一句。Kevin 因火車誤點而「grew more and more anxious」（愈來愈焦慮），直到鄰座老婦人遞上熱茶並分享她四十年搭乘同一線路的經歷後，他才「slowly relaxed」（慢慢放鬆）——情緒由焦慮轉為安心，情節自此走向溫暖結局，故選 (C)。

(A) 反覆驗票差點誤車與 (B) 大雨造成誤點皆屬導致焦慮升高的「起因」事件，發生於轉折之前；(D) 祖母微笑迎接是故事的「結局」；三者皆非情緒逆轉之處。

**Pass 2 盲解理由**

轉折點是情感或情節逆轉的那一句：Kevin 因火車誤點而越來越焦慮，直到鄰座老太太遞上熱茶並分享她搭乘同線路四十年的故事，他才「慢慢放鬆」，情緒由焦慮轉為安心，故此句為轉折點。選項 C（大雨誤點）是造成焦慮的困境，B 是結局，A 是背景鋪陳，皆非情緒逆轉之處。

**anchorQuote 原文對照**

> 分析「轉折點」（turning point）——情感或情節逆轉的那一句常被考「主旨」「教訓」「下一句發展」。

---

### `ai-english-pilot001-4`（english / english-1-5-1）

- **章節 / 知識點**：`english:reading-texts` / 常見閱讀題材與結構 (`english:reading-texts:genres`)
- **模型（Pass 1 / Pass 2）**：`glm-5.3-flash` / `glm-5.3-flash`
- **雙趟答案**：Pass 1 = `C`｜Pass 2 = `C`｜agreed = `true`

**題幹**

Every Saturday morning, Ken helped his grandmother sell fruit at her stand in the traditional market. To him, the work was boring, and he often complained about the hot summer weather. One hot morning, an elderly woman bought some mangoes and walked away, leaving her wallet on the counter. Ken picked it up, ran three blocks after her, and returned it with all the money inside. Deeply thankful, the woman told her neighbors about the honest boy at the fruit stand. Soon, customers came from every corner of the neighborhood. Watching the busy stand, Ken finally understood why his grandmother loved her work.

According to the passage, which event marks the turning point of the story?

**選項**

- (A) Ken complained about the boring work and the hot weather.
- (B) Ken helped his grandmother sell fruit every Saturday morning.
- (C) Ken ran three blocks to return the woman's wallet.
- (D) Ken saw customers coming from every corner of the neighborhood.

**Pass 1 正解與解析**

**轉折點判讀：** 故事依「背景→發展→轉折→結局」的結構鋪陳。開頭 Ken 覺得工作無聊、常抱怨炎熱，屬背景與發展；直到他追了三條街將錢包完整歸還（轉折），老婦人向鄰居稱讚這位誠實的男孩、客人絡繹不絕，Ken 才終於體會祖母熱愛工作的原因（結局）。帶動情節由負轉正的關鍵事件是「歸還錢包」，故選 (C)。

誘答分析：(A)(B) 為轉折前的背景細節，尚未造成任何改變；(D) 是轉折之後的結果，而非引發轉變的事件。

**Pass 2 盲解理由**

故事的轉折點是情節與人物心境逆轉的關鍵事件：Ken 追了三條街歸還老婦人的錢包，這個誠實的舉動直接促成婦人向鄰居宣揚、顧客從各地湧入，也讓 Ken 從抱怨無聊工作轉為理解祖母熱愛工作的原因。選項 A 是轉折後的結果，選項 C 與 D 則是故事的背景與開端，均非轉折點。

**anchorQuote 原文對照**

> 故事的背景人物事件結局四要素與轉折點分析

---

### `ai-english-pilot001-5`（english / english-1-5-4）

- **章節 / 知識點**：`english:reading-texts` / 書信 Email 與故事情節 (`english:reading-texts:letters-and-stories`)
- **模型（Pass 1 / Pass 2）**：`glm-5.3-flash` / `glm-5.3-flash`
- **雙趟答案**：Pass 1 = `C`｜Pass 2 = `C`｜agreed = `true`

**題幹**

**閱讀下列電子郵件，回答本題。**

Dear Customer Service,

I am writing to complain about the espresso machine (Order No. A2258) that I bought from your online store on March 3. When the package arrived, I found the water tank badly cracked, and the machine leaked as soon as I filled it with water. I called your hotline three times this week, but nobody answered. As the machine is still under warranty, I would like a full refund or a new replacement within seven days. Please reply to this email by Friday.

Sincerely,
Karen Wu

What is the main purpose of Karen's email?

**選項**

- (A) To ask the store how to fix the leaking machine.
- (B) To apply for membership in the store's warranty program.
- (C) To complain about a broken product and request a refund or replacement.
- (D) To thank the store for sending her order so quickly.

**Pass 1 正解與解析**

**寫作目的判讀：** 依書信閱讀策略，目的句多位於首段。本信首句「I am writing to complain about...」的動詞 complain（抱怨）即點明寫作目的；全信亦符合客訴信結構：事實經過（3 月 3 日購買、水槽破裂、機器漏水）＋問題（客服專線三度無人接聽）＋要求（七天內全額退款或換新），故選 (C)。

(A) 屬 inquire（詢問）型目的，信中並未表示不會操作或詢問修理方法；(B) 屬 apply（申請）型目的，全信無任何申請會員或求職內容；(D) 信中雖提及寄送包裹，但 Karen 是在反映瑕疵與客服未回應，並非致謝。易錯提醒：勿以「購買咖啡機」這一全文主題取代真正的寫作目的。

**Pass 2 盲解理由**

信件首段明寫 I am writing to complain，指出水槽破裂漏水，並於信中要求七天內全額退款或換新（a full refund or a new replacement）。此為典型客訴信結構（陳述問題＋要求處理），故其寫作目的是抱怨故障商品並要求退款或換貨，其餘選項與原文目的不符。

**anchorQuote 原文對照**

> 常見考法：作者寫作目的（purpose）、人物情緒變化、下一段內容推測。易錯警示：purpose 題看信件第一段的動詞（inquire＝詢問、complain＝抱怨、apply＝申請），勿以全文主題取代寫作目的。

---

### `ai-english-pilot001-6`（english / english-1-5-6）

- **章節 / 知識點**：`english:reading-texts` / 常見閱讀題材與結構 (`english:reading-texts:genres`)
- **模型（Pass 1 / Pass 2）**：`glm-5.3-flash` / `glm-5.3-flash`
- **雙趟答案**：Pass 1 = `A`｜Pass 2 = `A`｜agreed = `true`

**題幹**

Comic books are not just for fun. Language teachers around the world have started to use them as powerful teaching tools. Because pictures and words appear together, readers can often guess the meaning of new words without checking a dictionary, which makes reading easier and more enjoyable.

In many classrooms, teachers ask students to read a comic strip first and then create their own dialogues for the characters. Some classes even turn famous comics into short plays and perform them in front of classmates. Through these activities, learners get more chances to practice speaking in a natural way.

Of course, comics cannot take the place of textbooks completely. However, when they are used along with regular lessons, they can make learning lively and effective. So the next time you pick up a comic book, remember that you may be learning more than you think.

In which of the following would this passage most likely be found?

**選項**

- (A) A magazine for English learners
- (B) An instruction manual for cameras
- (C) A business letter to customers
- (D) A news report about a typhoon

**Pass 1 正解與解析**

**文體判斷：** 本文以「漫畫作為語言學習工具」為主題，第一段段首即點出主題句（teaching tools），第二段舉出課堂活動例證（create dialogues、turn comics into short plays），末段提出結語與建議，符合雜誌文章「段首主題句＋例證」的結構特徵，且內容屬語言學習技巧分享，最可能出現在英語學習雜誌，故選 (A)。

(B) 使用手冊應為產品操作步驟說明；(C) 商業書信應有稱謂、來信目的與請求句；(D) 新聞報導應描述時事事件的時間、地點與經過，皆與本文的教學性質不符。

**Pass 2 盲解理由**

全文主題是漫畫如何作為語言學習工具，包含從圖文猜測字義、課堂對話練習與戲劇表演等學習方法，讀者對象明顯是語言學習者，故最可能出現在給英語學習者閱讀的雜誌中。商業顧客信函、相機使用手冊與颱風新聞報導皆與「語言教學」主題無關。

**anchorQuote 原文對照**

> 本章依課綱篇章類型整理：常見閱讀題材的結構特徵與對應題型（歌曲短文故事、公共場所廣播與公告、教學雜誌、網路資源查詢）

---

### `ai-english-pilot001-7`（english / english-1-5-8）

- **章節 / 知識點**：`english:reading-texts` / 常見閱讀題材與結構 (`english:reading-texts:genres`)
- **模型（Pass 1 / Pass 2）**：`glm-5.3-flash` / `glm-5.3-flash`
- **雙趟答案**：Pass 1 = `B`｜Pass 2 = `B`｜agreed = `true`

**題幹**

VocabPro is a free online dictionary designed for senior high school students in Taiwan. To start, students must log in with the account and password provided by their school. After logging in, they simply type an English word in the search box, and the screen shows its meanings, example sentences, and pictures within a second. One special feature of VocabPro is the "Word Diary." After looking up a word, users can click "Save" to add it to their diary. Once ten words are saved, the system automatically creates a short quiz to help users review them. With this tool, students can build up their vocabulary anytime, anywhere with just a smartphone.

According to the passage, which of the following should students do FIRST to use VocabPro?

**選項**

- (A) Save ten new words in the Word Diary
- (B) Log in with the account given by their school
- (C) Create a short quiz to review saved words
- (D) Type an English word in the search box

**Pass 1 正解與解析**

**步驟定位：** 本文屬「網路資源查詢」題材（功能介紹＋使用步驟），依**步驟詞**定位答案。原文以 To start 與 must 明確點出使用的第一步：「students must log in with the account and password provided by their school」，故選 (B)。

(A) 儲存單字是查完單字後才有的額外功能（users **can** click "Save"），並非使用的第一步；(C) 小考是系統在存滿十個單字後 automatically creates（自動產生），並非學生自行建立；(D) 在搜尋框輸入單字是 **After** logging in 之後的步驟，順序在登入之後，均非「第一步」。

**Pass 2 盲解理由**

文章明確以「To start, students must log in with the account and password provided by their school」開頭，指出使用 VocabPro 的第一步是使用學校提供的帳號與密碼登入。輸入英文單字、儲存單字與系統自動建立小測驗都是登入後才會發生的後續步驟，故選 C。

**anchorQuote 原文對照**

> 常見閱讀題材的結構特徵與對應題型（歌曲短文故事、公共場所廣播與公告、教學雜誌、網路資源查詢）

---

### `ai-math-b-pilot001-1`（math-b / math-b-1-1）

- **章節 / 知識點**：`math-b:coordinates-and-functions` / 數線與絕對值 (`math-b:coordinates-and-functions:number-line-absolute-value`)
- **模型（Pass 1 / Pass 2）**：`glm-5.3-flash` / `glm-5.3-flash`
- **雙趟答案**：Pass 1 = `B`｜Pass 2 = `B`｜agreed = `true`

**題幹**

在數線上，已知 A 點的坐標為 \(-3\)、B 點的坐標為 \(5\)。若 P 點介於 A、B 兩點之間，且 P 點與 A 點的距離為 P 點與 B 點距離的 3 倍，則 P 點的坐標為何？

**選項**

- (A) \(-1\)
- (B) \(3\)
- (C) \(\dfrac{9}{2}\)
- (D) \(7\)

**Pass 1 正解與解析**

**關鍵觀念：** 數線上兩點的距離等於兩坐標差的絕對值；當 P 介於 A、B 之間時，「P 與 A 的距離 \(+\) P 與 B 的距離 \(=\) A 與 B 的距離」。

**正確算式：**
1. 先求 A、B 兩點的距離：\(|5-(-3)|=|8|=8\)。
2. 設 P 與 B 的距離為 \(d\)，依題意 P 與 A 的距離為 \(3d\)；因 P 介於 A、B 之間，故 \(3d+d=8\)，即 \(4d=8\)，解得 \(d=2\)。
3. P 在 B 點左側 2 單位處，坐標為 \(5-2=3\)。檢驗：P 與 A 的距離 \(=|3-(-3)|=6=3\times 2\)，符合題意，故 P 點坐標為 \(3\)。

**誘答分析：**
- 選項 (A) \(-1\)：把倍數關係看反，誤設「P 與 B 的距離為 P 與 A 的距離的 3 倍」，得 P 與 A 的距離 \(=8\div 4=2\)，而誤算 \(-3+2=-1\)。
- 選項 (C) \(\dfrac{9}{2}\)：計算 A、B 距離時正負號誤判，誤得 \(5+(-3)=2\)，進而求出距離 \(2\div 4=\dfrac{1}{2}\)，誤算 \(5-\dfrac{1}{2}=\dfrac{9}{2}\)。
- 選項 (D) \(7\)：求出距離 \(2\) 後方向弄反，忽略「P 介於 A、B 之間」的條件而誤往 B 點右側延伸，誤算 \(5+2=7\)。

故選 (B)。

**Pass 2 盲解理由**

設 P 點坐標為 \(x\)，因 P 在 A(-3) 與 B(5) 之間，故 \(PA=x-(-3)=x+3\)、\(PB=5-x\)。依題意 \(x+3=3(5-x)\)，解得 \(x=3\)，驗算 \(PA=6\)、\(PB=2\)，確為 3 倍關係。

**anchorQuote 原文對照**

> \(|a-b|\) 表示數線上 \(a\)、\(b\) 兩點的距離。

---

### `ai-math-b-pilot001-2`（math-b / math-b-1-4）

- **章節 / 知識點**：`math-b:coordinates-and-functions` / 平面坐標系與線型函數 (`math-b:coordinates-and-functions:plane-coords-linear-function`)
- **模型（Pass 1 / Pass 2）**：`glm-5.3-flash` / `glm-5.3-flash`
- **雙趟答案**：Pass 1 = `A`｜Pass 2 = `A`｜agreed = `true`

**題幹**

在坐標平面上，設一次函數 \(f(x)=ax+b\)（\(a\ne 0\)）的圖形通過 \(A(1,4)\) 與 \(B\) 兩點，其中 \(B\) 為點 \(C(7,2)\) 關於 \(x\) 軸的對稱點。試問 \(f(9)\) 之值為何？

**選項**

- (A) \(-4\)
- (B) \(6\)
- (C) \(10\)
- (D) \(12\)

**Pass 1 正解與解析**

**關鍵觀念：** 關於 \(x\) 軸對稱只改變縱坐標的符號，再由兩點求斜率與直線式，最後代入求函數值。

**正確算式：**
1. \(C(7,2)\) 關於 \(x\) 軸的對稱點為 \(B(7,-2)\)（只把 \(y\) 坐標變號）。
2. 斜率 \(a=\dfrac{-2-4}{7-1}=\dfrac{-6}{6}=-1\)。
3. 代入 \(A(1,4)\)：\(4=(-1)\times 1+b \Rightarrow b=5\)，故 \(f(x)=-x+5\)。
4. \(f(9)=-9+5=-4\)。故選 (A)。

**誘答設計：**
- (B) 6：誤將對稱軸判斷顛倒，把 \(C\) 對 \(y\) 軸對稱得 \((-7,2)\)，求得 \(a=\dfrac{1}{4}\)、\(b=\dfrac{15}{4}\)，則 \(f(9)=\dfrac{9}{4}+\dfrac{15}{4}=6\)。
- (C) 10：誤將 \(C\) 對原點對稱得 \((-7,-2)\)（橫縱坐標同時變號），求得 \(a=\dfrac{3}{4}\)、\(b=\dfrac{13}{4}\)，則 \(f(9)=\dfrac{27}{4}+\dfrac{13}{4}=10\)。
- (D) 12：斜率公式中橫坐標順序顛倒，誤得 \(a=\dfrac{-2-4}{1-7}=\dfrac{-6}{-6}=1\)、\(b=3\)，則 \(f(9)=9+3=12\)。

**Pass 2 盲解理由**

點 C(7,2) 對 x 軸對稱後僅縱坐標變號，得 B(7,-2)。由 A(1,4) 與 B(7,-2) 求斜率 a = (-2-4)/(7-1) = -1，代回得 b = 5，故 f(x) = -x + 5。因此 f(9) = -9 + 5 = -4，即選項「-4」。

**anchorQuote 原文對照**

> 象限判斷先看 \(x\)、\(y\) 正負；「\(x\) 軸對稱」只改 \(y\) 的符號，「\(y\) 軸對稱」只改 \(x\) 的符號，兩者常被顛倒。

---

### `ai-math-b-pilot001-3`（math-b / math-b-12-3）

- **章節 / 知識點**：`math-b:permutation-combination` / 直線排列與重複排列 (`math-b:permutation-combination:permutations`)
- **模型（Pass 1 / Pass 2）**：`glm-5.3-flash` / `glm-5.3-flash`
- **雙趟答案**：Pass 1 = `B`｜Pass 2 = `B`｜agreed = `true`

**題幹**

某手搖飲料店推出為期五天的集點兌換活動：會員於週一至週五每天可兌換一杯茶飲，每天從紅茶、綠茶、烏龍茶、冬瓜茶這 4 種茶飲中任選一種，不同天可以重複選擇同一種茶飲。但店家為鼓勵會員變換口味，規定相鄰兩天兌換的茶飲不可以相同（例如週一兌換紅茶，則週二不可再兌換紅茶，但週三仍可兌換紅茶）。試問這五天兌換茶飲的選擇方式共有多少種？

**選項**

- (A) 243
- (B) 324
- (C) 432
- (D) 1024

**Pass 1 正解與解析**

**關鍵觀念：** 重複排列（每天都能從 4 種茶飲中選）加上「相鄰兩天不同」的逐日限制，依乘法原理逐天計算。

1. 週一沒有「前一天」的限制，4 種茶飲皆可選：4 種。
2. 週二至週五每天只需與前一天不同，即從 4 種中扣除前一天的 1 種，各剩 3 種選擇。
3. 依乘法原理：\(4 \times 3 \times 3 \times 3 \times 3 = 4 \times 3^4 = 4 \times 81 = 324\) 種，故選 (B)。

**誘答分析：**
- 選 (A) \(3^5 = 243\)：誤將週一也算成只剩 3 種，遺漏「週一沒有前一日限制、應有 4 種」的係數。
- 選 (C) \(4 \times 3 \times 3 \times 3 \times 4 = 432\)：邊界誤算，週五忘了沿用「與前一天不同」的限制。
- 選 (D) \(4^5 = 1024\)：完全忽略「相鄰兩天不可相同」的限制，直接套用重複排列 \(n^r\)。

**Pass 2 盲解理由**

週一有 4 種茶飲可選，之後每一天因不得與前一天相同，皆只剩 3 種選擇，故總數為 \(4\times 3^4=4\times 81=324\) 種。選項 243 是誤以為每天都只有 3 種，1024 是忽略相鄰限制的 \(4^5\)。

**anchorQuote 原文對照**

> **重複排列**：每次選擇都有 \(n\) 種可能、可重複選，取 \(r\) 個排成一列的方法數為 \(n^r\)。

---

### `ai-math-b-pilot001-4`（math-b / math-b-13-4）

- **章節 / 知識點**：`math-b:probability-statistics` / 統計的基本概念與資料整理 (`math-b:probability-statistics:data-organization`)
- **模型（Pass 1 / Pass 2）**：`glm-5.3-flash` / `glm-5.3-flash`
- **雙趟答案**：Pass 1 = `C`｜Pass 2 = `C`｜agreed = `true`

**題幹**

某蛋行為了解所販售雞蛋的重量分布情形，隨機抽取一批雞蛋秤重，並將重量資料（單位：公克）整理成下面的次數分配表（分組時採「下界含、上界不含」的方式）。

| 組界（公克） | 次數 |
|---|---|
| \(45\sim50\) | 6 |
| \(50\sim55\) | 9 |
| \(55\sim60\) | \(a\) |
| \(60\sim65\) | 5 |
| \(65\sim70\) | 4 |

若已知重量在 \(55\sim60\) 公克這一組的相對次數為 \(0.25\)，則重量未滿 \(60\) 公克的雞蛋共有多少顆？

**選項**

- (A) 15 顆
- (B) 21 顆
- (C) 23 顆
- (D) 28 顆

**Pass 1 正解與解析**

**關鍵觀念：** 相對次數＝該組次數 ÷ 總次數；依「下界含、上界不含」的慣例，「未滿 60 公克」包含 \(45\sim50\)、\(50\sim55\)、\(55\sim60\) 三個組界。

1. 設此批雞蛋共 \(N\) 顆，則 \(55\sim60\) 組的次數 \(a=0.25N\)，且總顆數滿足 \(N=6+9+a+5+4=24+a\)。
2. 代入解一元一次方程式：\(N=24+0.25N \Rightarrow 0.75N=24 \Rightarrow N=32\)，故 \(a=0.25\times32=8\)（檢核：\(6+9+8+5+4=32\)，且 \(\dfrac{8}{32}=0.25\)）。
3. 重量未滿 60 公克的雞蛋為前三組次數之和：\(6+9+8=23\)（顆）。故選 (C)。

**誘答設計（對應三種常見計算錯誤）：**
- (A) 15：遺漏未知組——未先求出 \(a=8\)，只加看得見的前兩組 \(6+9=15\)。
- (B) 21：係數（總數）誤用——誤以其餘四組的次數和 24 當作總次數，得 \(a=0.25\times24=6\)，誤答 \(6+9+6=21\)。
- (D) 28：邊界誤算——把 \(60\sim65\) 組也誤併入「未滿 60 公克」的範圍，得 \(6+9+8+5=28\)。

**Pass 2 盲解理由**

設總次數為 \(6+9+a+5+4=24+a\)，由相對次數 \(\dfrac{a}{24+a}=0.25\) 解得 \(a=8\)（總數 32 顆的 25% 為 8 顆）。重量未滿 60 公克包含前三組（採下界含、上界不含），即 \(6+9+8=23\) 顆。

**anchorQuote 原文對照**

> 易錯警示：組界「上界不含」或「下界不含」要依題目慣例一致處理；相對次數總和為 1（或 100%）；用組中點計算的平均是近似值；直方圖的長條是相連的（與長條圖不同，後者類別離散）。

---

### `ai-math-b-pilot001-5`（math-b / math-b-13-5）

- **章節 / 知識點**：`math-b:probability-statistics` / 統計的基本概念與資料整理 (`math-b:probability-statistics:data-organization`)
- **模型（Pass 1 / Pass 2）**：`glm-5.3-flash` / `glm-5.3-flash`
- **雙趟答案**：Pass 1 = `C`｜Pass 2 = `C`｜agreed = `true`

**題幹**

某高職健康中心想了解全校學生的體重分布情形，從全校學生中隨機抽取 60 位學生測量體重，並將測得的資料（單位：公斤）整理成下面的次數分配表。若以各組的組中點來代表該組每位學生的體重，則這 60 位學生體重的算術平均數約為多少公斤？

| 組界（公斤） | 次數 |
|---|---|
| 45～50 | 8 |
| 50～55 | 12 |
| 55～60 | 16 |
| 60～65 | 14 |
| 65～70 | 10 |

**選項**

- (A) 55.5
- (B) 57.5
- (C) 58
- (D) 60.5

**Pass 1 正解與解析**

**關鍵觀念：** 分組資料求平均數時，須以組中點 \(\dfrac{\text{下界}+\text{上界}}{2}\) 代表各組，並乘上各組次數做加權平均，所得為近似值。

1. 各組組中點依序為 47.5、52.5、57.5、62.5、67.5。
2. 加權總和：\(8\times 47.5+12\times 52.5+16\times 57.5+14\times 62.5+10\times 67.5=380+630+920+875+675=3480\)。
3. 算術平均數 \(=\dfrac{3480}{60}=58\)（公斤），故選 (C)。

**誘答分析：**
- (A) 55.5：邊界誤算——誤用各組「下界」（45、50、55、60、65）當代表值，得 \(\dfrac{360+600+880+840+650}{60}=\dfrac{3330}{60}=55.5\)。
- (B) 57.5：係數遺漏——未乘上各組次數加權，直接對五個組中點取平均，得 \(\dfrac{47.5+52.5+57.5+62.5+67.5}{5}=57.5\)。
- (D) 60.5：邊界誤算——誤用各組「上界」（50、55、60、65、70）當代表值，得 \(\dfrac{400+660+960+910+700}{60}=\dfrac{3630}{60}=60.5\)。

**Pass 2 盲解理由**

各組組中點分別為 \(47.5\)、\(52.5\)、\(57.5\)、\(62.5\)、\(67.5\) 公斤，以各組次數加權求和得 \(47.5\times8+52.5\times12+57.5\times16+62.5\times14+67.5\times10=3480\)，再除以總次數 \(60\)，得平均數 \(\dfrac{3480}{60}=58\) 公斤。故以組中點近似算術平均數為 58 公斤，對應該選項。

**anchorQuote 原文對照**

> 易錯警示：組界「上界不含」或「下界不含」要依題目慣例一致處理；相對次數總和為 1（或 100%）；用組中點計算的平均是近似值；直方圖的長條是相連的（與長條圖不同，後者類別離散）。

---

### `ai-math-b-pilot001-6`（math-b / math-b-3-4）

- **章節 / 知識點**：`math-b:polynomials` / 多項式運算與因式分解 (`math-b:polynomials:expansion-factorization`)
- **模型（Pass 1 / Pass 2）**：`glm-5.3-flash` / `glm-5.3-flash`
- **雙趟答案**：Pass 1 = `B`｜Pass 2 = `B`｜agreed = `true`

**題幹**

將多項式 \(x^2y-y^3+x^2-y^2\) 因式分解至不能再分解，其結果為下列何者？

**選項**

- (A) \((x^2-y^2)(y+1)\)
- (B) \((x+y)(x-y)(y+1)\)
- (C) \((x-y)^2(y+1)\)
- (D) \((x-y)(x+y)(y-1)\)

**Pass 1 正解與解析**

**關鍵觀念：** 分組提出公因式後，每個因式都必須檢查能否再分解（分解到底）。

**正確算式步驟：**
1. 分組並提出公因式 \(x^2-y^2\)：
\[ x^2y-y^3+x^2-y^2=y(x^2-y^2)+(x^2-y^2)=(x^2-y^2)(y+1) \]
2. \(x^2-y^2\) 為平方差，可再分解：\(x^2-y^2=(x+y)(x-y)\)，故
\[ x^2y-y^3+x^2-y^2=(x+y)(x-y)(y+1) \]
3. \(x+y\)、\(x-y\)、\(y+1\) 皆為一次式，均不可再分解，得唯一正解 (B)。

**誘答設計（對應三種常見計算錯誤）：**
- (A) 停在 \((x^2-y^2)(y+1)\)，未將平方差再分解 → 分解不徹底，未分解到底。
- (C) 將平方差公式 \(x^2-y^2=(x+y)(x-y)\) 誤記為差的平方 \((x-y)^2\) → 乘法公式誤用。
- (D) 分組時把 \(+(x^2-y^2)\) 誤提為 \(-(x^2-y^2)\)，得 \((x^2-y^2)(y-1)\) → 分組提公因式時正負號誤判。

**Pass 2 盲解理由**

將原式分組：\(x^2y-y^3+x^2-y^2=y(x^2-y^2)+(x^2-y^2)=(x^2-y^2)(y+1)\)，再利用平方差公式 \(x^2-y^2=(x+y)(x-y)\) 分解到底，得 \((x+y)(x-y)(y+1)\)。選項 C 雖等於原式但未分解到底，選項 B 的最後因式為 \(y-1\)（展開後一次項符號不符），選項 A 展開後亦與原式不符。

**anchorQuote 原文對照**

> 分解後應檢查能否再分解（分解到底）

---

## 未通過題目摘要（僅供稽核，未寫入發布檔）

| Task Key | 狀態 | 原因 / 說明 |
|---|---|---|
| `ba-prof-1:商管-實-數應-F-a:0` | `flagged` | 選項鍵集合不完整（invalid_option_set）：輸出含外部圖片或未授權外部網址連結 |
| `ba-prof-2:商管-專-會計-D-a:0` | `error` | 輸出遭 max_tokens (16384) 截斷，無法解析為 JSON 物件 |
| `ba-prof-2:商管-專-會計-D-d:0` | `error` | 輸出遭 max_tokens (16384) 截斷，無法解析為 JSON 物件 |
| `ba-prof-2:商管-專-會計-K-b:0` | `error` | 輸出遭 max_tokens (16384) 截斷，無法解析為 JSON 物件 |
| `math-b:math-b-12-1:0` | `error` | 輸出遭 max_tokens (16384) 截斷，無法解析為 JSON 物件 |


## Pilot 實測校準與定版決策（Plan 11-07）

- **測試模型與端點**：`GLM-5.3-Flash`（Pass 1 / Pass 2 同模型異 persona 盲解，`https://api.z.ai/api/coding/paas/v4`，`--concurrency 2..3`、`--max-cost-usd 2.0`、`--dry-publish`）。
- **跨五科樣本分布（共 30 題）**：
  - `chinese`：2 題（2 `passed`，0 `flagged`，0 `error`）
  - `english`：7 題（7 `passed`，0 `flagged`，0 `error`）
  - `ba-prof-1`：7 題（6 `passed`，1 `flagged`，0 `error`）
  - `math-b`：7 題（6 `passed`，0 `flagged`，1 `error`）
  - `ba-prof-2`：7 題（4 `passed`，0 `flagged`，3 `error`）
- **實測指標**：
  - **Token 與成本**：總輸入 `127,210` tokens（平均 `4,240`/題）、總輸出 `297,568` tokens（平均 `9,919`/題，主因為推理型模型內部思考 token），按預設單價累計 `$0.5100 USD`（平均 `$0.0170 USD`/題；預估 100–200 題量產約 `$1.70–$3.40 USD`）。
  - **429 / 5xx 網路錯誤率**：`0.00%`（0/30，並發上限 `<= 3` 下端點穩定）。
  - **殘留 `error` 率**：`13.33%`（4/30，皆發生於計算密集題 `ba-prof-2` 3 題與 `math-b` 1 題之 `GLM-5.3-Flash` 思考超過 `max_tokens=16384` 截斷；管線初跑曾因 `maxTokens=2048/8192` 截斷，調升預設至 `16384` 並加入 HTTP 400 自動降級後大幅改善）。
  - **結構／安全攔截（`flagged`）**：`3.33%`（1/30，`ba-prof-1:商管-實-數應-F-a:0` 因題內含 `http://` 網址遭安全檢查精準攔截）。
  - **預去重（`dedup_rejected`）**：`0.00%`（0/30；已生成 26 題題幹與歷屆題庫比對最大 3-gram Jaccard 相似度為 `0.2240`、中位數 `0.0769`，`defaultThreshold = 0.72` 無誤殺，維持 `0.72` 不變）。
  - **總可疑率（`(flagged + error) / evaluated`）**：`16.67%`（5/30）。
- **門檻校準定版**：將雙邊 `MAX_SUSPICIOUS_RATE` 由暫定 `0.35`（35%）收斂定版為 **`0.25`（25%）**（保留約 +8.3% 統計變異與計算科餘裕，搭配量產時 `--resume` 補跑可進一步壓低殘留 error），並同步更新 `tools/validate_qbank.py` 與 `tools/ai_batch_cli/lib/src/ci_verifier.dart`。
