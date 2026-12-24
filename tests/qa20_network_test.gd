extends SceneTree

## QA-20: Network pilot verification (P20-T001 & P20-T002)
## Pass condition: Repeated orders charge once and rejoin restores permitted view within 60 s.

var _failed: bool = false


func _init() -> void:
	call_deferred("_run_all")


func _assert_true(cond: bool, msg: String) -> void:
	if not cond:
		printerr("FAIL: ", msg)
		_failed = true


func _run_all() -> void:
	var host := ServerHost.new()
	var eco := EconomySystem.new()
	eco.init_player_stock(1, 200, 180, 50, 0)
	eco.init_player_stock(2, 200, 180, 50, 0)

	var vis := VisionSystem.new(96, 96, 2.0)
	vis.register_observer(1, 1, Vector2i(16, 48), 10.0)
	vis.register_observer(2, 2, Vector2i(80, 48), 10.0)

	var entities: Dictionary = {
		1: {"id": 1, "owner_id": 1, "def_id": &"worker", "cell": Vector2i(16, 48), "is_structure": false},
		2: {"id": 2, "owner_id": 2, "def_id": &"worker", "cell": Vector2i(80, 48), "is_structure": false},
	}

	# 1. Connect two clients (reject mismatched version)
	_assert_true(not bool(host.register_client(3, 1, "0.0.1")["joined"]), "Version mismatch must be rejected")
	_assert_true(bool(host.register_client(1, 1)["joined"]), "Client 1 must connect")
	_assert_true(bool(host.register_client(2, 2)["joined"]), "Client 2 must connect")

	# 2. Repeated order charges EXACTLY ONCE
	var actors1: Array[int] = [1]
	var ack1 := host.submit_order(1, 10, actors1, {"food": 50}, entities, eco)
	var ack2 := host.submit_order(1, 10, actors1, {"food": 50}, entities, eco)
	_assert_true(bool(ack1["accepted"]) and not bool(ack1["duplicate"]), "First order must execute")
	_assert_true(bool(ack2["accepted"]) and bool(ack2["duplicate"]), "Repeated sequence must return duplicate ack")
	_assert_true(eco.get_stock(1, &"food") == 150, "Repeated order must charge 50F ONCE (leaving 150), got %d" % eco.get_stock(1, &"food"))

	# Foreign actor order rejected
	var foreign_ack := host.submit_order(1, 11, [2] as Array[int], {}, entities, eco)
	_assert_true(not bool(foreign_ack["accepted"]) and foreign_ack["reason"] == "foreign_actor", "Foreign actor order must be rejected")

	# 3. Disconnect client 1, advance 30 s (<= 60 s), rejoin -> restores permitted view WITHOUT leaking hidden enemy
	host.disconnect_client(1)
	host.advance_time(30.0)
	var rejoin_ok := host.reconnect_client(1, vis, entities, 600)
	_assert_true(bool(rejoin_ok["rejoined"]), "Rejoin within 60 s must succeed")
	_assert_true(int(rejoin_ok["last_seq"]) == 10, "Rejoin must report last accepted sequence=10")
	var snap: Dictionary = rejoin_ok["snapshot"]
	_assert_true(not (snap["target_list"] as Array).has(2), "Rejoin snapshot must NOT leak hidden enemy unit 2")

	# 4. Disconnect client 2, advance 65 s (> 60 s), rejoin rejected
	host.disconnect_client(2)
	host.advance_time(65.0)
	var rejoin_exp := host.reconnect_client(2, vis, entities, 1900)
	_assert_true(not bool(rejoin_exp["rejoined"]) and rejoin_exp["reason"] == "slot_expired", "Rejoin after 60 s must expire")

	if _failed:
		printerr("QA-20 FAILED")
		quit(1)
		return

	print("PASS: QA-20 network pilot (2 clients validated, repeated order charged once, rejoin at 30s restored filtered view, expired at 65s)")
	quit(0)
