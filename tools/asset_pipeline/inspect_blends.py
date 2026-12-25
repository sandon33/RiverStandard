"""Safe read-only .blend model inspector run inside Blender with --disable-autoexec.

Usage:
  blender --background --disable-autoexec "<file.blend>" --python inspect_blends.py -- "<out.json>" "<rel_path>"
"""

import json
import sys
import bpy
import mathutils

argv = sys.argv[sys.argv.index("--") + 1:]
out_json = argv[0]
rel_path = argv[1]

depsgraph = bpy.context.evaluated_depsgraph_get()
total_tris = 0
mesh_count = 0
armatures = []
materials = set()
uv_count = 0
min_v = [float("inf"), float("inf"), float("inf")]
max_v = [float("-inf"), float("-inf"), float("-inf")]
has_bounds = False

for obj in bpy.data.objects:
    if obj.type == "ARMATURE":
        armatures.append(obj.name)
    elif obj.type == "MESH":
        mesh_count += 1
        eval_obj = obj.evaluated_get(depsgraph)
        me = eval_obj.to_mesh()
        try:
            me.calc_loop_triangles()
            total_tris += len(me.loop_triangles)
            if len(me.uv_layers) > 0:
                uv_count += 1
            for m in me.materials:
                if m:
                    materials.add(m.name)
            for corner in eval_obj.bound_box:
                wc = eval_obj.matrix_world @ mathutils.Vector(corner)
                has_bounds = True
                for i in range(3):
                    min_v[i] = min(min_v[i], float(wc[i]))
                    max_v[i] = max(max_v[i], float(wc[i]))
        finally:
            eval_obj.to_mesh_clear()

actions = [a.name for a in bpy.data.actions]
dims = [round(max_v[i] - min_v[i], 3) for i in range(3)] if has_bounds else None

record = {
    "rel_path": rel_path,
    "blender_file_version": list(bpy.data.version),
    "mesh_objects": mesh_count,
    "triangles": total_tris,
    "dimensions_xyz": dims,
    "materials": sorted(materials),
    "meshes_with_uv": uv_count,
    "armatures": armatures,
    "actions": actions,
}

try:
    existing = json.loads(open(out_json, "r", encoding="utf-8").read())
except Exception:
    existing = {}

existing[rel_path] = record
with open(out_json, "w", encoding="utf-8") as f:
    json.dump(existing, f, indent=2)

print("INSPECTED:", rel_path, "tris=", total_tris, "dims=", dims, "arms=", len(armatures), "anims=", len(actions))
