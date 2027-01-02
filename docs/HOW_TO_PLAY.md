# 遊玩與測試說明

## 直接遊玩

| 平台 | 檔案 | 第一次開啟 |
| --- | --- | --- |
| Windows | `DEA.exe` | SmartScreen 出現時，選「其他資訊 → 仍要執行」（程式沒有購買簽章） |
| macOS | `DEA-macOS.zip` 解壓後的 `.app` | 在「系統設定 → 隱私權與安全性」按「強制打開」 |

檔案在 [Releases 頁面](https://github.com/crazylittleJ/dream_exploration_agency/releases/latest)。公開下載的版本不含 Steam 外掛，只能用 IP 直連或單人遊玩。

從原始碼執行：安裝 [Godot 4.8](https://godotengine.org/download)（標準版，不需要 .NET），匯入 `game/project.godot`，按 F5。

## 操作

| 動作 | 鍵盤滑鼠 | 手把 |
| --- | --- | --- |
| 移動／瞄準 | WASD／滑鼠 | 左搖桿／右搖桿 |
| 普通攻擊 | 左鍵（按住連發） | RT |
| 技能一、二 | 右鍵、Q | LT、LB |
| 領悟的技能 | E、R、C | RB、X、Y |
| 跳躍 | 空白鍵 | A |
| 互動、點燈、檢票、救人 | F（點燈、檢票與救人要按住） | B |
| 選單 | Esc | Start |

跳躍會往移動方向跳一小段，站著時往面對的方向跳。騰空時可以躲過貼地的攻擊：號誌橫樑、火牆、守燈人的燈杖重擊、皮箱的啃咬。要拉開距離時，請用衝鋒或翻滾。

不確定圖像代表什麼招式時，按 Esc 選「查看招式」。

萬一角色卡在場景裡，按 Esc 選「卡住了，回到安全的位置」。

## 選擇案件

在事務所走到任務板前按 F，就能選擇要出發的案件。由房主決定，隊友也可以打開來看。結案之後，任務板會自動換成下一件。

| 案件 | 玩法 |
| --- | --- |
| 001 不再亮起的街燈 | 點亮街燈，形成安全區，別讓影子把燈熄掉 |
| 002 沒有終點的末班車 | 看右上角的線索分辨乘客。真正的乘客按住 F 檢票，冒充者直接攻擊 |

## 多人連線

房主的遊戲就是伺服器，最多四人。房主離開時，其他人會回到標題畫面。

### IP 直連（現在就能用）

1. 房主選「建立房間 → 用 IP 直連開房」，按 Esc 可以看到自己的 IP。
2. 隊友選「加入房間」，輸入房主的 IP。
3. 同一個區域網路可以直接連。跨網路時，房主要在路由器開放 UDP 24680，或使用 Tailscale 之類的虛擬區域網路。

同一台電腦也能測：開兩個遊戲，第二個加入 `127.0.0.1`。

### Steam

開發期使用 Valve 的測試 App ID 480（Spacewar），不必先付上架費。**呼叫方式已對照真正的 GodotSteam 4.24，整套流程也用模擬的 Steam 跑過，但還沒有在兩個真正的 Steam 帳號之間測過。**

**玩家**

1. 每個人先啟動並登入自己的 Steam，再開遊戲。先開了遊戲也沒關係，在「建立房間」按「重試」即可。
2. 房主選「建立房間 → 用 Steam 開房，邀請好友」。進入事務所後按 Esc，選「邀請 Steam 好友」，在清單按「邀請」。
3. 朋友有三種加入方式，任選一種：
   - 遊戲畫面上方跳出邀請時，按「加入」。
   - 在遊戲裡選「加入房間」，點好友的房間。
   - 在 Steam 好友名單對房主按右鍵，選「加入遊戲」。

使用 App ID 480 時，朋友的遊戲**必須已經開著**。如果沒開，Steam 會改為啟動 Spacewar，這是共用測試 ID 的限制，換成自己的 App ID 就會消失。Steam 也會把遊戲顯示成 Spacewar。

兩台電腦要使用同一個版本，也要是 Steam 好友。同一個 Steam 帳號不能同時在兩台電腦上互相連線。

**開發者**

```bash
python tools/get_godotsteam.py
```

這會從 Godot 官方商店下載外掛到 `game/addons/godotsteam/`。之後重新開啟 Godot 專案，直接按 F5 或匯出即可，匯出檔會自動帶上 Steam 的程式庫。外掛包含 Valve 的程式庫，`.gitignore` 已排除，不會進到這個公開 repo。沒有安裝外掛時，遊戲照常執行，只是 Steam 按鈕不能按。

取得自己的 App ID 後，改 [`steam_service.gd`](../game/scripts/online/steam_service.gd) 的 `APP_ID`。

## 想調整遊戲時

| 想改的內容 | 檔案 |
| --- | --- |
| 技能傷害、冷卻、說明 | `game/data/skill_db.gd` |
| 招式圖像 | `tools/art/icons.py`，或直接換掉 `game/assets/icons/招式代號.svg` |
| 跳躍的距離、高度、冷卻 | `game/scripts/actors/avatar.gd` 最上面的 `JUMP_` 常數 |
| 黑貓會做的事 | `game/scripts/actors/cat.gd` 的 `idea()` |
| 探員血量、速度、起始技能 | `game/data/agent_db.gd` |
| 敵人血量、抗性、人數加成 | `game/data/enemy_db.gd` |
| 敵人波次、小潔台詞 | `game/data/case_001.gd`、`case_002.gd` |
| 分辨乘客的線索 | `game/data/case_002.gd` 的 `CLUES` |
| 場景配置 | `game/scripts/world/town_level.gd`、`train_level.gd` |
| 新增一個案件 | 照 [ADDING_A_CASE](ADDING_A_CASE.md) 的步驟 |
| 角色外型、場景物件 | `tools/art/`（Blender Python） |
| 音樂、音效 | `tools/audio/make_audio.py` |

## 測試指令

在 repo 根目錄執行，`godot` 換成你的 Godot 4.8 執行檔。

```bash
godot --headless --path game dev/tests.tscn
```

```bash
godot --headless --fixed-fps 60 --path game -- --solo --mission --case=002 --bot=1 --watch=1000 --agent=ranger
```

第一行是單元測試。第二行讓自動玩家單人打完整個案件，最後會印出 `RESULT win=true`。`--case=001` 可以換成第一個案件。

安裝 GodotSteam 之後，可以檢查遊戲用到的每個 Steam 呼叫是否仍與外掛相符。更新外掛版本時請先跑這一項：

```bash
godot --headless --path game -s dev/steam_contract.gd
```

其他參數見 [`main.gd`](../game/scripts/core/main.gd) 與 [`observer.gd`](../game/dev/observer.gd)。
