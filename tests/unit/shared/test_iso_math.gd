extends GutTest
## Testes de IsoMath (src/shared/iso/iso_math.gd).


# REGRA: VIS-001
func test_origin_cell_is_centered_on_screen_origin() -> void:
	assert_eq(IsoMath.cell_to_screen(Vector2i.ZERO), Vector2.ZERO)


# REGRA: VIS-001
func test_cell_axes_follow_two_to_one_projection() -> void:
	assert_eq(IsoMath.cell_to_screen(Vector2i(1, 0)), Vector2(16, 8))
	assert_eq(IsoMath.cell_to_screen(Vector2i(0, 1)), Vector2(-16, 8))
	assert_eq(IsoMath.cell_to_screen(Vector2i(1, 1)), Vector2(0, 16))


# REGRA: VIS-001
func test_custom_tile_size_scales_projection() -> void:
	assert_eq(IsoMath.cell_to_screen(Vector2i(1, 0), Vector2i(64, 32)), Vector2(32, 16))


# REGRA: VIS-001
func test_round_trip_returns_same_cell() -> void:
	for x: int in range(-6, 7):
		for y: int in range(-6, 7):
			var cell := Vector2i(x, y)
			assert_eq(IsoMath.screen_to_cell(IsoMath.cell_to_screen(cell)), cell)


# REGRA: VIS-001
func test_points_inside_diamond_belong_to_cell() -> void:
	var cell := Vector2i(2, -3)
	var center := IsoMath.cell_to_screen(cell)
	# Logo antes dos quatro vértices do losango (meia largura 16, meia altura 8).
	for offset: Vector2 in [Vector2(15, 0), Vector2(-15, 0), Vector2(0, 7), Vector2(0, -7)]:
		assert_eq(IsoMath.screen_to_cell(center + offset), cell, "offset %s" % offset)


# REGRA: VIS-001
func test_points_past_vertices_belong_to_neighbors() -> void:
	var cell := Vector2i(2, -3)
	var center := IsoMath.cell_to_screen(cell)
	assert_eq(IsoMath.screen_to_cell(center + Vector2(17, 0)), cell + Vector2i(1, -1), "right")
	assert_eq(IsoMath.screen_to_cell(center + Vector2(-17, 0)), cell + Vector2i(-1, 1), "left")
	assert_eq(IsoMath.screen_to_cell(center + Vector2(0, 9)), cell + Vector2i(1, 1), "down")
	assert_eq(IsoMath.screen_to_cell(center + Vector2(0, -9)), cell + Vector2i(-1, -1), "up")


# REGRA: VIS-001
func test_continuous_position_of_cell_center_is_integer() -> void:
	assert_eq(IsoMath.screen_to_cell_continuous(IsoMath.cell_to_screen(Vector2i(4, 1))), Vector2(4, 1))


# REGRA: VIS-003
func test_elevation_moves_sprite_up_only() -> void:
	assert_eq(IsoMath.elevation_offset(0), Vector2.ZERO)
	assert_eq(IsoMath.elevation_offset(2), Vector2(0, -32))
	assert_eq(IsoMath.elevation_offset(-1), Vector2(0, 16))


# REGRA: MOV-001
func test_ground_direction_keeps_ground_speed() -> void:
	assert_eq(IsoMath.ground_direction_to_screen(Vector2.ZERO), Vector2.ZERO)
	assert_almost_eq(IsoMath.ground_direction_to_screen(Vector2(1, 0)), Vector2(1, 0), Vector2(0.0001, 0.0001))
	assert_almost_eq(IsoMath.ground_direction_to_screen(Vector2(0, -1)), Vector2(0, -0.5), Vector2(0.0001, 0.0001))
	# A diagonal da entrada segue o eixo da célula: mesmo ângulo de cell_to_screen(0, -1).
	var diagonal := IsoMath.ground_direction_to_screen(Vector2(1, -1))
	assert_almost_eq(diagonal.angle(), IsoMath.cell_to_screen(Vector2i(0, -1)).angle(), 0.0001)
	# Comprimento no chão (desfazendo o achatamento) é sempre 1.
	for input: Vector2 in [Vector2(1, 1), Vector2(-1, 0.3), Vector2(0, 2)]:
		var screen := IsoMath.ground_direction_to_screen(input)
		assert_almost_eq(Vector2(screen.x, screen.y * 2.0).length(), 1.0, 0.0001)


func test_cell_edges_are_shared_by_neighbors() -> void:
	var cell := Vector2i(3, 5)
	for direction: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var mine := IsoMath.cell_edge(cell, direction)
		var theirs := IsoMath.cell_edge(cell + direction, -direction)
		assert_true(mine[0].is_equal_approx(theirs[1]) and mine[1].is_equal_approx(theirs[0]), str(direction))


func test_rect_polygon_contains_inner_cell_centers() -> void:
	var polygon := IsoMath.cells_rect_polygon(Vector2i(2, 2), Vector2i(2, 3))
	for cell: Vector2i in BuildGrid.footprint_cells(Vector2i(2, 2), Vector2i(2, 3), 0):
		assert_true(Geometry2D.is_point_in_polygon(IsoMath.cell_to_screen(cell), polygon), str(cell))
	assert_false(Geometry2D.is_point_in_polygon(IsoMath.cell_to_screen(Vector2i(4, 2)), polygon))
