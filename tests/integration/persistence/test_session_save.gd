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
