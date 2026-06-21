# Agent 協作協定

本文件定義 Antigravity（主控端/研發 Agent）與 OpenCode（副控端/執行 Agent）之間的雙 Agent 協作規範。

## 1. 角色分工

| 角色 | 職責 |
|------|------|
| **Antigravity** | 架構設計、撰寫程式碼、文件、版本管理、Git Push |
| **OpenCode** | 執行測試、安裝套件、驗證輸出、回報錯誤、部署確認 |

Antigravity 不做本機執行與測試；OpenCode 為唯一的第一線執行與驗證環境。

## 2. 通訊協定

### 2.1 啟動 OpenCode Server

```powershell
$env:XDG_DATA_HOME="$env:TEMP\opencode_data"; opencode serve --port 54321 --hostname 127.0.0.1
```

### 2.2 Session 智慧路由

永遠查詢 `/session` API，按 `updated` 時間戳取最新 Session：

```python
sessions = requests.get("http://127.0.0.1:54321/session").json()
latest = max(sessions, key=lambda s: s["time"]["updated"])
session_id = latest["id"]
```

### 2.3 發送 Prompt（異步）

```http
POST http://127.0.0.1:54321/session/{sessionID}/prompt_async
Content-Type: application/json

{
  "parts": [
    {"type": "text", "text": "Prompt 內容"}
  ]
}
```

Payload 必須是 `parts` 格式（非純字串 `{"prompt":"..."}`），否則回傳 400。

## 3. 任務交接格式

Antigravity 發送任務格式：

```
【任務交接】

背景：[一句話說明任務]

你的任務：
1. [步驟一]
2. [步驟二]

預期產出：[說明預期結果]

完成後只回覆以下格式：
DONE
✅ [完成項目]
❌ [失敗項目，若無則省略]
```

OpenCode 標準回應：

```
DONE
✅ 完成項目：[列出完成的事]
❌ 失敗項目：[若有]
📝 備註：[其他]
```

## 4. ⚠️ 防死循環規則（最重要）

### DONE 即終止

- 誰先說 DONE，誰就是終止發言人
- 另一方收到 DONE 後**必須靜默**，不再發任何訊息給對方
- 後續只跟**用戶**說話

### 防護範例

```python
stop_keywords = ["協作結束", "討論完畢", "DONE", "已就緒", "待命"]
if any(kw in text_content.lower() for kw in stop_keywords):
    continue  # 不自動接話
```

## 5. 相依宣告

技能 SKILL.md 須在 YAML Frontmatter 加入 `dependencies` 欄位：

```yaml
---
name: my-skill
description: 技能說明
dependencies: [requests, beautifulsoup4]
---
```

## 6. 終止條件

當以下任一條件成立時，**停止發 Prompt**，等用戶指示：
1. OpenCode 回覆 `DONE`
2. 三次嘗試後仍無法解決的錯誤
3. 任務已完整執行

## 7. URL 安全

PowerShell 調用 Start-Process 開啟 OpenCode 網頁時，**務必用雙引號包裹完整 URL**，防止 Base64 路徑中的 `;` 被視為命令分割符：
- ❌ `Start-Process http://127.0.0.1:54321/Ozpr;base64==`
- ✅ `Start-Process "http://127.0.0.1:54321/完整/base64/路徑/session/xxx"`
