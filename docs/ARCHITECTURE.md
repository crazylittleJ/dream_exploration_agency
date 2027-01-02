# 架構

Godot 4.8、GDScript、Compatibility 繪圖模式。全 3D，固定 45 度視角（鏡頭俯角 50 度，事務所 42 度）。

## 連線

- **房主制**：房主同時是玩家與伺服器。傳輸方式有單人、ENet（IP 直連）、Steam，上層程式碼完全相同。
- **自己的移動**由自己的電腦決定，手感即時。**傷害、冷卻、敵人、街燈、救援**由房主裁定。
- **快照**：每秒 20 次，用緊湊的二進位格式傳送位置、血量與狀態。實測四人全程，房主對每位隊友約 3～5 KB/s。
- **事件**：出招、命中、台詞等用可靠訊息傳送。所有場景訊息都經過 `Net.tell()`（房主 → 所有人）與 `Net.ask()`（玩家 → 房主），並帶有場景編號，舊場景的訊息會被丟棄。
- 可以中途加入。房主會補傳目前段落、已開的門，並讓新隊友補選技能。

## 資料夾

| 位置 | 內容 |
| --- | --- |
| `game/data/` | 技能、探員、敵人、案件的數值與台詞 |
| `game/scripts/core/` | 連線、Steam 大廳、流程、設定、音效 |
| `game/scripts/combat/` | 傷害公式、技能執行、特效 |
| `game/scripts/actors/` | 探員、敵人與 Boss |
| `game/scripts/world/` | 事務所、任務流程、小鎮、街燈、鏡頭、輸入 |
| `game/scripts/ui/` | 開場、選單、遊戲內介面 |
| `game/dev/` | 單元測試、自動玩家、觀察器、截圖工具 |
| `tools/art/` | 產生所有模型的 Blender Python 程式，`chibi/` 取自 moon-tide |
| `tools/audio/` | 產生所有音樂與音效的程式 |

## 重建素材

需要 Python 3.13。產生後用 Godot 重新匯入。

```bash
pip install bpy==5.3.1 numpy scipy scikit-image matplotlib pillow fonttools
```

```bash
cd tools/art && python kiyone.py ../../game/assets/models && python agents.py ../../game/assets/models && python enemies.py ../../game/assets/models && python town.py ../../game/assets/models
```

```bash
cd tools/audio && python make_audio.py ../../game/assets/audio
```

角色頭像由遊戲內的模型算出：執行 `game/dev/portraits.tscn`。

## 素材來源

- 小潔與黑貓的建模程式來自專案擁有者的 moon-tide。探員、敵人、場景以同一套工具新製。
- 音樂與音效全部由程式合成。
- 字型為 Noto Sans TC 與 Noto Serif TC（SIL OFL 1.1，授權文字在 `game/assets/fonts/OFL.txt`），精簡成常用繁中字。
- 開場影片來自 PR #28 的 `DEA-Prologue.mp4`，轉成 Godot 可播放的 Ogg Theora。
