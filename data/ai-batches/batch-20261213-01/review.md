# 批次 AI 補充題審題報告：batch-20261213-01

- **產出日期**：2026-12-13
- **Batch Token**：`batch2026121301`
- **模式**：正式發布候選
- **Spec / Pipeline 版本**：1.0.0 / 1.0.0

## 統計摘要

| 項目 | 數值 |
|---|---|
| 總處理題數 | 12 |
| 通過（passed） | 10 |
| 攔截（flagged） | 1 |
| 失敗（error） | 1 |
| 預去重淘汰（dedup_rejected） | 0 |
| 可疑率（(flagged+error)/evaluated） | 16.67% |
| Token 用量（in / out） | 41554 / 55648 |
| 累計費用 | $0.1042 USD |

## 通過題目明細（共 10 題）

### `ai-english-batch2026121301-1`（english / english-1-4-1）

- **章節 / 知識點**：`english:grammar-syntax` / 名詞從句、分詞與動名詞 (`english:grammar-syntax:nominal-and-participles`)
- **模型（Pass 1 / Pass 2）**：`glm-5.3-flash` / `glm-5.3-flash`
- **雙趟答案**：Pass 1 = `B`｜Pass 2 = `B`｜agreed = `true`

**題幹**

The magic show performed at the school fair was so ________ that all the students were ________ and asked the magician to give another performance.

**選項**

- (A) amazed; amazing
- (B) amazing; amazed
- (C) amazing; amazing
- (D) amazed; amazed

**Pass 1 正解與解析**

**關鍵觀念：** 分詞形容詞中，-ing 表「令人⋯⋯的」，修飾事物或引起感受者；-ed 表「感到⋯⋯的」，修飾感受者。

第一空修飾的是「魔術表演」，表演是引起感受的事物，是「令人驚嘆的」→ 用 **amazing**；第二空修飾的是「學生們」，學生是產生感受的人，是「感到驚嘆的」→ 用 **amazed**，故選 (B)。

其餘選項皆因修飾對象錯置而不合語意：(A) 兩空恰好對調；(C) 第二空誤將學生當成引起感受者；(D) 第一空誤將表演當成感受者。

**Pass 2 盲解理由**

分詞形容詞的語意分工：-ing 表示「令人⋯⋯的」，修飾引起感受的事物；-ed 表示「感到⋯⋯的」，修飾感受者。魔術表演是令人驚奇的事物，應填 amazing；學生是感到驚奇的人，應填 amazed。故選「amazing; amazed」的組合。

**anchorQuote 原文對照**

> -ing（令人⋯⋯的——修飾事物或引起感受者）／-ed（感到⋯⋯的——修飾感受者）：The movie is **boring**→I am **bored**。

---

### `ai-english-batch2026121301-2`（english / english-1-4-1）

- **章節 / 知識點**：`english:grammar-syntax` / 關係從句（形容詞子句） (`english:grammar-syntax:relative-clauses`)
- **模型（Pass 1 / Pass 2）**：`glm-5.3-flash` / `glm-5.3-flash`
- **雙趟答案**：Pass 1 = `B`｜Pass 2 = `B`｜agreed = `true`

**題幹**

Amber won first prize in the national baking contest（烘焙比賽）last week, ________ surprised everyone in her class.

**選項**

- (A) what
- (B) which
- (C) who
- (D) that

**Pass 1 正解與解析**

**關鍵觀念：** 逗號之後的子句為**非限定**用法（僅補充說明），且空格在子句中缺**主詞**，指涉的是前面「Amber 得獎」這整件事 → 須用 **which** 指涉整個子句。

「Amber 得獎，這件事讓全班都很驚訝」須用 which，故選 (B)；(A) what 不能引導形容詞子句、(C) who 僅能指人、(D) that 不可用於逗號後的非限定子句，皆不合。

**Pass 2 盲解理由**

逗號後為非限定關係子句，先行詞實質上是前面整個子句所述之事實（Amber 得了全國烘焙比賽冠軍一事），須用 which 指涉；而 that 依規則不得用於非限定子句，who 僅能指人，what 則無法引導此種關係子句，故選擇 which。

**anchorQuote 原文對照**

> 非限定（逗號包夾）僅補充說明，可用 which 指涉整個子句；**that 不用於非限定**。

---

### `ai-english-batch2026121301-3`（english / english-1-4-1）

- **章節 / 知識點**：`english:grammar-syntax` / 名詞從句、分詞與動名詞 (`english:grammar-syntax:nominal-and-participles`)
- **模型（Pass 1 / Pass 2）**：`glm-5.3-flash` / `glm-5.3-flash`
- **雙趟答案**：Pass 1 = `A`｜Pass 2 = `A`｜agreed = `true`

**題幹**

While packing for her trip to Tokyo, Amy suddenly remembered ________ her passport (護照), so she went back upstairs to get it.

**選項**

- (A) to take
- (B) taking
- (C) to taking
- (D) taken

**Pass 1 正解與解析**

**關鍵觀念：** remember＋**to V** 表「記得要去做」（動作尚未發生）；remember＋**V-ing** 表「記得曾做過」（動作已完成）。

後句「she went back upstairs to get it」顯示護照還沒帶，Amy 才折返房間去拿，動作尚未發生 → 須用 remember＋to V，故選 (A)；(B) taking 表「記得已經帶過」，與後句折返拿護照的情形矛盾，為本題主要誤答陷阱；(C) to taking 誤加 -ing 於不定詞之後、(D) taken 為過去分詞，皆非 remember 的正確搭配型態。

**Pass 2 盲解理由**

remember＋to V 表示「記得要去做（尚未做）」，remember＋V-ing 表示「記得曾做過（已完成）」。由後句 so she went back upstairs to get it 可知護照尚未帶，Amy 是臨時想起必須帶護照才折返去拿，故應填不定詞 to take。

**anchorQuote 原文對照**

> 語意差異組：remember／forget＋V-ing（記得做過）vs＋to V（記得要去做）；stop＋V-ing（停止做）vs＋to V（停下來去做）；try＋V-ing（試試看）vs＋to V（努力設法）。

---

### `ai-english-batch2026121301-4`（english / english-1-4-1）

- **章節 / 知識點**：`english:grammar-syntax` / 關係從句（形容詞子句） (`english:grammar-syntax:relative-clauses`)
- **模型（Pass 1 / Pass 2）**：`glm-5.3-flash` / `glm-5.3-flash`
- **雙趟答案**：Pass 1 = `C`｜Pass 2 = `C`｜agreed = `true`

**題幹**

My grandmother often talks about the years ________ she ran a small bookstore by the harbor and sold used novels to young sailors.

**選項**

- (A) which
- (B) where
- (C) when
- (D) what

**Pass 1 正解與解析**

**關鍵觀念：** 判斷關係詞要看「子句內缺什麼」。空格後子句 *she ran a small bookstore by the harbor and sold used novels to young sailors* 中，主詞（she）、動詞（ran、sold）、受詞（bookstore、novels）俱全，**結構完整、不缺任何成分** → 須用關係副詞；又先行詞 *the years* 為「時間」→ 應選 **when**。

故選 (C)；(B) where 的誘答點在於句中出現地點 bookstore、harbor，但關係副詞 where 的先行詞必須是「地點」，本句先行詞 the years 為時間，故不合；(A) which／that 屬關係代名詞，須子句缺主詞或受詞才可用，此處子句成分完整，不合；(D) what 不能引導形容詞子句（what 須自帶先行詞概念，如 the thing that...），故亦不合。

**Pass 2 盲解理由**

先行詞 the years 為時間，其後子句 she ran a small bookstore and sold used novels 已有主詞與動詞、結構完整，不缺主詞或受詞，故須用關係副詞 when（＝in which）引導。where 須接地點先行詞，which 須子句缺主詞或受詞，what 則無先行詞可修飾，皆不合。

**anchorQuote 原文對照**

> 判斷口訣：看「子句內缺什麼」——缺主詞或受詞用關代；不缺任何成分用關副。

---

### `ai-english-batch2026121301-5`（english / english-1-4-1）

- **章節 / 知識點**：`english:grammar-syntax` / 五大句型與連接詞 (`english:grammar-syntax:sentence-types`)
- **模型（Pass 1 / Pass 2）**：`glm-5.3-flash` / `glm-5.3-flash`
- **雙趟答案**：Pass 1 = `C`｜Pass 2 = `C`｜agreed = `true`

**題幹**

Dora is a member of the film club at her school. She stays in the editing room after class every day ________ she can finish her first short film before the school festival.

**選項**

- (A) even though
- (B) now that
- (C) so that
- (D) as soon as

**Pass 1 正解與解析**

**關鍵觀念：**「放學後天天留在剪輯室練習」是為了達成「在園遊會前完成第一部短片」這個**目的** → 表目的的子句須用 so that（為了、以便）。

故選 (C) so that；(A) even though（即使）表讓步，前後語意並無對立、(B) now that（既然）表原因，因果方向顛倒、(D) as soon as（一…就…）表時間先後，與句意不合，皆不選。

**Pass 2 盲解理由**

空格後子句「she can finish her first short film」表示「留下來」的目的，需用表目的的從屬連接詞 so that（以便、為了）。now that（既然）、even though（雖然）與 as soon as（一⋯⋯就）皆不符前後句的因果或目的邏輯。

**anchorQuote 原文對照**

> because／since／as（因果）、although／though／while（轉折讓步）、if／unless（條件——unless＝if...not）、when／after／before／as soon as（時間）、so that（目的）。

---

### `ai-english-batch2026121301-6`（english / english-1-4-1）

- **章節 / 知識點**：`english:grammar-verbs` / 主謂一致與代名詞 (`english:grammar-verbs:agreement-and-pronouns`)
- **模型（Pass 1 / Pass 2）**：`glm-5.3-flash` / `glm-5.3-flash`
- **雙趟答案**：Pass 1 = `B`｜Pass 2 = `B`｜agreed = `true`

**題幹**

Neither the head chef nor his two assistants ________ willing to work on New Year's Eve, so the restaurant had to close earlier than usual.

**選項**

- (A) was
- (B) were
- (C) is
- (D) are

**Pass 1 正解與解析**

**關鍵觀念：** neither...nor 連接兩個主詞時，動詞須與**最近的主詞**一致（就近原則）。

本句空格前最近的主詞為 his two assistants（複數），且由後句 had to close 可知敘述過去之事，故選 (B) were。

(A) was 誤與較遠的主詞 the head chef（單數）一致，忽略就近原則；(C) is、(D) are 為現在式，與句中過去情境不符。

**Pass 2 盲解理由**

Neither...nor 的動詞依就近原則與最近的主詞一致，最近的主詞 his two assistants 為複數，故動詞須用複數形。後半句 had to close 為過去式，表明全句敘述過去之事，因此選過去式複數動詞 were。

**anchorQuote 原文對照**

> **就近原則**——either...or／neither...nor／not only...but also 的動詞與**最近的主詞**一致（Neither the students nor the teacher **is** late.）

---

### `ai-english-batch2026121301-7`（english / english-1-4-1）

- **章節 / 知識點**：`english:grammar-verbs` / 被動語態與助動詞 (`english:grammar-verbs:passive-and-modals`)
- **模型（Pass 1 / Pass 2）**：`glm-5.3-flash` / `glm-5.3-flash`
- **雙趟答案**：Pass 1 = `D`｜Pass 2 = `D`｜agreed = `true`

**題幹**

Amy missed the early train to Hualien yesterday morning because she overslept（睡過頭）. She ________ to bed earlier the night before.

**選項**

- (A) must go
- (B) should go
- (C) must have gone
- (D) should have gone

**Pass 1 正解與解析**

**關鍵觀念：** 對過去的推測句型看「時間」——should have＋pp 表「過去該做而未做」；must have＋pp 表「過去一定⋯⋯」。

前句指出 Amy 因睡過頭而錯過早班車，可知她前一晚「沒有」早點就寢 → 過去該做而未做 → 應用 **should have gone**，故選 (D)。

(A) must go（現在一定要去）與 (B) should go（現在應該去）為現在時間的推測或建議，與 yesterday、the night before 的過去時間不符；(C) must have gone to bed earlier 表「她前一晚一定早睡了」，與「睡過頭、誤車」的事實矛盾，皆不正確。

**Pass 2 盲解理由**

題幹描述過去已發生的事實（昨天睡過頭而沒搭上早班火車），語意為「前一天晚上她本該早點上床睡覺卻沒做到」，屬對過去的遺憾，須用 should have＋pp。must have＋pp 表對過去的肯定推測（她一定早睡了），與睡過頭的事實矛盾；should go 與 must go 則用於現在或未來，不合時態。

**anchorQuote 原文對照**

> 推測句型看「時間」——現在推測用 must＋V，過去推測用 must have＋pp，兩者不可混用。

---

### `ai-english-batch2026121301-8`（english / english-1-4-1）

- **章節 / 知識點**：`english:grammar-verbs` / 十二時態與時間標記 (`english:grammar-verbs:tenses`)
- **模型（Pass 1 / Pass 2）**：`glm-5.3-flash` / `glm-5.3-flash`
- **雙趟答案**：Pass 1 = `C`｜Pass 2 = `C`｜agreed = `true`

**題幹**

Last night, a fire broke out at a bakery in Taichung. By the time the firefighters arrived, the fire ________ most of the machines inside, so they could only stop it from spreading to the nearby stores.

**選項**

- (A) destroyed
- (B) has destroyed
- (C) had destroyed
- (D) was destroying

**Pass 1 正解與解析**

**關鍵觀念：**「By the time＋過去式子句（arrived）」表示主要子句的動作發生在該過去時點**之前**且已完成，故主要子句須用**過去完成式 had＋pp**。

本題「燒毀機器」發生在消防隊「抵達」**之前**，且後面子句 so they could only stop it from spreading 印證燒毀結果已完成，故選 (C) had destroyed。

誤選分析：(A) 簡單過去式忽略了「by the time＋過去」所要求的主從句先後關係；(B) 現在完成式與 last night 的過去時間架構不符；(D) 過去進行式表「抵達當時正在燒」，但句意強調燒毀已完成，而非進行中。

**Pass 2 盲解理由**

「By the time＋過去式子句」表抵達之前的過去時點，先發生的動作須用過去完成式 had＋pp。火災燒毀機器發生在消防隊抵達之前且已完成，故應填「had destroyed」；現在完成式與過去時間不符，簡單過去式無法凸顯先後完成關係，過去進行式則語意不合。

**anchorQuote 原文對照**

> 並列出 since＋時間點、for＋期間、by the time＋過去等高頻搭配與主從句時態呼應

---

### `ai-english-batch2026121301-9`（english / english-1-4-1）

- **章節 / 知識點**：`english:grammar-verbs` / 主謂一致與代名詞 (`english:grammar-verbs:agreement-and-pronouns`)
- **模型（Pass 1 / Pass 2）**：`glm-5.3-flash` / `glm-5.3-flash`
- **雙趟答案**：Pass 1 = `B`｜Pass 2 = `B`｜agreed = `true`

**題幹**

Just between you and ________, Mr. Chen is planning to quit his job and open a small coffee shop in Tainan next year.

**選項**

- (A) I
- (B) me
- (C) mine
- (D) myself

**Pass 1 正解與解析**

**關鍵觀念：** 介系詞（between、with、for 等）後面的代名詞必須用**受格**，「between you and me」為固定用法，意指「你知我知、別對外透露」。

故選 (B)；(A) I 為主格，只能放在動詞前作主詞；(C) mine 為所有格代名詞，須獨立使用（如 This cup is mine.）；(D) myself 為反身代名詞，用於強調或回指主詞（如 enjoy oneself、by oneself），三者皆不可作介系詞的受詞。

**Pass 2 盲解理由**

介系詞 between 之後的代名詞必須用受格，故「between you and me」為固定正確用法。A 選項 me 為受格，作介系詞受詞；D 的 I 是主格、B 的 mine 是所有格代名詞、C 的 myself 是反身代名詞，皆不能作介系詞受詞。

**anchorQuote 原文對照**

> 受格（me, him, them）作受詞與介系詞受詞（between you **and me**）

---

### `ai-english-batch2026121301-10`（english / english-1-4-1）

- **章節 / 知識點**：`english:grammar-verbs` / 被動語態與助動詞 (`english:grammar-verbs:passive-and-modals`)
- **模型（Pass 1 / Pass 2）**：`glm-5.3-flash` / `glm-5.3-flash`
- **雙趟答案**：Pass 1 = `C`｜Pass 2 = `C`｜agreed = `true`

**題幹**

Ted was caught playing games on his phone during English class yesterday. As a punishment, he was made ________ the whole classroom after school.

**選項**

- (A) clean
- (B) cleaning
- (C) to clean
- (D) cleaned

**Pass 1 正解與解析**

**關鍵觀念：** 使役動詞 make 在主動句中接原形動詞（make him clean），但改為被動語態時必須補上 to，即 be made **to + V**。

題幹中 Ted「被要求」留下打掃教室，主詞 he 與 make 之間為被動關係 → was made **to clean**，故選 (C)。(A) clean 為主動句的原形動詞形式，誤用於被動語態是最常見的陷阱；(B) cleaning、(D) cleaned 皆非使役動詞被動結構的正確接法，不合語法。

**Pass 2 盲解理由**

主動語態中使役動詞 make 接受詞後用原形動詞（make him clean），但改為被動語態時必須補回 to，即 be made to do。教材明確列出「make→be made to do」的規則，故空格應填 to clean。

**anchorQuote 原文對照**

> 感官與使役動詞的被動要補 to——We saw him **leave**→He was seen **to leave**；make→be made **to do**。

---

## 未通過題目摘要（僅供稽核，未寫入發布檔）

| Task Key | 狀態 | 原因 / 說明 |
|---|---|---|
| `english:english:grammar-syntax:english-1-4-1:2` | `error` | HTTP 請求逾時: Future not completed |
| `english:english:grammar-verbs:english-1-4-1:5` | `flagged` | 章節引句未出現在來源要點（anchor_quote_not_found）：引句未出現在單一章節摘要或知識點內文中 |

