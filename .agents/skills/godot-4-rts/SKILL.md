---
name: godot-4-rts
description: Godot 4.8 GDScript, 3D scene integration, Skeleton3D/AnimationLibrary retargeting, smooth tick-to-frame interpolation, D3D12 visual verification, headless CLI testing, and Godot MCP workflow for River Standard (e:\WORK\GAME\Vasu\vasu). Use whenever editing Godot scenes, scripts, shaders, animations, HUD, or running Godot tests.
---

# Godot 4.8 RTS Development & Verification Skill

**Project:** River Standard (`e:\WORK\GAME\Vasu\vasu`)  
**Engine:** Godot `4.8.stable.official.6b1d9928d` (Windows D3D12, Forward+, Jolt Physics)  
**Godot Console CLI:** `E:\WORK\installed\Godot_v4.8-stable_win64\Godot_v4.8-stable_win64_console.exe`

---

## 1. Godot MCP & CLI Conventions

- **Use Godot MCP** (`get_godot_version`, `get_project_info`, `create_scene`, `add_node`, `save_scene`, `run_project`, `get_debug_output`) for live editor inspection/editing when applicable.
- **Known MCP quirk (`R09`):** `update_project_uids` prepends `res://` to absolute Windows paths. Use Godot CLI headless import instead:
  ```powershell
  & "E:\WORK\installed\Godot_v4.8-stable_win64\Godot_v4.8-stable_win64_console.exe" --headless --path "e:\WORK\GAME\Vasu\vasu" --import
  ```
- **Force re-import of a replaced `.glb`/`.gltf`:** delete its `.import` sidecar file first, then run `--import`.
- **Syntax check a single script:**
  ```powershell
  & "E:\WORK\installed\Godot_v4.8-stable_win64\Godot_v4.8-stable_win64_console.exe" --headless --path "e:\WORK\GAME\Vasu\vasu" --check-only --script "res://scripts/path.gd"
  ```

---

## 2. GDScript 4.8 Strict Typing Rules (Common Pitfalls)

Always avoid untyped inference errors that break script loading into `Nil`:
- **Never** use `:=` on untyped `Dictionary.get(...)` or ambiguous method returns — write explicit types:
  ```gdscript
  var is_guard: bool = rec.get("def_id") == &"guard"
  var can_place: bool = bool(_match.grid.can_reserve_footprint(site, bdef.footprint, true))
  ```
- **Never** assign a ternary on array literals to a typed `Array[String]` or `Array[int]` — use `if / else`:
  ```gdscript
  var idle_cands: Array[String] = ["Idle"]
  if is_guard:
      idle_cands = ["Sword_Idle", "Idle"]
  ```
- **Never** call `.clear()` on a read-only Dictionary; reassign `{}`.
- Normalize `int` vs `float` after JSON round-trips (checksums, save/load).
- Always check `is_inside_tree()` before calling `look_at()` — use `look_at_from_position(pos, target, Vector3.UP)` when adding a camera.

---

## 3. Simulation vs Presentation Separation (Smooth 20 Hz → 60+ FPS)

- Simulation ticks run at **20 Hz (`0.05 s`)** inside `MatchController`.
- Rendering (`_process(delta)`) runs at **60–144 FPS**.
- **Do NOT snap** `view.position = rec["position"]` directly on render frames or check only single-frame `move_vec > 0`:
  - **Interpolate position smoothly:** `view.position = view.position.lerp(target_pos, clampf(delta * 12.0, 0.0, 1.0))` (snap only on spawn/teleport > `4.0 m`).
  - **Interpolate facing yaw smoothly:** `view.rotation.y = lerp_angle(view.rotation.y, target_yaw, clampf(delta * 10.0, 0.0, 1.0))`.
  - **Use movement hysteresis** (`_move_hold[eid] = 0.25–0.30 s`) combined with `MovementSystem.get_unit_state(eid).arrived` so `Walk`/`Run` clips never stutter back to `Idle` between simulation ticks.
  - **Scale animation speed to ground velocity:** match `ap.speed_scale` to `actual_speed / clip_reference_speed` (clamped e.g. `0.55..1.8`) so feet never glide or sprint in place.

---

## 4. `Skeleton3D` & Universal Animation Library Retargeting

When retargeting animations between glTF/GLB rigs (e.g., `AnimationLibrary_Godot_Standard.glb` → Quaternius villagers):
1. **Always check each `Skeleton3D` node's world orientation** (`global_transform.basis.orthonormalized().get_rotation_quaternion()`). Legacy Blender Z-up exports often have `(-90°, 0°, 0°)` while Y-up libraries have `(0°, 0°, 0°)`.
2. **Always sample inside the SceneTree** (`root.add_child(...)` + `await process_frame`) so `AnimationPlayer.seek(t, true)` updates `Skeleton3D` poses.
3. **Use parent-before-child world-space FK retargeting:**
   ```text
   G_src_now  = ual_world_q * global_pose_rot(ual_sk, si)
   G_dst_tgt  = (G_src_now * G_src_rest^-1) * G_dst_rest
   Q_dst_loc  = G_dst_parent(t)^-1 * G_dst_tgt
   ```
4. **Build separate libraries per distinct rest pose** (e.g., `rts_villager_male_anims.tres` vs `rts_villager_female_anims.tres`) to avoid shoulder/hip twist.
5. **Looping & oneshot clips:** set `LOOP_LINEAR` on `Idle`, `Walk`, `Jog_Fwd`, `Sprint`, `Interact`, `Fixing_Kneeling`, `Sword_Idle`; set `LOOP_NONE` + `_oneshot_hold` timer on `Jump`, `Sword_Attack`, `Hit_Chest`, `Death01`.
6. **Stagger idle start offsets:** `ap.seek(fmod(float(entity_id) * 0.61, anim_len), true)` so groups don't move identically.

---

## 5. Mandatory Automated & Visual Verification

Headless tests alone are **never** enough for visual or animation changes. Always run:
1. **Live D3D12 E2E test & screenshots:**
   ```powershell
   & "E:\WORK\installed\Godot_v4.8-stable_win64\Godot_v4.8-stable_win64_console.exe" --path "e:\WORK\GAME\Vasu\vasu" --script "res://tests/e2e_playable_test.gd"
   ```
2. **Close-up inspection** of any changed 3D model or animation (`Idle`, `Walk`, `Run`, `Jump`) using `read_file` on real rendered PNGs.
3. **Adjacent suites as applicable:**
   - `res://tests/anim_verify_test.gd` (verifies bone-rotation deltas across all 6 characters)
   - `res://tests/hud_buttons_test.gd` (verifies every UI button & zero hotkey badges)
   - `res://tests/qa13_mvp_test.gd` (verifies 1280×720 HUD layout & 3 full matches)
4. Update `CHANGELOG.md`, `docs/progress.md`, commit, and push to `origin main`.

---

## 6. Project Conventions

- Keep simulation deterministic & decoupled from `scripts/view/` presentation adapters.
- Never place raw unextracted packs or Unity/UE variants in Godot import paths — protect with `.gdignore` and `.gitignore`.
- Preserve `tests/e2e_playable_test.gd` node paths when editing `scenes/Match.tscn`.
