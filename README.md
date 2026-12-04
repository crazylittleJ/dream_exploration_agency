# D.E.A. — Dream Exploration Agency

夢境探索事務所｜AI Coding Project

45° 斜俯視角、2D Pixel Art 角色與具高低差的 3D 場景所構成的單人 ARPG。玩家是 DreamLinker，小潔是行動支援 NPC。第一個目標是完成一個可玩的案件 Demo，而非完整遊戲。

## Status
M0 — Repository Foundation. 設計與開發流程初始化；遊戲尚未實作，尚無可玩版本。所有 Proposed 項目需人類確認。

## Scope
- Godot 4.x / 3D World + 2D Sprite；GDScript-first（Proposed）。
- 單人優先，Windows/macOS 為目標平台（Proposed）。
- 3–4 種初始探員；小潔保留黑色和服、紅色大蝴蝶結與純黑貓。
- 七種傷害類型、兩種裝甲、對應抗性；數值計算可隱藏於玩家端。
- 第一個小關卡：任務、探索、戰鬥、返回事務所。關卡細節 Proposed。

## Design documents
- [World building](docs/WORLD_BUILDING.md)
- [Combat specification](docs/COMBAT_SPEC.md)
- [Art style bible](docs/ART_STYLE_BIBLE.md)
- [Character design](docs/CHARACTER_DESIGN.md)
- [Architecture](docs/ARCHITECTURE.md)
- [Roadmap](docs/ROADMAP.md)
- [Test plan](docs/TEST_PLAN.md)
- [AI development rules](AGENTS.md)

## Workflow
GitHub Issue → feature branch → implementation and tests → pull request → human review/playtest → human merge. M0 bootstrap is the only direct-main exception. See [Issues](https://github.com/crazylittleJ/dream_exploration_agency/issues).

## Rights
Public repository does not grant a license by itself. Code and art licensing are pending owner decision. No third-party or reference art is included in M0. Do not upload assets without verified rights and owner approval.

## Creative & gameplay foundation (M0.1)
- [Asset pipeline](docs/ASSET_PIPELINE.md) and [reference inventory](references/ASSET_MANIFEST.md)
- [Prologue (Proposed)](docs/PROLOGUE.md)
- [Emberwatch gameplay reference](docs/GAMEPLAY_REFERENCE.md)
M0.1 documentation review precedes M1. No images or gameplay code included. M1 will validate a small approved pixel-art test kit before production.
