extends GutTest
## Valida todo o conteúdo de res://data (GER-003, CMB-007, CRI-004 quando houver).


func test_all_definitions_load_without_errors() -> void:
	var registry := DefinitionRegistry.new()
	registry.load_directory(DataRegistryPaths.DATA_ROOT)
	assert_eq(registry.errors, PackedStringArray(), "\n".join(registry.errors))
	assert_gt(registry.count(), 0)


func test_world_clock_settings_exist() -> void:
	var registry := DefinitionRegistry.new()
	registry.load_directory(DataRegistryPaths.DATA_ROOT)
	assert_true(registry.get_definition(&"config.world_clock") is ClockSettings)


# REGRA: GER-006
func test_building_name_keys_have_translations() -> void:
	var registry := DefinitionRegistry.new()
	registry.load_directory(DataRegistryPaths.DATA_ROOT)
	var keys := _translation_keys()
	for definition: GameDefinition in registry.get_all("building"):
		var building := definition as BuildingDefinition
		assert_has(keys, building.name_key, String(building.id))


# Arte gerada por tools/art (ADR 0014): toda estrutura com art_name tem as quatro orientações.
func test_building_art_exists() -> void:
	var registry := DefinitionRegistry.new()
	registry.load_directory(DataRegistryPaths.DATA_ROOT)
	for definition: GameDefinition in registry.get_all("building"):
		var building := definition as BuildingDefinition
		if building.art_name.is_empty():
			continue
		for variant: String in ["r0", "r1", "r2", "r3"]:
			assert_true(ResourceLoader.exists("res://assets/generated/buildings/%s_%s.png" % [building.art_name, variant]), "%s %s" % [building.id, variant])
		assert_true(FileAccess.file_exists("res://assets/generated/buildings/%s.json" % building.art_name), String(building.id))


func _translation_keys() -> PackedStringArray:
	var keys := PackedStringArray()
	var file := FileAccess.open("res://locale/strings.csv", FileAccess.READ)
	file.get_csv_line()
	while not file.eof_reached():
		var line := file.get_csv_line()
		if line.size() > 0 and not line[0].is_empty():
			keys.append(line[0])
	return keys
