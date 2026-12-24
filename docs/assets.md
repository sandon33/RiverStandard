# Blender inventory, rigging and export

[Project index](../gameplan.md) · Revision 0.1 · Design proposal

## Art contract

Use matte sun-baked materials. Palette starts at clay #B56B47, reed #C5AB70, water #446D74 and ink #28251F. Keep faction dye on separate masks. Check silhouettes in grayscale at the furthest zoom. Start each class with one representative model and approve it inside the game camera before making variants.


| IDs and priority | Approximate size | Triangle target L0 / L1 / L2 | Texture and motion | Collision |
|---|---|---|---|---|
| U01 worker P1 | 1.75 m | 3200 / 1400 / 450 | shared 2K atlas, tool sockets | radius 0.35 m |
| U02 guard, U03 bow P1 | 1.85 m | 3800 / 1500 / 500 | human rig, shield or quiver | radius 0.4 m |
| U04 rider P2 | 2.6 m high | 6500 / 2800 / 900 | 2K mount set, seat socket | radius 0.7 m |
| U05 ram P2 | 4 m long | 4500 / 1800 / 600 | timber atlas, log slide | 2×1 cells |
| B01 hall, B04 yard P1 | 8 m, 6 m wide | 9000 / 3600 / 900 | 2K kit, cloth flag | balance grid |
| B02 house, B03 depot, B05 plot P1 | 4 m wide | 4000 / 1500 / 450 | 1K kit, staged meshes | balance grid |
| B06 tower P1, B07 stable, B08 workshop P2 | 4–6 m wide | 6000 / 2400 / 650 | tile kit, banner | balance grid |
| N01 deer P1, N02 boar P3 | 1–2 m long | 2200 / 900 / 300 | 1K hide atlas, graze | visual only for deer |
| R01 tree, R02 bush, R03 stone, R04 gold P1 | 1–7 m | 1100 / 400 / 100 | terrain atlas, stump swap | source cells |
| E01 reeds, E02 rocks, E03 road P1 | 0.3–2 m | 300 / 100 / cull | 1K scatter sheet | none |
| P01 axe, P02 pick, P03 basket P1 | human scale | 300 / 100 / cull | worker atlas | none |
| I01 commands, I02 portraits P1 | 64 and 256 px | flat | transparent source, team safe | UI bounds |

## Blender handoff

Keep editable sources outside res:// at art_source/category/id.blend. Split collections into reference, render and export. Model in metres. Centre character origins between feet and buildings at footprint centre on ground. Apply mesh transforms before binding. Keep consistent rest pose and root bone. Use UV padding, shared materials and at most two opaque slots per unit. Validate normals against a neutral light.

Export selected mesh, skeleton and named clips to res://assets/models/category/id.glb. Wrap each imported scene in a separate view scene for sockets and team masks. Compare a 2 m cube and forward arrow before batch export. Verify ground contact, scale, weapon orientation, clip names, no missing textures and no unexpected cameras after reimport.

## Motion sheet

Author in place at 30 fps. Idle 90 frames, walk 30, run 20, carry 36, build 36, repair 36, fall 40. A chop or mine loop starts low, reaches overhead on frame 12, retraces the same arc to contact on frame 21 and recovers by frame 30. Emit chips for trees and sparks for rock only at contact. The tool stays attached to both hands. Use a single event per loop even after blending.

Guard thrust contacts on frame 15 of 30. Bow release on 22 of 36. Adjust playback to the commanded cycle. Blend locomotion over 0.12 s. Death interrupts immediately and holds the final pose. At small screen sizes reduce pose update frequency and disable secondary cloth. No animation event awards damage or resources.
