# Test Plan
> 這份測試計畫對應舊的里程碑。現行測試見 [HOW_TO_PLAY](HOW_TO_PLAY.md#測試指令)。
## M0
Review document links, approved/proposed distinction, exact combat formula, all damage routes and Nature subtypes, Kiyone reference, no art/code, templates and backlog. Owner acceptance required.
## Proposed test gates
M1: launch pinned Godot, fixed orthographic 45° camera, WASD eight-direction movement, independent mouse aim, ramp/high platform, collision and occlusion.
M2: verify COMBAT_SPEC vectors and all routing, float tolerance, valid/invalid inputs after policy approval, projectile collision across elevations.
M3: enemy pursues, attacks, dies; player retreats left while aiming/casting right and defeats enemy; no regression or script errors.
M4: 3–4 roles selectable, distinct skills; common calculator.
M5: Kiyone briefing/handheld message/debrief and black cat; mission state transitions.
M6: start from hub, finish case or fail safely, return and replay; no softlocks.
M7: headless regression, manual Windows/macOS exports, frame rate and art consistency review at target zoom. Proposed 60 fps target; record hardware and actual metrics.
Report commit SHA, engine version, test command, actual exit status, logs, manual steps, expected and observed results. Do not mark unexecuted tests as passing. Human verifies gameplay feel and art.
