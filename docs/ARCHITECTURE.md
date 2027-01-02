# 架構

Godot 4.8、GDScript、Compatibility 繪圖模式。全 3D，固定 45 度視角（鏡頭俯角 50 度，事務所 42 度）。

## 連線

- **房主制**：房主同時是玩家與伺服器。傳輸方式有單人、ENet（IP 直連）、線上服務（目前是 Steam），上層程式碼完全相同。
- **自己的移動**由自己的電腦決定，手感即時。**傷害、冷卻、敵人、街燈、救援**由房主裁定。
- **快照**：每秒 20 次，用緊湊的二進位格式傳送位置、血量與狀態。實測四人全程，房主對每位隊友約 3～5 KB/s。
- **事件**：出招、命中、台詞等用可靠訊息傳送。所有場景訊息都經過 `Net.tell()`（房主 → 所有人）與 `Net.ask()`（玩家 → 房主），並帶有場景編號，舊場景的訊息會被丟棄。
- **不依賴傳輸層的順序保證**：Steam 的不可靠訊息可能亂序，所以快照與玩家狀態都帶有序號，過期的直接丟棄。
- 可以中途加入。房主會補傳目前段落、已開的門與案件自己的狀態，並讓新隊友補選技能。

## 案件

所有案件登錄在 `game/data/cases.gd`。`mission.gd` 負責共用流程（段落、波次、三選一、倒地重來、Boss 演出），每個案件繼承它，只寫自己獨有的玩法。街燈、乘客這類可互動物件放進 `gadgets`，狀態就會自動跟著快照同步。步驟見 [ADDING_A_CASE](ADDING_A_CASE.md)。

## 資料夾

| 位置 | 內容 |
| --- | --- |
| `game/data/` | 技能、探員、敵人、案件的數值與台詞 |
| `game/scripts/core/` | 連線、流程、設定、音效 |
| `game/scripts/online/` | 線上服務的共同介面、Steam 的實作、邀請通知 |
| `game/scripts/combat/` | 傷害公式、技能執行、特效 |
| `game/scripts/actors/` | 探員、敵人與 Boss |
| `game/scripts/world/` | 事務所、任務共用流程、各案件的流程與場景、鏡頭、輸入 |
| `game/scripts/ui/` | 開場、選單、遊戲內介面 |
| `game/dev/` | 單元測試、自動玩家、觀察器、截圖工具 |
| `tools/art/` | 產生所有模型的 Blender Python 程式，`chibi/` 取自 moon-tide |
| `tools/audio/` | 產生所有音樂與音效的程式 |

## 線上服務與其他平台

遊戲只透過 [`online_service.gd`](../game/scripts/online/online_service.gd) 使用房間、好友與邀請。新增平台時，寫一個子類別，拿到 `MultiplayerPeer` 之後交給 `Net.host_with()` 或 `Net.join_with()`，其餘程式不用改。

### iOS App Store 評估

可行。遊戲邏輯、連線協定、美術與資料都能沿用，以下幾項要另外處理：

| 項目 | 現況 | 需要的工作 |
| --- | --- | --- |
| 線上服務 | Steam 沒有 iOS 版 | 另寫一個 `OnlineService`。建議 Epic 線上服務：免費、有大廳與 P2P 連線，Godot 有支援 iOS 的外掛。電腦版若也接上同一個服務，就能與 iOS 互連 |
| 觸控操作 | 只有鍵盤滑鼠與手把 | 雙虛擬搖桿加技能鈕。輸入集中在 `player_input.gd`，可以獨立替換 |
| 切到背景 | 房主切到背景時，整局會中斷 | 短時間暫停與重新連線；長期可考慮房主轉移或專用伺服器 |
| 畫面與效能 | 只在電腦的 Compatibility 模式測過 | 在真機測試，必要時改用 Mobile（Metal）模式並降低燈光數量 |
| 介面 | 以 16:9 桌面為準 | 安全區域、較大的字與按鈕 |
| 上架 | 尚未開始 | Apple 開發者帳號（年費）、裝有 Xcode 的 Mac、簽章、隱私權說明與年齡分級 |

為了讓這條路保持暢通，新功能請避免直接呼叫 Steam，並讓操作都經過 `player_input.gd`。

## 重建素材

需要 Python 3.13。產生後用 Godot 重新匯入。

```bash
pip install bpy==5.3.1 numpy scipy scikit-image matplotlib pillow fonttools
```

```bash
cd tools/art && python kiyone.py ../../game/assets/models && python agents.py ../../game/assets/models && python enemies.py ../../game/assets/models && python town.py ../../game/assets/models && python case002.py ../../game/assets/models
```

```bash
cd tools/audio && python make_audio.py ../../game/assets/audio
```

```bash
cd tools/art && python catwalk.py ../../game/assets/models && python icons.py ../../game/assets/icons
```

`catwalk.py` 是黑貓的行走版本，坐著時仍使用 `kiyone.py` 產生的原本模型。`icons.py` 把招式圖像畫成 SVG，不需要 Blender。

角色頭像由遊戲內的模型算出：執行 `game/dev/portraits.tscn`。

## 素材來源

- 小潔與黑貓的建模程式來自專案擁有者的 moon-tide。探員、敵人、場景以同一套工具新製。
- 音樂與音效全部由程式合成。
- 招式圖像由 `tools/art/icons.py` 畫成，沒有使用外部圖庫。
- 字型為 Noto Sans TC 與 Noto Serif TC（SIL OFL 1.1，授權文字在 `game/assets/fonts/OFL.txt`），精簡成常用繁中字。
- 開場影片來自 PR #28 的 `DEA-Prologue.mp4`，轉成 Godot 可播放的 Ogg Theora。
