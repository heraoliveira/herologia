extends GutTest
## Testes de TerrainMap (VIS-002, VIS-003).

var terrain: TerrainMap


func before_each() -> void:
	# Mapa 8 × 6 com platô de nível 1 em x 5..7 e rampa de 2 células em x 3..4, y 2..3.
	terrain = TerrainMap.new(Vector2i(8, 6))
	for y: int in 6:
		for x: int in range(5, 8):
			terrain.set_level(Vector2i(x, y), 1)
	var ramp := TerrainMap.Ramp.new(0, 1, Vector2i(1, 0), 2.5, 2.0)
	terrain.add_ramp([Vector2i(3, 2), Vector2i(4, 2), Vector2i(3, 3), Vector2i(4, 3)] as Array[Vector2i], ramp)


# REGRA: VIS-003
func test_height_is_integer_outside_ramps() -> void:
	assert_eq(terrain.height_at(IsoMath.cell_to_screen(Vector2i(1, 1))), 0.0)
	assert_eq(terrain.height_at(IsoMath.cell_to_screen(Vector2i(6, 1))), 1.0)


# REGRA: VIS-003
func test_height_is_interpolated_along_ramp() -> void:
	var start := terrain.height_at(IsoMath.cell_to_screen(Vector2i(3, 2)) + Vector2(-15, 0))
	var middle := terrain.height_at(IsoMath.cell_to_screen(Vector2i(3, 2)) + Vector2(16, 0))
	var end := terrain.height_at(IsoMath.cell_to_screen(Vector2i(4, 2)) + Vector2(15, 0))
	assert_lt(start, 0.15)
	assert_almost_eq(middle, 0.5, 0.15)
	assert_gt(end, 0.85)
	assert_eq(terrain.level_at(IsoMath.cell_to_screen(Vector2i(4, 2)) + Vector2(15, 0)), 1)


# REGRA: CON-003
func test_buildable_excludes_ramps_stone_and_blocked() -> void:
	terrain.set_ground(Vector2i(0, 0), TerrainMap.Ground.STONE)
	terrain.set_blocked(Vector2i(1, 0))
	assert_false(terrain.is_buildable(Vector2i(0, 0)))
	assert_false(terrain.is_buildable(Vector2i(1, 0)))
	assert_false(terrain.is_buildable(Vector2i(3, 2)))
	assert_true(terrain.is_buildable(Vector2i(6, 4)))
	var grid := BuildGrid.new()
	terrain.apply_to_grid(grid)
	assert_eq(grid.get_elevation(Vector2i(6, 4)), 1)
	assert_eq(grid.check_cells([Vector2i(4, 4), Vector2i(5, 4)] as Array[Vector2i]), BuildGrid.PlacementError.UNEVEN_ELEVATION)


func test_cliffs_surround_plateau_except_through_ramp() -> void:
	var edges := terrain.cliff_edges()
	var plateau_west_edges := 0
	for edge: PackedVector2Array in edges:
		var mid := (edge[0] + edge[1]) * 0.5
		var cell_west := IsoMath.screen_to_cell(mid + Vector2(-4, -2))
		var cell_east := IsoMath.screen_to_cell(mid + Vector2(4, 2))
		if cell_west.x == 4 and cell_east.x == 5:
			plateau_west_edges += 1
		# nenhuma borda entre a rampa (x 4) e o platô (x 5) nas linhas da rampa
		if cell_west.x == 4 and cell_east.x == 5 and cell_east.y in [2, 3]:
			fail_test("penhasco entre a rampa e o platô em %s" % cell_east)
	# platô tem 6 linhas; 2 estão ligadas pela rampa
	assert_eq(plateau_west_edges, 4)


func test_ramp_sides_are_cliffs() -> void:
	var edges := terrain.cliff_edges()
	var north_side := IsoMath.cell_edge(Vector2i(3, 2), Vector2i(0, -1))
	var found := false
	for edge: PackedVector2Array in edges:
		if (edge[0].is_equal_approx(north_side[0]) and edge[1].is_equal_approx(north_side[1])) or (edge[0].is_equal_approx(north_side[1]) and edge[1].is_equal_approx(north_side[0])):
			found = true
	assert_true(found, "lateral norte da rampa deveria ser penhasco")
