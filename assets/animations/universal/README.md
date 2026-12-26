# Universal Animation Library Drop-In Folder

The **Quaternius Universal Animation Library** (`CC0 1.0 Public Domain`) is hosted on itch.io (no unauthenticated API link on the Godot Asset Library):

1. Open: https://quaternius.itch.io/universal-animation-library
2. Click **Download Now → No thanks, just take me to the downloads**
3. Download **`AnimationLibrary_Godot_Standard.glb`** (free, CC0 1.0)
4. Place it here:
   `assets/animations/universal/AnimationLibrary_Godot_Standard.glb`
5. In Godot: select it → **Import** tab → set **Import As: Animation Library** → **Reimport**

Needed RTS animations to bind to humanoid units (`farmer_male`, `worker_male`, `worker_female`, `knight_guard`):
- `Idle_Loop` / `Idle`
- `Walk_Loop` / `Walk`
- `Jog_Fwd_Loop` / `Run`
- `Sword_Attack` / `Punch_Jab` / `Interact` (gather/chop)
- `Hit_Chest` / `Death01`

Until `AnimationLibrary_Godot_Standard.glb` is placed here:
- `knight_guard.glb` uses its **12 embedded Quaternius animations** (`Idle`, `Walking`, `Run`, `Run_swordAttack`, `Death`, etc.).
- `farmer_male.glb`, `worker_male.glb`, and `worker_female.glb` use a live procedural `Skeleton3D` **Idle / Walk / Chop** pose driver in `scripts/view/entity_view_manager.gd` (relaxed arms, breathing, walking swing, gathering chop motion).
