# 遊玩與測試說明

## 直接遊玩

| 平台 | 檔案 | 第一次開啟 |
| --- | --- | --- |
| Windows | `DEA.exe` | SmartScreen 出現時，選「其他資訊 → 仍要執行」（程式沒有購買簽章） |
| macOS | `DEA-macOS.zip` 解壓後的 `.app` | 在「系統設定 → 隱私權與安全性」按「強制打開」 |

從原始碼執行：安裝 [Godot 4.8](https://godotengine.org/download)（標準版，不需要 .NET），匯入 `game/project.godot`，按 F5。

## 操作

| 動作 | 鍵盤滑鼠 | 手把 |
| --- | --- | --- |
| 移動／瞄準 | WASD／滑鼠 | 左搖桿／右搖桿 |
| 普通攻擊 | 左鍵（按住連發） | RT |
| 技能一、二 | 右鍵、Q | LT、LB |
| 領悟的技能 | E、R | RB、X |
| 閃避 | 空白鍵 | A |
| 互動、點燈、救人 | F（點燈與救人要按住） | B |
| 選單 | Esc | Start |

## 多人連線

房主的遊戲就是伺服器，最多四人。房主離開時，其他人會回到標題畫面。

### IP 直連（現在就能用）

1. 房主選「建立房間 → 用 IP 直連開房」，按 Esc 可以看到自己的 IP。
2. 隊友選「加入房間」，輸入房主的 IP。
3. 同一個區域網路可以直接連。跨網路時，房主要在路由器開放 UDP 24680，或使用 Tailscale 之類的虛擬區域網路。

同一台電腦也能測：開兩個遊戲，第二個加入 `127.0.0.1`。

### Steam（需要先安裝外掛）

遊戲內的 Steam 大廳已經寫好，但需要 GodotSteam 外掛。**這部分只用模擬的 Steam 介面測過流程，還沒有在真正的 Steam 上跑過。**

1. 用 Godot 開啟專案，在上方的 AssetLib 搜尋「GodotSteam GDExtension」，下載並安裝到 `addons/godotsteam/`，然後重新開啟專案。
2. 啟動並登入 Steam，再執行遊戲。「建立房間 → 用 Steam 邀請好友」應該可以按。
3. 進入事務所後按 Esc，選「邀請 Steam 好友」。
4. 測試需要兩台電腦、兩個 Steam 帳號，雙方都要安裝外掛的版本。

開發期使用 Valve 的測試 App ID 480，不必先付上架費。取得自己的 App ID 後，改 [`steam_lobby.gd`](../game/scripts/core/steam_lobby.gd) 的 `APP_ID`。

外掛包含 Valve 的程式庫，所以 `.gitignore` 排除了它，不會進到這個公開 repo。

## 想調整遊戲時

| 想改的內容 | 檔案 |
| --- | --- |
| 技能傷害、冷卻、說明 | `game/data/skill_db.gd` |
| 探員血量、速度、起始技能 | `game/data/agent_db.gd` |
| 敵人血量、抗性、人數加成 | `game/data/enemy_db.gd` |
| 敵人波次、小潔台詞 | `game/data/case_001.gd` |
| 小鎮的建築與街燈位置 | `game/scripts/world/town_level.gd` |
| 角色外型、場景物件 | `tools/art/`（Blender Python） |
| 音樂、音效 | `tools/audio/make_audio.py` |

## 測試指令

在 repo 根目錄執行，`godot` 換成你的 Godot 4.8 執行檔。

```bash
godot --headless --path game dev/tests.tscn
```

```bash
godot --headless --fixed-fps 60 --path game -- --solo --mission --bot=1 --watch=1000 --agent=ranger
```

第一行是單元測試。第二行讓自動玩家單人打完整個案件，最後會印出 `RESULT win=true`。其他參數見 [`main.gd`](../game/scripts/core/main.gd) 與 [`observer.gd`](../game/dev/observer.gd)。
