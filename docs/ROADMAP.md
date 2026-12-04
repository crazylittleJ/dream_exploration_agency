# Roadmap
M0 Foundation: documentation, templates, backlog; pending human acceptance. No game code or art.
Proposed sequence (eight-week planning budget, not a promise):
| Milestone | Target | Gate |
| --- | --- | --- |
| M1 | Engine/CI, camera, terrain, movement & aim | movement playtest |
| M2 | Damage, projectile, flame skill | formula tests and independent aim |
| M3 | Enemy AI & kite integration | retreat left/cast right/defeat enemy |
| M4 | 3–4 agents | distinct roles |
| M5 | Agency hub, Kiyone, mission communications | briefing/return flow |
| M6 | Case 001 map, enemies, boss | complete playable case |
| M7 | Regression, performance, release | owner approves Windows/macOS demo |
Parallel art track: style review → base template → Kiyone/agents → environment kit → in-game consistency check. Do not upload assets until approved. Proposed demo 10–20 minutes, one hub, one case, limited enemies and boss. No open world, co-op, crafting or procedural maps.
One issue per branch, 1–2 concurrent independent tasks maximum (Proposed). Dependencies must be accepted before starting dependent implementation. Owner reviews PR and playtests. See GitHub Issues for live status; no automatic merge.

## M0.1 — Creative & Gameplay Foundation
Documentation PR only; no code/images. Review #22 (directories), #23 (asset policy), #24 (Proposed prologue), #25 (Emberwatch reference) together with #1 before starting #3/M1. Owner accepts or explicitly defers Proposed details; no automatic merge. M1 includes a minimal rights-cleared pixel test kit alongside graybox map; test shared scale and style before production. M2/M3 use basic combat animation and VFX, M4 agents, M5 Kiyone/cat/agency and M5–M6 Proposed skippable opening, M6 case art. Art pipeline may run in parallel within dependencies. No final art production in M0.1.
