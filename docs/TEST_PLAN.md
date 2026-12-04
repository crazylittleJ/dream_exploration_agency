# Test Plan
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

## M0.1 acceptance and future additional gates
- Verify references/ and game/assets/ separated, textual manifests and links valid, no binary art/gameplay implementation, original Kiyone identity retained; dimensions and opening text Proposed; four issues linked to PR; owner approval required before merge/M1.
- M1: compare at actual game zoom one approved sprite and sample terrain/prop, ground and raised platform; verify consistent pixel density, nearest filtering, feet contact/pivot, depth/occlusion, lighting and silhouette. If rights not cleared, use geometric placeholders and mark visual gate pending. Validate left movement/right aim, diagonal normalization, ramps and elevation aim.
- M2/M3: moving cast, cooldown, projectile wall/elevation collision and enemy pursuit/kiting scenario per GAMEPLAY_REFERENCE.md. Test with actual commands and report results; never claim Emberwatch tests were rerun.
- M5/M6: intro skip and completion produce same mission state; captions readable; verify no duplicate reward, approved lore and art.
