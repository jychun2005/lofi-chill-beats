# Agent Bridge 啟動腳本
# 在背景啟動雙 Agent 橋接器，自動跟隨最新 Session

$ErrorActionPreference = "Stop"
$BridgeDir = Resolve-Path "$PSScriptRoot\..\.config\opencode\agent-bridge"

if (-not (Test-Path $BridgeDir\bridge.json)) {
    Write-Host "✗ 找不到 bridge.json，請確認 .config\opencode\agent-bridge 存在" -ForegroundColor Red
    exit 1
}

# 從 bridge.json 讀取設定
$cfg = Get-Content "$BridgeDir\bridge.json" -Raw | ConvertFrom-Json
$apiUrl = $cfg.api_url

# 確認 Desktop API 在線
try {
    $sessions = Invoke-RestMethod -Uri "$apiUrl/session" -TimeoutSec 5 -ErrorAction Stop
    Write-Host "✓ Desktop API 已連線 ($apiUrl)，$($sessions.Count) 個 sessions" -ForegroundColor Green
} catch {
    Write-Host "✗ Desktop API 無法連線 ($apiUrl)，請確認 OpenCode Desktop App 正在執行" -ForegroundColor Red
    exit 1
}

# 設定環境變數供橋接器使用
$env:OPENCODE_URL = $apiUrl
$env:OPENCODE_SERVER_USERNAME = $cfg.username
$env:OPENCODE_SERVER_PASSWORD = $cfg.password

Write-Host "→ 啟動 Agent Bridge (按 Ctrl+C 停止)..." -ForegroundColor Yellow
python "$BridgeDir\agents_bridge.py"
