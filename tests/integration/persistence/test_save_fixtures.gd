extends GutTest
## Saves de exemplo de cada versão de formato continuam carregando (PER-002).

const FIXTURES := "res://tests/fixtures/saves"
const SessionScript := preload("res://src/core/session/game_session.gd")

var session: Node


func before_each() -> void:
	session = add_child_autofree(SessionScript.new())
	var registry := DefinitionRegistry.new()
	registry.load_directory(DataRegistryPaths.DATA_ROOT)
	session.start_new_game(registry)
	PrototypeRegion.build_terrain().apply_to_grid(session.base.grid)


# REGRA: PER-002
func test_every_format_version_has_a_fixture() -> void:
	for version: int in range(1, SaveStore.FORMAT_VERSION + 1):
		assert_true(FileAccess.file_exists(_fixture_path(version)), "falta o save de exemplo da versão %d" % version)


# REGRA: PER-002
func test_every_fixture_loads_into_the_current_game() -> void:
	for version: int in range(1, SaveStore.FORMAT_VERSION + 1):
		var result: SaveStore.ReadResult = session.save_store.read_file(_fixture_path(version))
		assert_eq(result.error, OK, "versão %d: %s" % [version, result.message])
		assert_eq(result.format_version, SaveStore.FORMAT_VERSION)
		assert_eq(session.apply_save_data(result.modules), OK, "versão %d" % version)
		assert_eq(session.base.get_buildings().size(), 3)
		assert_almost_eq(session.clock.elapsed_seconds, 2016.5, 0.001)
		# Os módulos dos atores são validados pelo mesmo contrato que o jogo usa ao carregar.
		var body := ElevationBody.new()
		body.terrain = PrototypeRegion.build_terrain()
		for key: String in ["player", "companion"]:
			assert_eq(body.validate_position_data(result.modules[key]), OK, "versão %d, %s" % [version, key])
		body.free()


func _fixture_path(version: int) -> String:
	return "%s/format_v%d/save.json" % [FIXTURES, version]
