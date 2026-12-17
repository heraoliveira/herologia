extends GutTest
## Saves de exemplo de cada versão de formato continuam carregando (PER-002), e as migrações
## (1 → 2 → 3) preservam o que existia e dão começo válido aos módulos novos.

const FIXTURES := "res://tests/fixtures/saves"
const SessionScript := preload("res://src/core/session/game_session.gd")

var session: Node
var registry: DefinitionRegistry


func before_each() -> void:
	registry = DefinitionRegistry.new()
	registry.load_directory(DataRegistryPaths.DATA_ROOT)
	session = add_child_autofree(SessionScript.new())
	session.start_new_game(registry)


func _fixture(version: int) -> String:
	return "%s/format_v%d/save.json" % [FIXTURES, version]


func _player() -> PlayerCharacter:
	var player := PlayerCharacter.new()
	player.region_id = &"region.prototype"
	return autofree(player)


# REGRA: PER-002
func test_every_format_version_has_a_fixture() -> void:
	for version: int in range(1, SaveStore.FORMAT_VERSION + 1):
		assert_true(FileAccess.file_exists(_fixture(version)), "falta o save de exemplo da versão %d" % version)


# REGRA: PER-002
func test_format_1_save_loads_into_the_current_format() -> void:
	var result: SaveStore.ReadResult = session.save_store.read_file(_fixture(1))
	assert_eq(result.error, OK, result.message)
	assert_eq(result.format_version, SaveStore.FORMAT_VERSION)
	assert_eq(session.apply_save_data(result.modules), OK)
	# O que existia continua igual.
	assert_eq(session.base.get_buildings().size(), 3)
	assert_almost_eq(session.clock.elapsed_seconds, 2016.5, 0.001)
	assert_almost_eq(session.clock.processed_seconds, 2016.5, 0.001)
	assert_eq(result.modules["player"]["position"], [-32.0, 176.0])
	assert_eq(int(result.modules["player"]["facing"]), 4)
	assert_false(result.modules.has("companion"), "a criatura de cena virou criatura vinculada (formato 3)")
	assert_eq(session.creatures.get_team().size(), 1)
	assert_eq(_player().validate_save_data(result.modules["player"]), OK)
	# Os módulos novos começam como uma partida nova.
	var settings := registry.get_definition(&"config.character") as CharacterSettings
	assert_eq(session.character.get_invested(&"strength"), settings.attribute_base)
	assert_eq(session.character.get_resource(CharacterStats.Pool.LIFE), session.character.get_stat(&"life_max"))
	assert_eq(session.inventory.count_of(&"item.stone_pickaxe"), 1)
	assert_eq(session.inventory.count_of(&"item.leather_cap"), 1)
	assert_null(session.equipment.get_item(Equipment.Slot.HEAD))
	assert_eq(session.world_items.get_pile_ids(&"region.prototype").size(), 0)
	assert_true(session.region.is_available(&"stone_a"))


# REGRA: PER-002
func test_migration_is_deterministic_and_does_not_touch_the_input() -> void:
	var text := FileAccess.get_file_as_string(_fixture(1))
	var document: Dictionary = JSON.parse_string(text)
	var first := SaveMigrations.v1_to_v2(document, registry)
	var second := SaveMigrations.v1_to_v2(JSON.parse_string(text), registry)
	assert_eq(JSON.stringify(first), JSON.stringify(second))
	assert_eq(JSON.stringify(document), JSON.stringify(JSON.parse_string(text)), "a entrada não muda")


# REGRA: PER-002
func test_migration_2_to_3_is_deterministic_and_keeps_everything() -> void:
	var text := FileAccess.get_file_as_string(_fixture(2))
	var document: Dictionary = JSON.parse_string(text)
	var first := SaveMigrations.v2_to_v3(document, registry)
	assert_eq(JSON.stringify(first), JSON.stringify(SaveMigrations.v2_to_v3(JSON.parse_string(text), registry)))
	assert_eq(JSON.stringify(document), JSON.stringify(JSON.parse_string(text)), "a entrada não muda")
	for key: String in document["modules"]:
		if key != "companion":
			assert_eq(JSON.stringify(first["modules"][key]), JSON.stringify(document["modules"][key]), "módulo %s intacto" % key)
	for key: String in [CreatureRoster.SAVE_KEY, FaunaState.SAVE_KEY, QuestLog.SAVE_KEY]:
		assert_true(first["modules"].has(key), key)


# REGRA: PER-002
func test_format_2_save_loads_with_everything() -> void:
	var result: SaveStore.ReadResult = session.save_store.read_file(_fixture(2))
	assert_eq(result.error, OK, result.message)
	assert_eq(session.apply_save_data(result.modules), OK)
	assert_eq(session.character.get_invested(&"strength"), 6)
	assert_eq(session.character.unspent_points, 1)
	assert_true(session.character.has_effect("bencao"))
	assert_eq(session.inventory.get_slot(0).durability, 70)
	assert_eq(session.inventory.count_of(&"item.stone"), 12)
	assert_eq(session.equipment.get_item(Equipment.Slot.HEAD).item_id, &"item.leather_cap")
	assert_almost_eq(session.character.get_stat(&"life_max"), 130.0 + 5.0, 0.001, "o gorro equipado vale ao carregar")
	assert_eq(session.world_items.get_pile_ids(&"region.prototype").size(), 1)
	assert_false(session.region.is_available(&"stone_a"))
	assert_eq(session.region.get_progress(&"branches_b"), 1)
	assert_eq(_player().validate_save_data(result.modules["player"]), OK)


# REGRA: PER-004
func test_invalid_format_2_save_changes_nothing() -> void:
	var before := JSON.stringify(session.collect_save_data())
	var document: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(_fixture(2)))
	document["modules"]["inventory"]["slots"][1]["count"] = 0
	assert_eq(session.apply_save_data(document["modules"]), ERR_INVALID_DATA)
	assert_eq(JSON.stringify(session.collect_save_data()), before)


# REGRA: PER-002
func test_player_from_another_region_is_refused() -> void:
	var module := {"version": 2, "region_id": "region.outra", "position": [0.0, 0.0], "facing": 0}
	assert_eq(_player().validate_save_data(module), ERR_INVALID_DATA)


# REGRA: PER-002
# REGRA: CON-005
# REGRA: CRI-001
# O save do formato 3 carrega com obras, criaturas, fauna, missões e ponto de descanso.
func test_format_3_save_loads_with_everything() -> void:
	var result: SaveStore.ReadResult = session.save_store.read_file(_fixture(3))
	assert_eq(result.error, OK, result.message)
	assert_eq(session.apply_save_data(result.modules), OK)
	var planned: Array = session.base.get_buildings().filter(func(building: BuildingInstance) -> bool: return building.state == BuildingInstance.State.PLANNED)
	assert_eq(planned.size(), 1, "a obra planejada continua planejada")
	assert_eq(planned[0].delivered[&"item.wood"], 6)
	assert_ne(session.base.rest_point_id, "")
	assert_eq(session.creatures.size(), 2)
	assert_eq(session.creatures.get_team()[0].level, 2)
	assert_almost_eq(session.fauna.get_life(&"hare_b"), 10.0, 0.001)
	assert_eq(session.quests.get_progress(&"quest.first_steps", 0), 3)
	assert_true(session.character.has_effect("exhausted"))
