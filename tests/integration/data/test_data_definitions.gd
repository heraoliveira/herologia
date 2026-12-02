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


# REGRA: CON-004
# Arte gerada por tools/art (ADR 0014): toda estrutura tem as quatro rotações com metadados válidos.
func test_every_building_has_art_for_all_rotations() -> void:
	var registry := DefinitionRegistry.new()
	registry.load_directory(DataRegistryPaths.DATA_ROOT)
	for definition: GameDefinition in registry.get_all("building"):
		var building := definition as BuildingDefinition
		for rotation: int in 4:
			var art := GeneratedArt.building(building.art_name, rotation)
			assert_not_null(art, "%s r%d" % [building.id, rotation])
			if art != null:
				assert_true(Rect2(Vector2.ZERO, art.texture.get_size()).encloses(art.bounds), "%s r%d bounds" % [building.id, rotation])


# REGRA: GER-006
# Toda chave de texto citada no código existe na tabela de tradução.
func test_every_text_key_used_in_code_has_a_translation() -> void:
	var keys := _translation_keys()
	var pattern := RegEx.create_from_string("\"((?:save|build|hud|time_skip|ui)\\.[a-z0-9_.]+)\"")
	var used := {}
	for path: String in _script_files("res://src"):
		for found: RegExMatch in pattern.search_all(FileAccess.get_file_as_string(path)):
			var key := found.get_string(1)
			if key != "save.json":
				used[key] = path
	assert_gt(used.size(), 10)
	for key: String in used:
		assert_has(keys, key, "%s (em %s)" % [key, used[key]])


func _script_files(path: String) -> PackedStringArray:
	var files := PackedStringArray()
	var dir := DirAccess.open(path)
	if dir == null:
		return files
	for file_name: String in dir.get_files():
		if file_name.ends_with(".gd"):
			files.append(path.path_join(file_name))
	for subdir: String in dir.get_directories():
		files.append_array(_script_files(path.path_join(subdir)))
	return files


func _translation_keys() -> PackedStringArray:
	var keys := PackedStringArray()
	var file := FileAccess.open("res://locale/strings.csv", FileAccess.READ)
	file.get_csv_line()
	while not file.eof_reached():
		var line := file.get_csv_line()
		if line.size() > 0 and not line[0].is_empty():
			keys.append(line[0])
	return keys
