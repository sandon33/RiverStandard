class_name WorkerAnimEvents
extends RefCounted

## Single-contact-event-per-loop latch for 30 fps chop/mine animations (docs/assets.md).
## Contact occurs at frame 21 of 30 (0.70 normalized). Immune to blend overshoot.

const FPS: float = 30.0
const LOOP_FRAMES: float = 30.0
const CONTACT_FRAME: float = 21.0
const LOOP_DURATION_S: float = 1.0 # 30 frames / 30 fps
const CONTACT_NORM: float = CONTACT_FRAME / LOOP_FRAMES # 0.70

var loop_index: int = 0
var elapsed_s: float = 0.0
var contact_count: int = 0
var _emitted_in_loop: bool = false


func reset() -> void:
	loop_index = 0
	elapsed_s = 0.0
	contact_count = 0
	_emitted_in_loop = false


func step(dt_s: float) -> int:
	if dt_s <= 0.0:
		return 0
	var emitted := 0
	var remaining := dt_s
	while remaining > 1e-9:
		var prev_elapsed := elapsed_s
		var step_chunk := minf(remaining, LOOP_DURATION_S - prev_elapsed)
		var next_elapsed := prev_elapsed + step_chunk
		var norm := next_elapsed / LOOP_DURATION_S

		if not _emitted_in_loop and norm + 1e-6 >= CONTACT_NORM:
			_emitted_in_loop = true
			contact_count += 1
			emitted += 1

		if next_elapsed + 1e-6 >= LOOP_DURATION_S:
			elapsed_s = 0.0
			loop_index += 1
			_emitted_in_loop = false
		else:
			elapsed_s = next_elapsed

		remaining -= step_chunk
	return emitted
