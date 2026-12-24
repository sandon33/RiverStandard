extends SceneTree

## QA-10: Vision & fog-of-war verification (P10-T001 & P10-T002)
## Pass condition: Hidden squad absent from hover, audio, minimap, and target list.

var _failed: bool = false


func _init() -> void:
	call_deferred("_run_all")


func _assert_true(cond: bool, msg: String) -> void:
	if not cond:
		printerr("FAIL: ", msg)
		_failed = true


func _run_all() -> void:
	var vis := VisionSystem.new(96, 96, 2.0)

	# Place friendly scout at (16, 48) with 10 m sight (5 cells)
	vis.register_observer(1, 1, Vector2i(16, 48), 10.0)

	# Hidden enemy squad at (30, 48) (14 cells = 28 m away, outside sight)
	# Hidden enemy structure at (32, 48)
	var entities: Dictionary = {
		1: {"id": 1, "owner_id": 1, "def_id": &"guard", "cell": Vector2i(16, 48), "is_structure": false},
		20: {"id": 20, "owner_id": 2, "def_id": &"guard", "cell": Vector2i(30, 48), "is_structure": false},
		21: {"id": 21, "owner_id": 2, "def_id": &"guard", "cell": Vector2i(31, 48), "is_structure": false},
		30: {"id": 30, "owner_id": 2, "def_id": &"depot", "cell": Vector2i(32, 48), "is_structure": true},
	}

	# 1. BEFORE crossing vision boundary: enemy squad MUST be absent from ALL channels
	var view_before := vis.get_permitted_view(1, entities, 1)
	_assert_true(not (view_before["hoverable"] as Array).has(20), "Hidden unit 20 must be absent from hover")
	_assert_true(not (view_before["audio_emitters"] as Array).has(20), "Hidden unit 20 must be absent from audio")
	_assert_true(not (view_before["target_list"] as Array).has(20), "Hidden unit 20 must be absent from target list")
	for blip in view_before["minimap_blips"]:
		_assert_true(int(blip["entity_id"]) != 20 and int(blip["entity_id"]) != 21, "Hidden squad must be absent from minimap")

	# 2. Move scout to (29, 48) -> enemy squad & depot now visible
	vis.move_observer(1, Vector2i(29, 48))
	var view_after := vis.get_permitted_view(1, entities, 10)
	_assert_true((view_after["hoverable"] as Array).has(20), "Visible unit 20 must appear in hover")
	_assert_true((view_after["audio_emitters"] as Array).has(20), "Visible unit 20 must appear in audio")
	_assert_true((view_after["target_list"] as Array).has(20), "Visible unit 20 must appear in target list")
	_assert_true((view_after["visible_units"] as Array).has(21), "Visible unit 21 must appear in visible_units")

	# 3. Remove observer immediately on death -> moving unit disappears, structure retains dated silhouette
	vis.remove_observer_immediately(1)
	var view_dead := vis.get_permitted_view(1, entities, 14)
	_assert_true(not (view_dead["hoverable"] as Array).has(20), "Enemy unit must vanish immediately on observer death")
	_assert_true(not (view_dead["target_list"] as Array).has(20), "Enemy unit must vanish from target list on observer death")
	_assert_true(vis.is_cell_explored(1, Vector2i(30, 48)), "Previously viewed cell must stay EXPLORED")
	_assert_true(not vis.is_cell_visible(1, Vector2i(30, 48)), "Previously viewed cell must no longer be VISIBLE")
	_assert_true((view_dead["structure_silhouettes"] as Array).size() == 1, "Seen enemy depot must retain dated silhouette")
	_assert_true(int(view_dead["structure_silhouettes"][0]["last_seen_tick"]) == 10, "Silhouette must keep last_seen_tick=10")

	# 4. Ridge blocks line of sight behind it
	var ridge_vis := VisionSystem.new(32, 32, 2.0)
	ridge_vis.set_ridge(Vector2i(12, 10), true)
	ridge_vis.register_observer(2, 1, Vector2i(10, 10), 12.0)
	_assert_true(ridge_vis.is_cell_visible(1, Vector2i(11, 10)), "Cell in front of ridge must be visible")
	_assert_true(not ridge_vis.is_cell_visible(1, Vector2i(14, 10)), "Cell behind ridge must be blocked")

	# 5. Verify fog shader loads cleanly
	var sh: Shader = load("res://shaders/fog.gdshader")
	_assert_true(sh != null, "res://shaders/fog.gdshader must load")

	if _failed:
		printerr("QA-10 FAILED")
		quit(1)
		return

	print("PASS: QA-10 vision (hidden squad excluded from hover/audio/minimap/targets, dead observer cleared immediately, structure silhouette retained, ridge blocks LOS, fog.gdshader loaded)")
	quit(0)
