# Architecture
Approved: Godot 4.x, 3D World + 2D Sprite, fixed 45° view, terrain elevation. No implementation during M0.
## Proposed
GDScript-first; Windows/macOS; single-player first, later co-op exploration. Pin exact Godot version in M1 after environment check.
Use Camera3D orthographic, CharacterBody3D movement, AnimatedSprite3D presentation, NavigationAgent3D enemy navigation, Area3D hit detection, Resource data, CanvasLayer HUD, AnimationPlayer sequences. X/Z ground, Y elevation. Camera-relative movement independent from aim; raycast mouse to valid world surfaces. Validate projectile elevation and occlusion. Separate simulation and render orientation.
Structure: game/project.godot; game/scenes/{agency,dream_worlds,agents,enemies,ui}; game/scripts/{core,combat,movement,ai,mission}; game/data/{agents,skills,enemies,missions}; game/assets; tests; tools. Create actual folders as needed rather than empty scaffolding.
Combat calculator pure and independent of scene/UI; health component receives damage event; presentation consumes combat events. Store balance data centrally. Mission state machine: briefing → active → success/failure → return → debrief. NPC dialogue separate from mission logic.
CI proposal: pinned Godot headless import and scripted tests; report commands and actual exit codes. Test visual behavior on real Windows/macOS manually. No multiplayer infrastructure or procedural generation in MVP.
