class_name SpatialGrid
extends RefCounted

const CELL: float = 4.0
# Read-only fallback; never returned as a caller's candidate array.
const EMPTY_BUCKET: Array = []
var cells: Dictionary = {}

func rebuild(entities: Array) -> void:
	cells.clear()
	for entity: SwarmEnemy in entities:
		if not entity.active:
			continue
		var pos := entity.position
		var key := Vector2i(floori(pos.x / CELL), floori(pos.z / CELL))
		if not cells.has(key):
			cells[key] = []
		cells[key].append(entity)

func query(point: Vector3, radius: float) -> Array:
	var result: Array = []
	var radius_squared: float = radius * radius
	var low := Vector2i(floori((point.x - radius) / CELL), floori((point.z - radius) / CELL))
	var high := Vector2i(floori((point.x + radius) / CELL), floori((point.z + radius) / CELL))
	for x in range(low.x, high.x + 1):
		for z in range(low.y, high.y + 1):
			for entity: SwarmEnemy in cells.get(Vector2i(x, z), EMPTY_BUCKET):
				if entity.active and entity.position.distance_squared_to(point) <= radius_squared:
					result.append(entity)
	return result

func nearest(point: Vector3, radius: float, excluded: Array = []) -> Node3D:
	# Visit cells in query order to preserve deterministic equal-distance ties.
	# No candidate array or repeated distance calculation on this hot path.
	var found: Node3D
	var best: float = radius * radius
	var filter := not excluded.is_empty()
	var low := Vector2i(floori((point.x - radius) / CELL), floori((point.z - radius) / CELL))
	var high := Vector2i(floori((point.x + radius) / CELL), floori((point.z + radius) / CELL))
	for x in range(low.x, high.x + 1):
		for z in range(low.y, high.y + 1):
			var bucket: Variant = cells.get(Vector2i(x, z))
			if bucket == null:
				continue
			for entity: SwarmEnemy in bucket:
				if not entity.active:
					continue
				var distance: float = entity.position.distance_squared_to(point)
				# Chain exclusion is only relevant to a new contender.
				if distance < best and (not filter or not excluded.has(entity.index)):
					best = distance
					found = entity
					if best == 0.0:
						return found
	return found

func relocate(entity: Node3D, previous: Vector3) -> void:
	var old_key := Vector2i(floori(previous.x / CELL), floori(previous.z / CELL))
	var new_key := Vector2i(floori(entity.position.x / CELL), floori(entity.position.z / CELL))
	if old_key == new_key:
		return
	if cells.has(old_key):
		cells[old_key].erase(entity)
		if cells[old_key].is_empty():
			cells.erase(old_key)
	var bucket: Array = cells.get(new_key, [])
	var index: int = 0
	while index < bucket.size() and bucket[index].index < entity.index:
		index += 1
	bucket.insert(index, entity)
	cells[new_key] = bucket
