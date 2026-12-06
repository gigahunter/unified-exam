# UnifiedExam 統測公開題庫資料倉庫

本倉庫存放 **UnifiedExam** 應用程式所使用之統測全群類離線／增量更新題庫資料（JSON 結構化試題、課綱章節要點與題附圖表 WebP；目前首波收錄商管群，後續將陸續擴充至統測全部群類），透過 GitHub Raw（`raw.githubusercontent.com`）提供公開、免認證之增量同步來源。

- **倉庫首頁：** `https://github.com/gigahunter/unified-exam`
- **App 預設 Raw 基底網址：** `https://raw.githubusercontent.com/gigahunter/unified-exam/main/`

## 版權與來源聲明（重要）

1. **官方資料來源：** 本倉庫收錄之歷屆統測試題、標準答案、試題疑義確認與學習指引參考代碼，原始來源均為**財團法人技專校院入學測驗中心（TCTE）**公開發布之歷屆試題與公告檔案（`https://web1.tcte.edu.tw/EXAM/`）。
2. **個人學習用途限制：** 本倉庫內容**僅供個人學習與升學備考用途**使用。
3. **禁止商業散布：** **嚴禁將本倉庫任何試題、圖片、整理內容或衍生資料用於商業販售、付費課程包套、廣告營利或未經授權之商業再散布。**
4. **自製內容區分：** 逐題詳解（`explanationMd`）與章節知識點要點（`summaryMd`、`contentMd`）為配合學習流程所編寫之輔助整理；若對原題題意或官方答案有任何疑義，一切以 TCTE 官方公告之 PDF 原件為準。

## 目錄結構

```text
.
├── README.md                              # 本說明檔（來源聲明與使用規範）
├── CHANGELOG.md                           # 版本變更與勘誤紀錄（勘誤不換 ID 原則）
├── .gitignore                             # 忽略暫存 TCTE 原始 PDF 與 Python 快取
├── manifest.json                          # 全庫總索引（版本、科目摘要與各檔 SHA-256 / bytes）
├── data/
│   ├── subjects.json                      # 已登錄科目 slug 與 TCTE 代碼對照（支援擴充統測全群類）
│   ├── curriculum/{subject}.json          # 三層結構：科目 → 章 → 知識點要點
│   └── questions/{subject}/{year}.json    # 單科單年度試題（含單選與題組）
├── assets/
│   └── images/{subject}/{year}/*.webp     # 300 DPI 向量裁切純白底 WebP 原圖
├── tools/
│   ├── RULES.md                           # 轉錄、LaTeX、表格、裁圖與工時紀錄規範
│   ├── requirements.txt                   # Python 轉檔與驗證依賴套件清單
│   ├── schemas/                           # JSON Schema（manifest / curriculum / questions）
│   ├── extract_tcte.py                    # TCTE 官方 PDF 下載與文字／標準答案／學習指引解析
│   ├── crop_figures.py                    # PyMuPDF 300 DPI 向量圖表裁切與 WebP 輸出
│   ├── build_manifest.py                  # 重算全庫 SHA-256 與檔案大小並產生 manifest.json
│   └── validate_qbank.py                  # 嚴格品質閘門（Schema、答案比對、SHA-256、禁止 $$）
└── .github/workflows/
    └── validate.yml                       # Push / PR 自動執行 validate_qbank.py --strict
```

## 已登錄科目代碼（首波：商管群；後續擴充統測全群類）

| Slug | 科目名稱 | 簡稱 |
|---|---|---|
| `chinese` | 國文 | 國文 |
| `english` | 英文 | 英文 |
| `math-b` | 數學(B) | 數學 B |
| `ba-prof-1` | 專業科目(一)：商業概論、數位科技概論、數位科技應用 | 專一（商概・數科） |
| `ba-prof-2` | 專業科目(二)：會計學、經濟學 | 專二（會計・經濟） |

## 本機驗證方式

```bash
pip install -r tools/requirements.txt
python tools/validate_qbank.py --strict
```
