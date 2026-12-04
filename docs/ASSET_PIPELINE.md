# Asset Pipeline — M0.1
Status: approved direction (separate references/runtime, canonical Kiyone, early M1 test art); implementation details below Proposed until owner approval.

## Directory contract
- references/characters/kiyone/: CHARACTER.md and reference inventory; original_design/, turnaround/, expressions/, pixel_art/ hold approved reference material only.
- references/characters/dreamlinkers/, references/environments/, references/style/: future approved references.
- game/assets/sprites/{npcs/kiyone,companions/black_cat,agents,enemies}/: runtime sprites.
- game/assets/{terrain,props,vfx,ui,audio}/: runtime assets. No image or audio files in M0.1.
- Unapproved originals remain outside the public repo (local private storage); never add them to Git history. The textual inventory records status, not private paths or URLs. Reference art is not imported at runtime.

## Workflow
1. Consult ART_STYLE_BIBLE.md and character identity manifest; lock a shared style baseline after M1 visual test.
2. Generate/draw candidate art privately with the same approved references, palette, viewpoint, proportions, pixel density and lighting. Record generator/tool, version, source and edits where applicable.
3. Owner reviews character identity, stylistic consistency and rights. Public upload requires explicit approval plus verified redistribution and game-use rights; AI generation does not automatically establish rights.
4. Export approved runtime PNGs with transparent background where appropriate; align cells and feet pivot; document directions and animation frame order. Validate frame grid, alpha, scale, orientation and imported appearance.
5. Submit via scoped PR, with manifest update, asset diff, in-game comparison at target zoom and limitations. Reject inconsistent or unauthorized files. Keep previous approved versions traceable via commits; do not overwrite silently.

## Proposed naming and metadata
Stable lowercase IDs, e.g. kiyone_idle_se_v001.png; direction codes n/ne/e/se/s/sw/w/nw; frame sequence documented rather than inferred. No mirroring asymmetric bow without approval. Proposed cell 96x128 px, terrain 64x64 px or compatible scale, 8 directions, 8–12 animation fps, nearest filtering. All dimensions and animation targets are candidates, not locked. Derive pixel-to-world ratio and pivot in M1. Proposed initial test kit: one agent, one comparison NPC or enemy sprite, one ground texture and one elevation/prop sample; use only owner-approved original placeholders or rights-cleared art. If none approved, use geometric placeholders and record art gate blocked.
Use [asset manifest](../references/ASSET_MANIFEST.md) per asset. Concept art is not a production sprite sheet. Check consistency in-game before generating large batches.

## Milestone placement
M0.1: text-only folders, manifest and policies (#22–#23). M1: small test kit, camera, feet alignment, silhouette, texture density and elevated ground comparison (#4, #17–#18); approve shared scale before mass generation. M2/M3: prototype idle/run/cast/hit plus VFX; M4: initial agents; M5: Kiyone, cat, office; M6: final demo environment and boss. #21 is the expanded environment kit, not a prerequisite for M1 placeholders. Do not start asset production until relevant approvals; no images uploaded in this PR.
