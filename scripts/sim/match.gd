class_name MatchController
extends Node3D

## Root controller for a single match instance.
## Owns MatchState, immutable Definitions, and the fixed 50 ms simulation clock.

signal tick_completed(tick_index: int, sim_time_s: float)
signal match_restarted(match_seed: int)

const FIXED_DT_S: float = 0.05
const FIXED_DT_MS: int = 50
const DEFAULT_SEED: int = 41

var definitions: Definitions = Definitions.new()
var state: MatchState = MatchState.new()
var commands: CommandQueue = CommandQueue.new()
var paused: bool = false
var _accumulator_s: float = 0.0
var _initialized: bool = false


func _ready() -> void:
	if not _initialized:
		start_match(DEFAULT_SEED)


func _physics_process(delta: float) -> void:
	if not _initialized or paused or state.phase != MatchState.Phase.ACTIVE:
		return
	advance_time(delta)


func start_match(match_seed: int = DEFAULT_SEED) -> void:
	definitions.load_defaults()
	var errors := definitions.validate()
	assert(errors.is_empty(), "Definitions validation failed: %s" % ", ".join(errors))
	_accumulator_s = 0.0
	paused = false
	commands.clear()
	state.reset(match_seed)
	_initialized = true


func restart() -> void:
	var current_seed := state.seed
	_accumulator_s = 0.0
	paused = false
	commands.clear()
	state.reset(current_seed)
	match_restarted.emit(current_seed)


func advance_time(delta_s: float) -> int:
	if paused or state.phase != MatchState.Phase.ACTIVE:
		return 0
	if delta_s <= 0.0:
		return 0
	_accumulator_s += delta_s
	var ticks_run := 0
	while _accumulator_s + 1e-9 >= FIXED_DT_S:
		_accumulator_s = maxf(0.0, _accumulator_s - FIXED_DT_S)
		step_tick()
		ticks_run += 1
	return ticks_run


func step_tick() -> void:
	state.tick += 1
	state.sim_time_s = float(state.tick) * FIXED_DT_S
	tick_completed.emit(state.tick, state.sim_time_s)
