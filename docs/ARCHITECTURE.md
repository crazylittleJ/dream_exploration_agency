# Architecture
Approved: Godot 4.x, 3D World + 2D Sprite, fixed 45° view, terrain elevation. No implementation during M0.
## Proposed
GDScript-first; Windows/macOS; single-player first, later co-op exploration. Pin exact Godot version in M1 after environment check.
Use Camera3D orthographic, CharacterBody3D movement, AnimatedSprite3D presentation, NavigationAgent3D enemy navigation, Area3D hit detection, Resource data, CanvasLayer HUD, AnimationPlayer sequences. X/Z ground, Y elevation. Camera-relative movement independent from aim; raycast mouse to valid world surfaces. Validate projectile elevation and occlusion. Separate simulation and render orientation.
Structure: game/project.godot; game/scenes/{agency,dream_worlds,agents,enemies,ui}; game/scripts/{core,combat,movement,ai,mission}; game/data/{agents,skills,enemies,missions}; game/assets; tests; tools. Create actual folders as needed rather than empty scaffolding.
Combat calculator pure and independent of scene/UI; health component receives damage event; presentation consumes combat events. Store balance data centrally. Mission state machine: briefing → active → success/failure → return → debrief. NPC dialogue separate from mission logic.
CI proposal: pinned Godot headless import and scripted tests; report commands and actual exit codes. Test visual behavior on real Windows/macOS manually. No multiplayer infrastructure or procedural generation in MVP.

## M0.1 gameplay reference and asset boundary
[GAMEPLAY_REFERENCE.md](GAMEPLAY_REFERENCE.md) defines Emberwatch behavioral continuity and 2D-to-3D migration constraints. Preserve independent movement/aim, moving casts and kite regression; use actual 3D world physics and the DEA damage formula, not Emberwatch's projection or damage logic. Separate design-only references/ from game/assets/ runtime resources, per [ASSET_PIPELINE.md](ASSET_PIPELINE.md). Text-only directory placeholders exist in M0.1; M1 creates project and approved minimal visual test kit. Proposed prologue implementation in M5–M6, separate narrative data and scene state; skip follows same briefing transition.
