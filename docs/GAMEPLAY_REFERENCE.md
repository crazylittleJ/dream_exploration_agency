# Gameplay Reference — Emberwatch
Approved direction: use Emberwatch as a behavioral reference, not a direct port of its old architecture. DEA's COMBAT_SPEC.md is authoritative; no changes to seven damage types, two armor classes or formula in M0.1.
Source repository: https://github.com/crazylittleJ/emberwatch
Pinned source revision: e6b67587508be631221fc0ad05f71e220bf4eac5 (main at review). Reference review only, not a test execution. No code/assets copied; reuse rights need confirmation.

## Source map
- [README-zh-TW.md](https://github.com/crazylittleJ/emberwatch/blob/e6b67587508be631221fc0ad05f71e220bf4eac5/README-zh-TW.md): controls, fixed-step battle, implementation map.
- [battle.gd](https://github.com/crazylittleJ/emberwatch/blob/e6b67587508be631221fc0ad05f71e220bf4eac5/scripts/battle.gd): move/aim/cast commands, cooldowns, melee cone, bolt, collisions, enemy behavior, outcome.
- [projection.gd](https://github.com/crazylittleJ/emberwatch/blob/e6b67587508be631221fc0ad05f71e220bf4eac5/scripts/projection.gd): Vector2 diamond projection/inverse.
- [arena_view.gd](https://github.com/crazylittleJ/emberwatch/blob/e6b67587508be631221fc0ad05f71e220bf4eac5/scripts/arena_view.gd): Canvas 2D, foot sorting, sprites, skill preview.
- [smoke.gd](https://github.com/crazylittleJ/emberwatch/blob/e6b67587508be631221fc0ad05f71e220bf4eac5/tests/smoke.gd): projection, cooldown, projectile hit/occlusion, outcome, independent touch controls.

## Behavioral continuity
Preserve camera-relative WASD, independent pointer aim, moving while casting, kiting, skill cooldown and clear feedback. Melee cone, ranged projectile, range preview and slow are candidates for the appropriate milestones; key bindings beyond WASD/mouse and tuning Proposed. Maintain simulation/presentation separation and headless regression discipline.

## Platform migration
| Emberwatch | DEA |
| --- | --- |
| Vector2 grid | Vector3 X/Z ground, Y elevation |
| Manual projection/unprojection | orthographic Camera3D and raycast/valid surface aim |
| Canvas 2D / manual sort | Sprite3D/AnimatedSprite3D and 3D occlusion |
| Grid collision / custom movement | CharacterBody3D, 3D physics and NavigationAgent3D |
| Embedded damage logic | shared DEA damage calculator |
Reimplement platform-dependent pieces, retain testable gameplay contracts; do not transplant scripts or assets wholesale. Camera, physics layers, hit shapes, aim handling and render orientation need separate validation.

## Regression targets
M1 (#4–#5): screen-left movement with cursor right; eight-way normalized motion; slopes, raised platform, occlusion; valid aim at elevation. M2 (#7–#8): common damage calculator, cooldown gating, projectile/terrain hit and miss across heights. M3 (#9–#10): enemy pursues from right while player retreats left and casts right without movement-direction override; enemy loses HP and is defeated, player can survive and reset. Also test interruption/cooldown and walls. Record actual commands/results, engine and commit; manual playtest for feel. Existing Emberwatch main was inspected, not run; prior Kite Test ZIP merge status not verified.
