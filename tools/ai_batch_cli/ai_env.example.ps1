[CmdletBinding()]
param(
    [string]$ApiKey = "<你的_API_KEY>",
    [string]$BaseUrl = "<API_BASE_URL，例如 https://api.openai.com/v1>",
    [string]$Model = "<Pass_1_出題模型名稱>",
    # 選填：Pass 2 異模型盲解（若未設則沿用 AI_BATCH_MODEL 異 persona 盲解）
    [string]$Pass2Model = "<Pass_2_盲解模型名稱>",
    [ValidateSet("User", "Process")]
    [string]$Scope = "User"
)

$ErrorActionPreference = "Stop"

function Test-IsPlaceholder([string]$Value) {
    return [string]::IsNullOrWhiteSpace($Value) -or $Value -match '^<.*>$'
}

if (Test-IsPlaceholder $ApiKey) {
    $secureKey = Read-Host "請輸入 AI_BATCH_API_KEY" -AsSecureString
    $bstr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($secureKey)
    try {
        $ApiKey = [Runtime.InteropServices.Marshal]::PtrToStringAuto($bstr)
    } finally {
        [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($bstr)
    }
}

if (Test-IsPlaceholder $BaseUrl) {
    $BaseUrl = Read-Host "請輸入 AI_BATCH_BASE_URL (預設 https://api.openai.com/v1)"
    if ([string]::IsNullOrWhiteSpace($BaseUrl)) {
        $BaseUrl = "https://api.openai.com/v1"
    }
}

if (Test-IsPlaceholder $Model) {
    $Model = Read-Host "請輸入 AI_BATCH_MODEL (Pass 1 出題模型名稱)"
}

if ($Pass2Model -match '^<.*>$') {
    $Pass2Model = Read-Host "請輸入 AI_BATCH_PASS2_MODEL (選填，直接 Enter 則沿用 AI_BATCH_MODEL)"
}

if ([string]::IsNullOrWhiteSpace($ApiKey) -or [string]::IsNullOrWhiteSpace($BaseUrl) -or [string]::IsNullOrWhiteSpace($Model)) {
    throw "AI_BATCH_API_KEY、AI_BATCH_BASE_URL 與 AI_BATCH_MODEL 皆不可為空。"
}

$vars = [ordered]@{
    AI_BATCH_API_KEY     = $ApiKey.Trim()
    AI_BATCH_BASE_URL    = $BaseUrl.Trim()
    AI_BATCH_MODEL       = $Model.Trim()
    AI_BATCH_PASS2_MODEL = if ([string]::IsNullOrWhiteSpace($Pass2Model)) { $null } else { $Pass2Model.Trim() }
}

foreach ($entry in $vars.GetEnumerator()) {
    [Environment]::SetEnvironmentVariable($entry.Key, $entry.Value, "Process")
    if ($Scope -eq "User") {
        [Environment]::SetEnvironmentVariable($entry.Key, $entry.Value, "User")
    }
}

$maskedKey = if ($vars.AI_BATCH_API_KEY.Length -gt 8) {
    $vars.AI_BATCH_API_KEY.Substring(0, 4) + "****" + $vars.AI_BATCH_API_KEY.Substring($vars.AI_BATCH_API_KEY.Length - 4)
} else {
    "****"
}

Write-Host "已設定 AI 題庫產線環境變數 (作用範圍: Process" -NoNewline
if ($Scope -eq "User") { Write-Host " + User)" } else { Write-Host ")" }
Write-Host "  AI_BATCH_API_KEY     = $maskedKey"
Write-Host "  AI_BATCH_BASE_URL    = $($vars.AI_BATCH_BASE_URL)"
Write-Host "  AI_BATCH_MODEL       = $($vars.AI_BATCH_MODEL)"
Write-Host "  AI_BATCH_PASS2_MODEL = $(if ($vars.AI_BATCH_PASS2_MODEL) { $vars.AI_BATCH_PASS2_MODEL } else { '(未設定，將沿用 AI_BATCH_MODEL)' })"
