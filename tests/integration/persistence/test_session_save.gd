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
	for y: int in range(0, 10):
		for x: int in range(0, 10):
			session.base.grid.set_terrain_cell(Vector2i(x, y), true, 0)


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


func _registry() -> DefinitionRegistry:
	var registry := DefinitionRegistry.new()
	registry.load_directory(DataRegistryPaths.DATA_ROOT)
	return registry


# REGRA: PER-005
func test_clock_and_base_survive_save_and_load() -> void:
	session.clock.advance(123.0)
	var hut: BuildingInstance = session.base.place(&"building.small_hut", Vector2i(2, 2), 1).instance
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
	session.base.place(&"building.wooden_crate", Vector2i(0, 0), 0)
	var modules: Dictionary = session.collect_save_data()
	modules["base"] = {"buildings": "isto não é uma lista"}
	session.clock.advance(50.0)
	assert_eq(session.apply_save_data(modules), ERR_INVALID_DATA)
	assert_almost_eq(session.clock.elapsed_seconds, before + 50.0, 0.001)
	assert_eq(session.base.get_buildings().size(), 1)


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
# Tirar um baú com itens não perde nada: o conteúdo cai num monte na célula dele.
func test_removing_a_chest_drops_its_contents_on_the_ground() -> void:
	var chest: BuildingInstance = session.base.place(&"building.chest", Vector2i(4, 4), 0).instance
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
