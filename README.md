# D.E.A. — Dream Exploration Agency

夢境探索事務所｜AI Coding Project

固定 45 度視角的 3D 合作動作遊戲，一到四人連線，玩法類似《九張羊皮紙》。玩家是 DreamLinker，進入委託人的夢境調查異常，小潔在線上支援。

**[說明網站](https://crazylittlej.github.io/dream_exploration_agency/)**　·　**[下載](https://github.com/crazylittleJ/dream_exploration_agency/releases)**　·　**[遊玩與測試說明](docs/HOW_TO_PLAY.md)**　·　**[背景設定集](docs/setting/README.md)**

## Status
Prototype 0.3：兩個案件都可以從事務所出發，打完 Boss 再回來結案。依專案擁有者指示，不再遵照原本的 M0～M7 里程碑。

## Scope
- Godot 4.8，全 3D 賽璐璐畫風，Windows 與 macOS。
- 一到四人合作，房主制。IP 直連可用；Steam 連線已完成，尚待兩個真實帳號測試。
- 四位探員、25 種探員技能（含普通攻擊）、八種敵人與兩個 Boss。
- 案件 001「不再亮起的街燈」：點亮並守住街燈。案件 002「沒有終點的末班車」：依線索分辨乘客的真偽。
- 七種傷害類型、兩種護甲，公式見 [COMBAT_SPEC](docs/COMBAT_SPEC.md)。

## Design documents
- [背景設定集（中文）](docs/setting/README.md)
- [Combat specification](docs/COMBAT_SPEC.md)
- [Architecture](docs/ARCHITECTURE.md)
- [新增一個案件的步驟](docs/ADDING_A_CASE.md)
- [AI development rules](AGENTS.md)

## Workflow
GitHub Issue → feature branch → implementation and tests → pull request → human review/playtest → human merge. M0 bootstrap is the only direct-main exception. See [Issues](https://github.com/crazylittleJ/dream_exploration_agency/issues).

## Rights
Public repository does not grant a license by itself. Code and art licensing are pending owner decision. 素材來源見 [ARCHITECTURE](docs/ARCHITECTURE.md#素材來源)。Do not upload assets without verified rights and owner approval.
