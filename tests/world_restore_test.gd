extends SceneTree

# Exercise the same snapshot API as the HUD without touching the player's save.
func _initialize() -> void:
	call_deferred("check_restore")

func check_restore() -> void:
	var m := preload("res://scenes/Match.tscn").instantiate() as MatchController
	root.add_child(m)
	var before := m.state.entities.keys()
	var snap := SnapshotStore.capture_snapshot(m.state, m.economy, m.production, m.research)
	if not m.issue_train(1, &"worker")["accepted"]:
		quit(2)
		return
	for tick in 600:
		m.step_tick()
	if m.state.entities.size() <= before.size():
		quit(2)
		return
	var applied := SnapshotStore.apply_snapshot(snap, m.state, m.economy, m.production, m.research, m.combat)
	var views := m.get_node("Entities") as EntityViewManager
	print("Saved entities ", before.size(), ", applied ", applied, ", restored entities ", m.state.entities.size(), ", views ", views.view_count())
	quit(0 if applied and m.state.entities.keys() == before and views.view_count() == before.size() else 1)
