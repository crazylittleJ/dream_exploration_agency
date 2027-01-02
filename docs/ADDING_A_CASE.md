# 新增一個案件

段落、敵人波次、三選一技能、倒地重來、Boss 登場落幕、中途加入、連線同步都由共用流程處理。一個新案件只要寫自己獨有的部分。

## 檔案

| 步驟 | 檔案 | 內容 |
| --- | --- | --- |
| 1 | `docs/setting/CASE_003.md` | 先寫故事、機制、關卡表，確認方向再動手 |
| 2 | `game/data/case_003.gd` | `BRIEF`、`RETURN_WIN`、四段 `STAGES`（台詞、波次、起點、音樂） |
| 3 | `game/data/cases.gd` | 在 `ORDER` 與 `ALL` 各加一行，任務板就會出現 |
| 4 | `game/scripts/world/xxx_level.gd` | 繼承 `StageKit`，用模型拼出場景，填好 `spawns`（每段的敵人出現位置） |
| 5 | `game/scripts/world/case_003_mission.gd` | 繼承 `mission.gd`，寫這個案件的玩法 |
| 6 | `game/data/enemy_db.gd`、`skill_db.gd` | 新敵人與招式的數值。敵人名稱要加在 `enemy.gd` 的 `KINDS` **最後面** |
| 7 | `tools/art/case003.py` | 新模型（照 `case002.py` 的寫法），輸出到 `game/assets/models/` |

最快的做法是複製案件 002 的檔案再改。

## `STAGES` 每一段需要的欄位

| 欄位 | 說明 |
| --- | --- |
| `id`、`name` | 英文代號、畫面上的名稱 |
| `spawn` | 這一段的起點。全滅重來時也從這裡開始 |
| `enter_z` | 探員往北（-Z）走過這條線，這一段就開始 |
| `music` | `assets/audio/bgm_名稱.ogg` |
| `enter`、`done` | 小潔在開始與結束時的台詞，格式是 `[表情, 文字]` |
| `waves` | 敵人波次 `{"at": 秒, "who": {"敵人": 數量}}`。數量以單人為準，人多會自動增加 |
| `phase2`、`phase3` | Boss 段落：進入第二、三階段的台詞 |

其他欄位可以自由增加，自己的流程程式讀得到就好。

## 流程程式可以覆寫的函式

都在 `mission.gd` 最上面，標示「案件覆寫」。

| 函式 | 何時呼叫 |
| --- | --- |
| `lay_out()` | 建立場景與可互動物件 |
| `begin_stage(i)`、`tick_stage(dt, s)` | 一段開始、每格更新（只在房主執行） |
| `clear_stage()`、`reset_stage()` | 一段完成、全滅重來之前 |
| `opens_before(i)` | 從中途開始測試時，要先打開哪些門 |
| `send_late(id)` | 補傳狀態給中途加入的玩家 |
| `boss_arrives()`、`boss_falls(b)` | Boss 登場、落幕的演出 |
| `extra_prompt()`、`extra_markers()` | 畫面上的互動提示與方向標記 |
| `todo(a)` | 告訴自動玩家接下來要做什麼，這樣才能自動測試 |

完成一段時呼叫 `_done()`，改變目標時呼叫 `_phase(階段, 目標文字)`。

## 連線要注意的事

- 判定只在房主執行。要通知所有人時用 `Net.tell("名稱", [參數])`，對應的函式是 `net_名稱()`。
- 需要同步狀態的物件（街燈、乘客）加進 `gadgets`，並提供 `state_byte()`、`apply_state()`、`usable()`、`hold()`。
- 隨機結果由房主決定後傳給大家，不要讓每台電腦各自亂數。

## 完成前的檢查

在 `game/` 資料夾執行，`godot` 換成你電腦上的 Godot 4.8：

```bash
godot --headless --path . dev/tests.tscn
```

```bash
godot --headless --fixed-fps 60 --path . -- --solo --mission --case=003 --bot=1 --agent=ranger --watch=900
```

```bash
godot --headless --fixed-fps 60 --path . -- --solo --mission --case=003 --do=pockets --watch=300
```

- 第一個指令會檢查每個案件的欄位、敵人、音樂、字型是否齊全。
- 第二個指令讓自動玩家單人打完整個案件，最後應該印出 `RESULT win=true`。加上 `--stage=3` 可以直接從第四段開始。
- 第三個指令會找出「擠得進去、走不出來」的窄縫，要印出 `bad=0`。靠牆的家具請用一整塊碰撞盒補到牆邊。
- 四位探員都要跑過，也要測多人與中途加入。
