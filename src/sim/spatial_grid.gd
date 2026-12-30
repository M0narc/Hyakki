class_name SpatialGrid
extends RefCounted
## Finds nearby units without checking every pair. Rebuild it after units
## move: a unit stays in the cell it was inserted in.

const CELL_SIZE := 32.0

var _cells: Dictionary[Vector2i, Array] = {}


## Forgets every unit.
func clear() -> void:
	_cells.clear()


## [param unit] can be any object with a [code]position[/code].
func insert(unit: Object, position: Vector2) -> void:
	var cell := _cell_at(position)
	if not _cells.has(cell):
		_cells[cell] = []
	_cells[cell].append(unit)


## Returns the units at [param radius] or closer.
func query(position: Vector2, radius: float) -> Array:
	var found := []
	var reach := Vector2(radius, radius)
	var from := _cell_at(position - reach)
	var to := _cell_at(position + reach)
	var radius_squared := radius * radius
	for x in range(from.x, to.x + 1):
		for y in range(from.y, to.y + 1):
			for unit in _cells.get(Vector2i(x, y), []):
				if position.distance_squared_to(unit.position) <= radius_squared:
					found.append(unit)
	return found


## Cell that contains a position.
func _cell_at(position: Vector2) -> Vector2i:
	return Vector2i((position / CELL_SIZE).floor())
