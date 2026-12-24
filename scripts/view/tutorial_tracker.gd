class_name TutorialTracker
extends RefCounted

## Teaches one action at a time (docs/ui_ux.md):
## 0: idle worker, 1: select tree, 2: wait for deposit, 3: place house.
## Advances from simulation events even if the player acts early.

enum Step {
	IDLE_WORKER = 0,
	SELECT_TREE = 1,
	WAIT_DEPOSIT = 2,
	PLACE_HOUSE = 3,
	COMPLETE = 4,
}

const PROMPTS: Dictionary = {
	Step.IDLE_WORKER: "Select an idle worker near your hall.",
	Step.SELECT_TREE: "Right-click a tree to gather wood.",
	Step.WAIT_DEPOSIT: "Wait for your worker to deposit wood.",
	Step.PLACE_HOUSE: "Build a house to expand population.",
	Step.COMPLETE: "Tutorial complete.",
}

var current_step: Step = Step.IDLE_WORKER
var dismissed: bool = false
var _completed_flags: Dictionary = {}


func reset() -> void:
	current_step = Step.IDLE_WORKER
	dismissed = false
	_completed_flags.clear()


func dismiss() -> void:
	dismissed = true


func record_event(event_id: StringName) -> void:
	_completed_flags[event_id] = true
	_advance()


func get_prompt() -> String:
	if dismissed:
		return ""
	return String(PROMPTS.get(current_step, ""))


func is_complete() -> bool:
	return current_step == Step.COMPLETE


func _advance() -> void:
	while true:
		match current_step:
			Step.IDLE_WORKER:
				if _completed_flags.has(&"idle_worker_selected"):
					current_step = Step.SELECT_TREE
				else:
					return
			Step.SELECT_TREE:
				if _completed_flags.has(&"tree_selected"):
					current_step = Step.WAIT_DEPOSIT
				else:
					return
			Step.WAIT_DEPOSIT:
				if _completed_flags.has(&"wood_deposited"):
					current_step = Step.PLACE_HOUSE
				else:
					return
			Step.PLACE_HOUSE:
				if _completed_flags.has(&"house_placed"):
					current_step = Step.COMPLETE
				else:
					return
			_:
				return
