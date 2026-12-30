extends TestCase


## Something with a position to put in the grid.
func _unit(p: Vector2) -> Node2D:
	var n := Node2D.new()
	n.position = p
	return n


## A search leaves out what is beyond the radius.
func test_finds_only_units_in_radius() -> void:
	var g := SpatialGrid.new()
	var a := _unit(Vector2(10, 0))
	var b := _unit(Vector2(31, 0))
	g.insert(a, a.position)
	g.insert(b, b.position)
	eq(g.query(Vector2.ZERO, 30.0), [a])
	a.free()
	b.free()


## A search works on both sides of the origin.
func test_works_across_negative_cells() -> void:
	var g := SpatialGrid.new()
	var a := _unit(Vector2(-5, -5))
	g.insert(a, a.position)
	eq(g.query(Vector2(5, 5), 20.0), [a])
	a.free()


## Nothing is found after clearing the grid.
func test_clear_empties() -> void:
	var g := SpatialGrid.new()
	var a := _unit(Vector2.ZERO)
	g.insert(a, a.position)
	g.clear()
	eq(g.query(Vector2.ZERO, 50.0), [])
	a.free()
