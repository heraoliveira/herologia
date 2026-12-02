extends GutTest
## A malha de navegação respeita estruturas e penhascos e liga níveis só pela rampa (TRB-004).

var terrain: TerrainMap


func before_each() -> void:
	terrain = TerrainMap.new(Vector2i(12, 10))
	for y: int in 10:
		for x: int in range(8, 12):
			terrain.set_level(Vector2i(x, y), 1)
	terrain.add_ramp([Vector2i(6, 4), Vector2i(7, 4)] as Array[Vector2i], TerrainMap.Ramp.new(0, 1, Vector2i(1, 0), 5.5, 2.0))


func test_open_ground_is_navigable() -> void:
	var navigation := NavigationBuilder.build(terrain, [] as Array[PackedVector2Array], 2.0)
	assert_gt(navigation.get_polygon_count(), 0)
	assert_true(NavigationBuilder.is_point_navigable(navigation, IsoMath.cell_to_screen(Vector2i(2, 2))))
	assert_true(NavigationBuilder.is_point_navigable(navigation, IsoMath.cell_to_screen(Vector2i(10, 2))))


# REGRA: TRB-004
func test_structure_footprint_is_removed_from_navigation() -> void:
	var hut := IsoMath.cells_rect_polygon(Vector2i(2, 2), Vector2i(2, 2))
	var navigation := NavigationBuilder.build(terrain, [hut] as Array[PackedVector2Array], 2.0)
	assert_false(NavigationBuilder.is_point_navigable(navigation, IsoMath.cell_to_screen(Vector2i(2, 2)) + Vector2(0, 8)))
	assert_true(NavigationBuilder.is_point_navigable(navigation, IsoMath.cell_to_screen(Vector2i(5, 5))))


func test_levels_connect_only_through_ramp() -> void:
	var navigation := NavigationBuilder.build(terrain, [] as Array[PackedVector2Array], 2.0)
	var map := NavigationServer2D.map_create()
	NavigationServer2D.map_set_active(map, true)
	var region := NavigationServer2D.region_create()
	NavigationServer2D.region_set_map(region, map)
	NavigationServer2D.map_set_cell_size(map, navigation.cell_size)
	NavigationServer2D.region_set_navigation_polygon(region, navigation)
	var from := IsoMath.cell_to_screen(Vector2i(2, 8))
	var to := IsoMath.cell_to_screen(Vector2i(10, 8))
	# O mapa sincroniza nos quadros de física; a região entra na segunda sincronização.
	var path := PackedVector2Array()
	for attempt: int in 20:
		await wait_physics_frames(1)
		path = NavigationServer2D.map_get_path(map, from, to, true)
		if not path.is_empty():
			break
	assert_gt(path.size(), 2, "precisa existir caminho com desvio")
	var passed_ramp := false
	for point: Vector2 in path:
		if terrain.is_ramp(IsoMath.screen_to_cell(point)):
			passed_ramp = true
	assert_true(passed_ramp, "o caminho deveria passar pela rampa")
	NavigationServer2D.free_rid(region)
	NavigationServer2D.free_rid(map)
