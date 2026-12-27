class_name NavGrid
extends RefCounted

## 2D navigation & footprint grid (configurable metres per cell, origin NW, x east, z south).
## Atomic whole-footprint reservations and 8-neighbour A* without corner cutting.

enum CellType {
	DRY = 0,
	WATER = 1,
	FORD = 2,
	CLIFF = 3,
}

var cell_size_m: float = 2.0
const DIRS_8: Array[Vector2i] = [
	Vector2i(1, 0),
	Vector2i(-1, 0),
	Vector2i(0, 1),
	Vector2i(0, -1),
	Vector2i(1, 1),
	Vector2i(1, -1),
	Vector2i(-1, 1),
	Vector2i(-1, -1),
]

var width: int = 192
var height: int = 192
var passability_revision: int = 0

var _cells: PackedByteArray
var _reserved: Dictionary = {} # int (flat index) -> int (owner/entity id)


func _init(grid_width: int = 192, grid_height: int = 192, spacing_m: float = 2.0) -> void:
	assert(spacing_m > 0.0)
	cell_size_m = spacing_m
	resize(grid_width, grid_height)


func resize(grid_width: int, grid_height: int) -> void:
	width = maxi(1, grid_width)
	height = maxi(1, grid_height)
	_cells = PackedByteArray()
	_cells.resize(width * height)
	_cells.fill(CellType.DRY)
	_reserved.clear()
	passability_revision += 1


func is_in_bounds(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.x < width and cell.y >= 0 and cell.y < height


func _idx(cell: Vector2i) -> int:
	return cell.y * width + cell.x


func paint_span(y: int, left: int, end: int, kind: CellType) -> void:
	if y < 0 or y >= height:
		return
	var start := y * width
	for x in range(maxi(left,0),mini(end,width)):
		_cells[start+x] = kind
	passability_revision += 1


func set_cell_type(cell: Vector2i, cell_type: CellType) -> void:
	if not is_in_bounds(cell):
		return
	var i := _idx(cell)
	if _cells[i] != cell_type:
		_cells[i] = cell_type
		passability_revision += 1


func get_cell_type(cell: Vector2i) -> CellType:
	if not is_in_bounds(cell):
		return CellType.WATER
	return _cells[_idx(cell)] as CellType


func is_reserved(cell: Vector2i) -> bool:
	if not is_in_bounds(cell):
		return true
	return _reserved.has(_idx(cell))


func get_reservation_owner(cell: Vector2i) -> int:
	if not is_in_bounds(cell):
		return -1
	return int(_reserved.get(_idx(cell), -1))


func is_walkable(cell: Vector2i) -> bool:
	if not is_in_bounds(cell):
		return false
	var i := _idx(cell)
	if _cells[i] == CellType.WATER or _cells[i] == CellType.CLIFF:
		return false
	return not _reserved.has(i)


func can_reserve_footprint(origin: Vector2i, size: Vector2i, dry_only: bool = true) -> bool:
	if size.x <= 0 or size.y <= 0:
		return false
	for dy in range(size.y):
		for dx in range(size.x):
			var c := Vector2i(origin.x + dx, origin.y + dy)
			if not is_in_bounds(c):
				return false
			var i := _idx(c)
			if _reserved.has(i):
				return false
			var ct := _cells[i] as CellType
			if dry_only and ct != CellType.DRY:
				return false
			if not dry_only and ct in [CellType.WATER,CellType.CLIFF]:
				return false
	return true


func reserve_footprint(origin: Vector2i, size: Vector2i, entity_id: int, dry_only: bool = true) -> bool:
	if not can_reserve_footprint(origin, size, dry_only):
		return false
	for dy in range(size.y):
		for dx in range(size.x):
			var c := Vector2i(origin.x + dx, origin.y + dy)
			_reserved[_idx(c)] = entity_id
	passability_revision += 1
	return true


func release_footprint(origin: Vector2i, size: Vector2i, entity_id: int = -1) -> int:
	var released := 0
	for dy in range(size.y):
		for dx in range(size.x):
			var c := Vector2i(origin.x + dx, origin.y + dy)
			if not is_in_bounds(c):
				continue
			var i := _idx(c)
			if _reserved.has(i) and (entity_id < 0 or int(_reserved[i]) == entity_id):
				_reserved.erase(i)
				released += 1
	if released > 0:
		passability_revision += 1
	return released


func reserved_cell_count() -> int:
	return _reserved.size()


func cell_to_world(cell: Vector2i) -> Vector3:
	return Vector3(
		(float(cell.x) + 0.5) * cell_size_m,
		0.0,
		(float(cell.y) + 0.5) * cell_size_m
	)


func world_to_cell(world_pos: Vector3) -> Vector2i:
	return Vector2i(
		int(floor(world_pos.x / cell_size_m)),
		int(floor(world_pos.z / cell_size_m))
	)


func flood_reachable(start: Vector2i) -> PackedByteArray:
	var visited := PackedByteArray()
	visited.resize(width * height)
	if not is_walkable(start):
		return visited
	# Without corner cutting, diagonal reachability equals cardinal reachability.
	# Flood horizontal spans to avoid allocating a queue entry for each cell.
	var queue: Array[Vector2i] = [start]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_back()
		if visited[_idx(c)]:
			continue
		var left := c.x
		var right := c.x
		while left > 0 and is_walkable(Vector2i(left-1,c.y)):
			left -= 1
		while right+1 < width and is_walkable(Vector2i(right+1,c.y)):
			right += 1
		for x in range(left,right+1):
			visited[c.y*width+x] = 1
		for y in [c.y-1,c.y+1]:
			if y < 0 or y >= height:
				continue
			var inside := false
			for x in range(left,right+1):
				var i: int = y*width+x
				var free := visited[i] == 0 and _cells[i] != CellType.WATER and _cells[i] != CellType.CLIFF and not _reserved.has(i)
				if free and not inside:
					queue.append(Vector2i(x,y))
				inside = free
	return visited


func find_path(start: Vector2i, goal: Vector2i) -> Array[Vector2i]:
	var empty: Array[Vector2i] = []
	if not is_walkable(start) or not is_walkable(goal):
		return empty
	if start == goal:
		return [start]

	# Prefer progress on long trips across the half-metre grid. Short paths stay exact.
	var weight := 1.12 if start.distance_to(goal) > 150.0 else 1.0
	var total := width * height
	var start_idx := _idx(start)
	var goal_idx := _idx(goal)

	var g_score := PackedFloat32Array()
	g_score.resize(total)
	g_score.fill(INF)
	g_score[start_idx] = 0.0

	var came_from := PackedInt32Array()
	came_from.resize(total)
	came_from.fill(-1)

	var closed := PackedByteArray()
	closed.resize(total)

	# Binary min-heap storing [f_score, flat_idx]
	var heap_f: Array[float] = [_octile(start, goal)]
	var heap_i: Array[int] = [start_idx]

	while not heap_i.is_empty():
		var cur_idx: int = heap_i[0]
		var last_pos := heap_i.size() - 1
		if last_pos == 0:
			heap_i.pop_back()
			heap_f.pop_back()
		else:
			heap_i[0] = heap_i.pop_back()
			heap_f[0] = heap_f.pop_back()
			_sift_down(heap_f, heap_i, 0)

		if closed[cur_idx] != 0:
			continue
		closed[cur_idx] = 1

		if cur_idx == goal_idx:
			return _reconstruct_path(came_from, goal_idx)

		var cx := cur_idx % width
		var cy := int(cur_idx / width)
		var cur_g := g_score[cur_idx]

		for d in DIRS_8:
			var nx := cx + d.x
			var ny := cy + d.y
			if nx < 0 or nx >= width or ny < 0 or ny >= height:
				continue
			var ni := ny * width + nx
			if closed[ni] != 0:
				continue
			if _cells[ni] == CellType.WATER or _cells[ni] == CellType.CLIFF or _reserved.has(ni):
				continue
			var is_diag := (d.x != 0 and d.y != 0)
			if is_diag:
				var ax := cy * width + nx
				var ay := ny * width + cx
				if _cells[ax] == CellType.WATER or _cells[ax] == CellType.CLIFF or _reserved.has(ax):
					continue
				if _cells[ay] == CellType.WATER or _cells[ay] == CellType.CLIFF or _reserved.has(ay):
					continue
			var step_cost := 1.4142135 if is_diag else 1.0
			var tentative_g := cur_g + step_cost
			if tentative_g < g_score[ni]:
				came_from[ni] = cur_idx
				g_score[ni] = tentative_g
				var f := tentative_g + weight * _octile(Vector2i(nx, ny), goal)
				heap_f.append(f)
				heap_i.append(ni)
				_sift_up(heap_f, heap_i, heap_i.size() - 1)

	return empty


func _reconstruct_path(came_from: PackedInt32Array, goal_idx: int) -> Array[Vector2i]:
	var rev: Array[Vector2i] = []
	var cur := goal_idx
	while cur >= 0:
		rev.append(Vector2i(cur % width, int(cur / width)))
		cur = came_from[cur]
	rev.reverse()
	return rev


static func _octile(a: Vector2i, b: Vector2i) -> float:
	var dx := absf(float(a.x - b.x))
	var dy := absf(float(a.y - b.y))
	return (dx + dy) + (1.4142135 - 2.0) * minf(dx, dy)


static func _sift_up(hf: Array[float], hi: Array[int], idx: int) -> void:
	var i := idx
	while i > 0:
		var p := int((i - 1) / 2)
		if hf[i] < hf[p]:
			var tf := hf[i]; hf[i] = hf[p]; hf[p] = tf
			var ti := hi[i]; hi[i] = hi[p]; hi[p] = ti
			i = p
		else:
			break


static func _sift_down(hf: Array[float], hi: Array[int], idx: int) -> void:
	var n := hf.size()
	var i := idx
	while true:
		var l := i * 2 + 1
		var r := l + 1
		var s := i
		if l < n and hf[l] < hf[s]:
			s = l
		if r < n and hf[r] < hf[s]:
			s = r
		if s == i:
			break
		var tf := hf[i]; hf[i] = hf[s]; hf[s] = tf
		var ti := hi[i]; hi[i] = hi[s]; hi[s] = ti
		i = s
