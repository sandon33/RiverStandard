# Local tools and connection checks

[Project index](../gameplan.md) · Revision 0.1 · Design proposal

## Baseline

Verified locally on 2026-12-24 (Phase 00 / QA-00):

- **Godot**: `4.8.stable.official.6b1d9928d` at `E:\WORK\installed\Godot_v4.8-stable_win64\Godot_v4.8-stable_win64.exe` (and `_console.exe`).
- **Project**: `e:/WORK/GAME/Vasu/vasu` (`config/name="Vasu"`, features `4.8`, `Forward Plus`, Windows driver `d3d12`, physics `Jolt Physics`, no main scene, no autoloads, no enabled plugins, 0 scenes, 0 scripts, 1 asset `icon.svg`).
- **Blender**: `5.2.4 LTS` (live MCP session, unsaved scene `Scene`, workspace `Layout`, collection `Collection` with `Camera` and `Light`, metric units, scale `1.0`).
- **MCP status**:
  - `godot` MCP (`@coding-solo/godot-mcp`): live; `get_godot_version`, `get_project_info`, `create_scene`, `add_node` verified. Note: `update_project_uids` prepends `res://` to absolute Windows paths (logged as `R09` in `known_issues.md`).
  - `blender` MCP: live; `get_blendfile_summary_path_info`, `get_objects_summary`, `execute_blender_code` verified.
- **QA-00 result**: Exported 2 m `QA00_TestCube` GLB (Y-up) from Blender, imported via Godot headless `--import`, verified `size=(2.0, 2.0, 2.0)`, `min_y=0.0`, `max_y=2.0`. Created scratch `scenes/qa00_cube_check.tscn` (`Node3D` root + `Marker3D` child `TestMarker`), verified on disk, repeated read checks with no duplicates, then removed test files.
- **Skills**: Existing `blender-*` (5.2+/5.3) skills are already installed locally. Marketplace search for `godot`/`blender` found no dedicated Godot skill package (only official `blender` plugin and CAD/robotics plugins).

## Local acceptance sequence

1. In the intended checkout identify project.godot, main scene, renderer, autoloads and enabled plugins. Save a clean baseline or worktree. Record editor versions with the commands below using actual executable paths.
2. In the local agent’s connection panel check each configured server. Record its transport, connection state and advertised tool names. Keep credentials out of logs. Do not guess a port or tool name.
3. Ask the Godot connection for project metadata. Compare the returned root and main scene with the editor. Read a scene hierarchy and match a named child. Wrong root means stop writes.
4. Ask Blender for active file, collection list and object count. Compare against the open session. In a disposable scene create a named 2 m cube and export only that object as GLB. Confirm dimensions and upright orientation in a scratch Godot scene. Remove only test objects.
5. Restart each connection and repeat the read. Record timestamps, client versions, server revision, supported operations, evidence and any restrictions in progress.

~~~powershell
godot --version
blender --version
# Run in a disposable project checkout after matching the engine
godot --headless --path . --editor --import
~~~

## Skill installation procedure

Search the local agent catalog for Godot scene editing and Blender asset export. Review maintainer, pinned revision, scripts and permissions. Use the host’s documented installation action for approved packages, reload the client and repeat the cube test. Record the exact install command if one was used. No verified package or client-specific install command was available here.

For a manual fallback, inspect the Godot scene tree directly, export selected meshes from Blender and use the editor import inspector. If a connection times out, compare the running editor instance with the configured target and check the server log. Treat an empty tool list separately from an operation denied by project permissions.
