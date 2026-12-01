extends GutTest
## Testes de BuildGrid (CON-001 a CON-004).

var grid: BuildGrid


func before_each() -> void:
	grid = BuildGrid.new()
	for y: int in range(0, 6):
		for x: int in range(0, 6):
			grid.set_terrain_cell(Vector2i(x, y), true, 0)


func _cells(origin: Vector2i, size: Vector2i, rotation: int = 0) -> Array[Vector2i]:
	return BuildGrid.footprint_cells(origin, size, rotation)


# REGRA: CON-004
func test_rotation_swaps_footprint_sides() -> void:
	assert_eq(BuildGrid.rotated_size(Vector2i(2, 3), 0), Vector2i(2, 3))
	assert_eq(BuildGrid.rotated_size(Vector2i(2, 3), 1), Vector2i(3, 2))
	assert_eq(BuildGrid.rotated_size(Vector2i(2, 3), 2), Vector2i(2, 3))
	assert_eq(BuildGrid.rotated_size(Vector2i(2, 3), -1), Vector2i(3, 2))
	assert_eq(_cells(Vector2i(1, 1), Vector2i(2, 3), 1).size(), 6)
	assert_has(_cells(Vector2i(1, 1), Vector2i(2, 3), 1), Vector2i(3, 2))
	assert_does_not_have(_cells(Vector2i(1, 1), Vector2i(2, 3), 1), Vector2i(1, 3))


# REGRA: CON-001
func test_occupied_cells_reject_new_structure() -> void:
	assert_eq(grid.occupy(_cells(Vector2i(0, 0), Vector2i(2, 2)), "a"), BuildGrid.PlacementError.NONE)
	assert_eq(grid.check_cells(_cells(Vector2i(1, 1), Vector2i(2, 2))), BuildGrid.PlacementError.OCCUPIED)
	assert_eq(grid.check_cells(_cells(Vector2i(2, 0), Vector2i(2, 2))), BuildGrid.PlacementError.NONE)


# REGRA: CON-002
func test_out_of_bounds_is_reported() -> void:
	assert_eq(grid.check_cells(_cells(Vector2i(5, 5), Vector2i(2, 1))), BuildGrid.PlacementError.OUT_OF_BOUNDS)
	assert_eq(grid.check_cells([] as Array[Vector2i]), BuildGrid.PlacementError.OUT_OF_BOUNDS)


# REGRA: CON-002
func test_blocked_terrain_is_reported() -> void:
	grid.set_terrain_cell(Vector2i(3, 3), false, 0)
	assert_eq(grid.check_cells(_cells(Vector2i(3, 3), Vector2i(1, 1))), BuildGrid.PlacementError.TERRAIN_BLOCKED)


# REGRA: CON-002
func test_uneven_elevation_is_reported() -> void:
	grid.set_terrain_cell(Vector2i(1, 0), true, 1)
	assert_eq(grid.check_cells(_cells(Vector2i(0, 0), Vector2i(2, 1))), BuildGrid.PlacementError.UNEVEN_ELEVATION)


# REGRA: GER-005
func test_failed_occupy_changes_nothing() -> void:
	grid.occupy(_cells(Vector2i(1, 1), Vector2i(1, 1)), "a")
	assert_eq(grid.occupy(_cells(Vector2i(0, 0), Vector2i(3, 3)), "b"), BuildGrid.PlacementError.OCCUPIED)
	assert_false(grid.is_occupied(Vector2i(0, 0)))
	assert_eq(grid.get_occupant(Vector2i(1, 1)), "a")


func test_release_frees_only_that_occupant() -> void:
	grid.occupy(_cells(Vector2i(0, 0), Vector2i(1, 1)), "a")
	grid.occupy(_cells(Vector2i(2, 2), Vector2i(1, 1)), "b")
	assert_true(grid.release("a"))
	assert_false(grid.is_occupied(Vector2i(0, 0)))
	assert_true(grid.is_occupied(Vector2i(2, 2)))
	assert_false(grid.release("a"))


func test_same_occupant_cannot_occupy_twice() -> void:
	grid.occupy(_cells(Vector2i(0, 0), Vector2i(1, 1)), "a")
	assert_eq(grid.occupy(_cells(Vector2i(3, 3), Vector2i(1, 1)), "a"), BuildGrid.PlacementError.OCCUPIED)
