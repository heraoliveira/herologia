extends GutTest
## Save e load da sessão inteira (PER-001 a PER-005).

const SessionScript := preload("res://src/core/session/game_session.gd")

var session: Node
var root: String


func before_each() -> void:
	root = "user://test_saves/%s" % InstanceId.generate()
	session = add_child_autofree(SessionScript.new())
	session.save_store.root_dir = root
	session.start_new_game(_registry())


func after_each() -> void:
	_remove_tree(ProjectSettings.globalize_path(root))


func _remove_tree(path: String) -> void:
	var dir := DirAccess.open(path)
	if dir == null:
		return
	for file_name: String in dir.get_files():
		DirAccess.remove_absolute(path.path_join(file_name))
	for subdir: String in dir.get_directories():
		_remove_tree(path.path_join(subdir))
	DirAccess.remove_absolute(path)


func _write_raw(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


## Primeira origem da região onde a estrutura cabe (a região real tem recursos e objetos).
func _free_origin(definition_id: StringName, rotation: int = 0) -> Vector2i:
	var size: Vector2i = session.get_region_definition().size
	for y: int in size.y:
		for x: int in size.x:
			if session.base.check_placement(definition_id, Vector2i(x, y), rotation) == BuildGrid.PlacementError.NONE:
				return Vector2i(x, y)
	return Vector2i(-1, -1)


func _registry() -> DefinitionRegistry:
	var registry := DefinitionRegistry.new()
	registry.load_directory(DataRegistryPaths.DATA_ROOT)
	return registry


# REGRA: PER-005
func test_clock_and_base_survive_save_and_load() -> void:
	session.clock.advance(123.0)
	var hut: BuildingInstance = session.base.place(&"building.small_hut", _free_origin(&"building.small_hut", 1), 1).instance
	assert_eq(session.save_game("teste"), OK)

	session.clock.advance(500.0)
	session.base.remove(hut.id)
	assert_eq(session.load_game("teste"), OK)

	assert_almost_eq(session.clock.elapsed_seconds, session.clock.settings.start_time_of_day * session.clock.settings.day_length_seconds + 123.0, 0.001)
	assert_not_null(session.base.get_building(hut.id))
	assert_eq(session.base.get_building(hut.id).rotation, 1)


# REGRA: PER-004
func test_invalid_module_aborts_whole_load() -> void:
	session.clock.advance(10.0)
	session.save_game("teste")
	var before: float = session.clock.elapsed_seconds
	var buildings_before: int = session.base.get_buildings().size()
	session.base.place(&"building.wooden_crate", Vector2i(0, 0), 0)
	var modules: Dictionary = session.collect_save_data()
	modules["base"] = {"buildings": "isto não é uma lista"}
	session.clock.advance(50.0)
	assert_eq(session.apply_save_data(modules), ERR_INVALID_DATA)
	assert_almost_eq(session.clock.elapsed_seconds, before + 50.0, 0.001)
	assert_eq(session.base.get_buildings().size(), buildings_before + 1)


# REGRA: PER-004
func test_main_save_failing_module_validation_falls_back_to_backup_and_warns() -> void:
	session.clock.advance(10.0)
	session.save_game("teste")
	session.clock.advance(10.0)
	session.save_game("teste")
	# Principal com JSON válido, mas um módulo inválido: a leitura passa, a validação não.
	var modules: Dictionary = session.collect_save_data()
	modules["base"] = {"buildings": "quebrado"}
	_write_raw(session.save_store.get_save_path("teste"), JSON.stringify({"format_version": SaveStore.FORMAT_VERSION, "modules": modules}))
	var loads: Array[bool] = []
	var on_loaded := func(_slot: String, from_backup: bool) -> void: loads.append(from_backup)
	EventBus.game_loaded.connect(on_loaded)
	session.clock.advance(99.0)
	assert_eq(session.load_game("teste"), OK)
	EventBus.game_loaded.disconnect(on_loaded)
	assert_eq(loads, [true] as Array[bool])
	var start: float = session.clock.settings.start_time_of_day * session.clock.settings.day_length_seconds
	assert_almost_eq(session.clock.elapsed_seconds, start + 10.0, 0.001)


# REGRA: PER-002
func test_newer_main_save_never_falls_back_to_backup() -> void:
	session.save_game("teste")
	session.save_game("teste")
	_write_raw(session.save_store.get_save_path("teste"), JSON.stringify({"format_version": SaveStore.FORMAT_VERSION + 1, "modules": {}}))
	var before: float = session.clock.elapsed_seconds
	session.clock.advance(5.0)
	assert_eq(session.load_game("teste"), ERR_INVALID_DATA)
	assert_almost_eq(session.clock.elapsed_seconds, before + 5.0, 0.001)


func test_missing_module_aborts_load() -> void:
	assert_eq(session.apply_save_data({"clock": session.clock.to_save_data()}), ERR_INVALID_DATA)


func test_extra_scene_saveable_is_included() -> void:
	var marker := SaveableMarker.new()
	marker.value = 7
	session.register_saveable("marker", marker)
	session.save_game("teste")
	marker.value = 0
	assert_eq(session.load_game("teste"), OK)
	assert_eq(marker.value, 7)


# REGRA: INV-009
# REGRA: CON-006
# Tirar um baú com itens não perde nada: o conteúdo cai num monte na célula dele, e a parte de
# demolição do custo volta ao inventário.
func test_removing_a_chest_drops_its_contents_on_the_ground() -> void:
	var chest := ConstructionHelper.build(session.base, session.registry, &"building.chest", Vector2i(4, 4))
	var wood_before: int = session.inventory.count_of(&"item.wood")
	chest.storage.add(ItemStack.new(&"item.wood", 12))
	chest.storage.add(ItemStack.create(session.registry.get_definition(&"item.stone_pickaxe") as ItemDefinition, 1)[0])
	assert_true(session.remove_building(chest.id))
	assert_null(session.base.get_building(chest.id))
	var pile_id: String = session.world_items.find_pile_at(session.region.region.id, Vector2i(4, 4))
	assert_false(pile_id.is_empty())
	var total := 0
	for stack: ItemStack in session.world_items.get_stacks(pile_id):
		total += stack.count
	assert_eq(total, 13)
	assert_eq(session.inventory.count_of(&"item.wood") - wood_before, 4, "metade dos 8 de madeira")


class SaveableMarker:
	extends RefCounted
	var value: int = 0

	func to_save_data() -> Dictionary:
		return {"value": value}

	func validate_save_data(data: Dictionary) -> Error:
		return OK if SaveCodec.is_integer(data.get("value")) else ERR_INVALID_DATA

	func load_save_data(data: Dictionary) -> Error:
		value = int(data["value"])
		return OK


# REGRA: MUN-009
func test_session_builds_the_region_without_a_scene() -> void:
	var region: RegionDefinition = session.get_region_definition()
	assert_not_null(session.terrain)
	assert_eq(session.base.grid.check_cells([region.player_start] as Array[Vector2i]), BuildGrid.PlacementError.NONE)
	assert_eq(session.base.get_buildings().size(), region.buildings.size())
	for placed: RegionBuilding in region.buildings:
		assert_ne(session.base.grid.get_occupant(placed.origin), "", "estrutura inicial em %s" % placed.origin)
	for placement: RegionResource in region.resources:
		assert_ne(session.base.grid.check_cells([placement.cell] as Array[Vector2i]), BuildGrid.PlacementError.NONE, "recurso bloqueia %s" % placement.cell)


# REGRA: COL-001
# REGRA: PER-005
# Carregar um save de antes não deixa a coleta presa esperando o intervalo da partida descartada.
func test_gathering_works_right_after_loading_an_earlier_save() -> void:
	var placement: RegionResource = session.get_region_definition().resources[0]
	assert_eq(session.save_game("teste"), OK)
	session.clock.skip_hours(10.0)
	var first: GatheringService.Result = session.gathering.act(placement.placement_id)
	assert_true(first.status in [GatheringService.Status.PROGRESS, GatheringService.Status.COMPLETED], "primeira ação acontece")
	assert_eq(session.load_game("teste"), OK)
	session.clock.advance(0.1)
	var after_load: GatheringService.Result = session.gathering.act(placement.placement_id)
	assert_true(after_load.status in [GatheringService.Status.PROGRESS, GatheringService.Status.COMPLETED], "ação logo depois de carregar")


# REGRA: CON-002
# A sessão liga os montes no chão à construção: nada fica escondido embaixo de uma estrutura.
func test_session_refuses_building_over_items_on_the_ground() -> void:
	var origin := _free_origin(&"building.wooden_crate")
	session.world_items.drop(session.region.region.id, origin, [ItemStack.new(&"item.wood", 2)] as Array[ItemStack])
	assert_eq(session.base.place(&"building.wooden_crate", origin, 0).error, BuildGrid.PlacementError.ITEMS_ON_GROUND)
	session.register_actor("teste", func() -> Vector2i: return origin + Vector2i(1, 0))
	assert_eq(session.base.check_placement(&"building.wooden_crate", origin + Vector2i(1, 0), 0), BuildGrid.PlacementError.ACTOR_IN_THE_WAY)
	session.unregister_actor("teste")


# REGRA: PER-006
# O que o inventário não consegue mais guardar ao carregar vai para o chão, na célula do jogador.
func test_load_overflow_falls_on_the_ground_at_the_player() -> void:
	var modules: Dictionary = JSON.parse_string(JSON.stringify(session.collect_save_data()))
	var slots: Array = modules["inventory"]["slots"]
	for index: int in slots.size():
		if slots[index] == null:
			slots[index] = {"item_id": "item.stone", "count": 99}
	slots.append({"item_id": "item.wood", "count": 4})
	var cell: Vector2i = session.get_region_definition().player_start + Vector2i(1, 1)
	modules["player"] = {"position": SaveCodec.vector2_to_data(IsoMath.cell_to_screen(cell))}
	assert_eq(session.apply_save_data(modules), OK)
	var pile_id: String = session.world_items.find_pile_at(session.region.region.id, cell)
	assert_false(pile_id.is_empty())
	assert_eq(session.world_items.get_stacks(pile_id)[0].item_id, &"item.wood")


# REGRA: GER-003
# O mesmo item com estado em dois lugares (inventário e chão) é recusado.
func test_duplicated_item_instance_across_modules_is_refused() -> void:
	var modules: Dictionary = JSON.parse_string(JSON.stringify(session.collect_save_data()))
	var pick: Dictionary = (modules["inventory"]["slots"] as Array).filter(func(slot: Variant) -> bool: return slot is Dictionary and slot.has("instance_id"))[0]
	modules["world_items"]["piles"] = [{"id": InstanceId.generate(), "region_id": "region.prototype", "cell": [1, 1], "stacks": [pick]}]
	assert_eq(session.apply_save_data(modules), ERR_INVALID_DATA)
