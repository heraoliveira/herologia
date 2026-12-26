extends GutTest
## Testes de BaseState: posicionamento, sinais e save.

var registry: DefinitionRegistry
var base: BaseState


func before_each() -> void:
	registry = DefinitionRegistry.new()
	var hut := BuildingDefinition.new()
	hut.id = &"building.test_hut"
	hut.name_key = "test.hut"
	hut.footprint = Vector2i(2, 3)
	hut.art_name = "test_hut"
	registry.register(hut, "teste")
	base = BaseState.new(registry)
	for y: int in range(0, 8):
		for x: int in range(0, 8):
			base.grid.set_terrain_cell(Vector2i(x, y), true, 0)


# REGRA: GER-002
func test_instances_of_one_definition_evolve_independently() -> void:
	var definition := base.get_definition(&"building.test_hut")
	var first := base.place(&"building.test_hut", Vector2i(0, 0), 0).instance
	var second := base.place(&"building.test_hut", Vector2i(4, 0), 1).instance
	assert_ne(first.id, second.id)
	assert_eq(first.rotation, 0)
	assert_eq(second.rotation, 1)
	assert_eq(base.grid.get_occupied_cells(first.id).size(), 6)
	base.remove(first.id)
	assert_not_null(base.get_building(second.id))
	assert_eq(base.grid.get_occupied_cells(second.id).size(), 6)
	# A definição não muda com o que acontece às instâncias.
	assert_eq(definition.footprint, Vector2i(2, 3))


# REGRA: CON-001
func test_place_creates_instance_and_occupies_cells() -> void:
	watch_signals(base)
	var result := base.place(&"building.test_hut", Vector2i(1, 1), 0)
	assert_eq(result.error, BuildGrid.PlacementError.NONE)
	assert_true(InstanceId.is_valid(result.instance.id))
	assert_eq(base.grid.get_occupant(Vector2i(2, 3)), result.instance.id)
	assert_signal_emitted(base, "building_added")


# REGRA: CON-002
func test_refused_place_creates_nothing() -> void:
	base.place(&"building.test_hut", Vector2i(1, 1), 0)
	watch_signals(base)
	var result := base.place(&"building.test_hut", Vector2i(2, 2), 1)
	assert_eq(result.error, BuildGrid.PlacementError.OCCUPIED)
	assert_null(result.instance)
	assert_eq(base.get_buildings().size(), 1)
	assert_signal_not_emitted(base, "building_added")


func test_unknown_definition_is_refused() -> void:
	assert_eq(base.place(&"building.nothing", Vector2i(0, 0), 0).error, BuildGrid.PlacementError.OUT_OF_BOUNDS)


func test_remove_frees_cells() -> void:
	var instance := base.place(&"building.test_hut", Vector2i(1, 1), 0).instance
	assert_true(base.remove(instance.id))
	assert_false(base.grid.is_occupied(Vector2i(1, 1)))
	assert_eq(base.get_buildings().size(), 0)


# REGRA: PER-001
func test_save_round_trip_through_json() -> void:
	var placed := base.place(&"building.test_hut", Vector2i(1, 1), 1).instance
	base.place(&"building.test_hut", Vector2i(5, 0), 0)
	var data: Dictionary = JSON.parse_string(JSON.stringify(base.to_save_data()))
	var other := BaseState.new(registry)
	other.grid = base.grid.duplicate_terrain()
	assert_eq(other.load_save_data(data), OK)
	assert_eq(other.get_buildings().size(), 2)
	assert_eq(other.get_building(placed.id).rotation, 1)
	assert_eq(other.grid.get_occupant(Vector2i(3, 2)), placed.id)


# REGRA: PER-004
func test_invalid_save_is_rejected_without_change() -> void:
	var kept := base.place(&"building.test_hut", Vector2i(1, 1), 0).instance
	var overlapping := {"buildings": [
		{"id": InstanceId.generate(), "definition_id": "building.test_hut", "origin": [0, 0], "rotation": 0},
		{"id": InstanceId.generate(), "definition_id": "building.test_hut", "origin": [1, 1], "rotation": 0},
	]}
	assert_eq(base.load_save_data(overlapping), ERR_INVALID_DATA)
	assert_eq(base.load_save_data({"buildings": [{"id": "curto", "definition_id": "building.test_hut", "origin": [0, 0], "rotation": 0}]}), ERR_INVALID_DATA)
	assert_eq(base.load_save_data({"buildings": [{"id": InstanceId.generate(), "definition_id": "building.nothing", "origin": [0, 0], "rotation": 0}]}), ERR_INVALID_DATA)
	assert_eq(base.get_buildings().size(), 1)
	assert_eq(base.grid.get_occupant(Vector2i(1, 1)), kept.id)


# REGRA: CON-002
# A área com alguém em cima ou com itens no chão é recusada pelo domínio, com o motivo.
func test_obstruction_refuses_with_its_reason() -> void:
	base.obstruction = func(cell: Vector2i) -> BuildGrid.PlacementError:
		if cell == Vector2i(3, 3):
			return BuildGrid.PlacementError.ACTOR_IN_THE_WAY
		if cell == Vector2i(6, 6):
			return BuildGrid.PlacementError.ITEMS_ON_GROUND
		return BuildGrid.PlacementError.NONE
	assert_eq(base.check_placement(&"building.test_hut", Vector2i(2, 2), 0), BuildGrid.PlacementError.ACTOR_IN_THE_WAY)
	assert_eq(base.place(&"building.test_hut", Vector2i(5, 5), 0).error, BuildGrid.PlacementError.ITEMS_ON_GROUND)
	assert_eq(base.get_buildings().size(), 0)
	assert_eq(base.place(&"building.test_hut", Vector2i(0, 5), 0).error, BuildGrid.PlacementError.NONE)
