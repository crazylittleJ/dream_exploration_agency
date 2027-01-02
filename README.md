# D.E.A. 夢境探索事務所 · Dream Exploration Agency

**[繁體中文](#繁體中文)** ｜ **[English](#english)**

![商店街的守燈戰 / Holding the lamps on the shopping street](docs/site/street.webp)

## 繁體中文

一到四人合作的 3D 動作遊戲，固定 45 度視角，玩法類似《九張羊皮紙》。你是 DreamLinker，進入委託人的夢境調查異常，小潔在線上支援。

**[說明網站](https://crazylittlej.github.io/dream_exploration_agency/?lang=zh)**　·　**[下載](https://github.com/crazylittleJ/dream_exploration_agency/releases/latest)**　·　**[詳細遊玩說明](docs/HOW_TO_PLAY.md)**　·　**[背景設定集](docs/setting/README.md)**

### 案件

| 案件 | 委託 | 玩法 |
| --- | --- | --- |
| 001 不再亮起的街燈 | 有人在夢裡弄丟了母親的長相 | 點亮街燈形成安全區，別讓影子把燈熄掉 |
| 002 沒有終點的末班車 | 乘客一個個換成同一張臉 | 依線索分辨乘客：真的檢票，冒充的拆穿 |

四位探員、25 種招式、八種敵人、兩個 Boss。每完成一段就從三項能力中選一項，每次組合都不同。攻擊會誤傷隊友，可以在選單關閉。

### 下載與開啟

| 平台 | 檔案 | 第一次開啟 |
| --- | --- | --- |
| Windows 10／11 | [DEA-Windows.zip](https://github.com/crazylittleJ/dream_exploration_agency/releases/latest/download/DEA-Windows.zip) | 解壓縮後執行 `DEA.exe`。出現 SmartScreen 時選「其他資訊 → 仍要執行」 |
| macOS 11 以上 | [DEA-macOS.zip](https://github.com/crazylittleJ/dream_exploration_agency/releases/latest/download/DEA-macOS.zip) | 解壓縮後開啟 `.app`。被擋下時到「系統設定 → 隱私權與安全性」按「強制打開」 |

程式沒有購買簽章，所以系統第一次會先擋下來。

### 多人連線

房主的遊戲就是伺服器，最多四人，也可以一個人玩。

- **IP 直連**：房主選「建立房間 → 用 IP 直連開房」，隊友選「加入房間」輸入房主的 IP。跨網路時，房主要開放 UDP 24680。
- **Steam**：已經完成，正在小範圍測試，還沒有放進公開下載的版本。

所有人要使用相同的版本。

### 從原始碼執行

安裝 [Godot 4.8](https://godotengine.org/download)（標準版），匯入 `game/project.godot`，按 F5。

### 文件

- [背景設定集](docs/setting/README.md)：世界觀、角色、案件、開場
- [新增一個案件](docs/ADDING_A_CASE.md)
- [架構與素材來源](docs/ARCHITECTURE.md)
- [傷害公式](docs/COMBAT_SPEC.md)
- [AI 開發規則](AGENTS.md)

### 開發流程

Issue → 功能分支 → 實作與測試 → PR → 真人審查與試玩 → 由擁有者合併。

### 版權

公開這個 repo 不代表授權使用，程式與美術的授權方式由擁有者決定中。沒有確認權利並取得擁有者同意之前，請不要上傳素材。

---

## English

A co-op 3D action game for one to four players with a fixed 45° camera, in the spirit of *Nine Parchments*. You are a DreamLinker who enters clients’ dreams to find out what went wrong, while Kiyone supports you over the comms.

**[Website](https://crazylittlej.github.io/dream_exploration_agency/?lang=en)**　·　**[Download](https://github.com/crazylittleJ/dream_exploration_agency/releases/latest)**　·　**[Detailed guide (Chinese)](docs/HOW_TO_PLAY.md)**　·　**[Setting notes (Chinese)](docs/setting/README.md)**

In-game text is Traditional Chinese only for now.

### Cases

| Case | The request | How it plays |
| --- | --- | --- |
| 001 The Streetlights That Went Out | Someone has lost their mother’s face inside a dream | Light the lamps to make safe ground, and keep shadows from putting them out |
| 002 The Last Train With No Final Stop | One by one, the passengers turn into the same face | Use the clues: punch tickets for real passengers, attack the impostors |

Four agents, 25 skills, eight kinds of enemies and two bosses. After each section you choose one of three abilities, so no two runs line up the same. Attacks can hurt teammates; the host can turn this off in the menu.

### Download and first launch

| Platform | File | First launch |
| --- | --- | --- |
| Windows 10 / 11 | [DEA-Windows.zip](https://github.com/crazylittleJ/dream_exploration_agency/releases/latest/download/DEA-Windows.zip) | Unzip and run `DEA.exe`. If SmartScreen appears, choose “More info”, then “Run anyway” |
| macOS 11 or later | [DEA-macOS.zip](https://github.com/crazylittleJ/dream_exploration_agency/releases/latest/download/DEA-macOS.zip) | Unzip and open the `.app`. If it is blocked, go to System Settings, Privacy & Security, and click “Open Anyway” |

The builds are not code-signed, so your system will stop them the first time.

### Multiplayer

The host’s game is the server. Up to four players can join, and solo play works too.

- **Direct IP**: the host picks 建立房間 (Create room), then 用 IP 直連開房 (Host by IP). Friends pick 加入房間 (Join room) and enter the host’s IP. Over the internet, the host needs to forward UDP 24680.
- **Steam**: finished and in limited testing. It is not in the public download yet.

Everyone needs the same version.

### Run from source

Install [Godot 4.8](https://godotengine.org/download) (standard build), import `game/project.godot` and press F5.

### Documents

- [Setting notes](docs/setting/README.md) (Chinese): world, characters, cases, opening
- [Adding a case](docs/ADDING_A_CASE.md) (Chinese)
- [Architecture and asset sources](docs/ARCHITECTURE.md) (Chinese)
- [Combat formula](docs/COMBAT_SPEC.md)
- [Rules for AI contributors](AGENTS.md)

### Workflow

Issue → feature branch → implementation and tests → pull request → human review and playtest → merged by the owner.

### Rights

This public repository does not grant a license by itself. Code and art licensing are pending the owner’s decision. Do not upload assets without verified rights and the owner’s approval.
