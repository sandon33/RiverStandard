# River Standard villagers

Five male and five female low-poly variants, using the project's Quaternius CC0 farmer_male, worker_male, villager_female_medieval and worker_female meshes. Includes custom garments, clothing textures, animation and tools. Male and female rigs share main limb names but differ in bone count.

Drag a GLB into a Godot scene. Use AnimationPlayer and select Idle, Walk, Run, Gather, Chop, Mine, CarryWood, CarryStone, Build, Farm, Fishing or Death. The clips are in place. Set loop mode for repeating actions in Godot import settings. The axe and pickaxe are part of the animated scene. The animations use approximate grips. EntityViewManager selects the worker model and loops repeating actions and plays Death once. No impact effects are attached.

Editable Blender 5.2 sources are in sources. That folder has .gdignore to prevent duplicate imports. Rebuilding with tools/village_pack.py overwrites generated models and source files. Keep custom edits separately. Verify with Godot 4.8 using --script tests/villagers.gd from the project root. Review the twelve pose sheets in docs/evidence/villagers.

These assets use 512 px procedural base color, normal and roughness maps on cloth. No bespoke face sculpts, AO bake, manual LOD chain or motion capture. Inspect cloth, feet and grips before close-up use.
