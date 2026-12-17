extends GutTest
## Testes de SaveStore (PER-001 a PER-004).

var store: SaveStore
var root: String


func before_each() -> void:
	root = "user://test_saves/%s" % InstanceId.generate()
	store = SaveStore.new()
	store.root_dir = root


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
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


# REGRA: PER-002
func test_write_then_read_returns_same_modules() -> void:
	var modules := {"clock": {"elapsed_seconds": 12.5}, "base": {"buildings": []}}
	assert_eq(store.write("slot_a", modules, "0.0.0"), OK)
	var result := store.read("slot_a")
	assert_eq(result.error, OK)
	assert_eq(result.format_version, SaveStore.FORMAT_VERSION)
	assert_eq(result.modules, modules)
	assert_false(result.used_backup)


# REGRA: PER-003
func test_backups_rotate_and_keep_three() -> void:
	for index: int in range(5):
		store.write("slot_a", {"n": index}, "0.0.0")
	assert_eq(store.read_file(store.get_save_path("slot_a")).modules["n"], 4.0)
	assert_eq(store.read_file(store.get_backup_path("slot_a", 1)).modules["n"], 3.0)
	assert_eq(store.read_file(store.get_backup_path("slot_a", 3)).modules["n"], 1.0)
	assert_false(FileAccess.file_exists(store.get_backup_path("slot_a", 4)))


# REGRA: PER-003
func test_no_temporary_file_is_left_behind() -> void:
	store.write("slot_a", {"n": 1}, "0.0.0")
	assert_false(FileAccess.file_exists(store.get_save_path("slot_a") + ".tmp"))


# REGRA: PER-004
func test_corrupt_main_save_falls_back_to_backup() -> void:
	store.write("slot_a", {"n": 1}, "0.0.0")
	store.write("slot_a", {"n": 2}, "0.0.0")
	_write_raw(store.get_save_path("slot_a"), "{ isto não é json")
	var result := store.read("slot_a")
	assert_eq(result.error, OK)
	assert_true(result.used_backup)
	assert_eq(result.modules["n"], 1.0)


# REGRA: PER-004
func test_corrupt_save_without_backup_is_rejected() -> void:
	_write_raw(store.get_save_path("slot_a"), "[1, 2, 3]")
	var result := store.read("slot_a")
	assert_eq(result.error, ERR_FILE_CORRUPT)
	assert_eq(result.modules, {})


# REGRA: PER-004
func test_missing_structure_is_rejected() -> void:
	_write_raw(store.get_save_path("slot_a"), JSON.stringify({"format_version": 1}))
	assert_eq(store.read("slot_a").error, ERR_INVALID_DATA)


# REGRA: PER-002
func test_newer_version_is_rejected_without_using_backups() -> void:
	store.write("slot_a", {"n": 1}, "0.0.0")
	store.write("slot_a", {"n": 2}, "0.0.0")
	_write_raw(store.get_save_path("slot_a"), JSON.stringify({"format_version": SaveStore.FORMAT_VERSION + 1, "modules": {}}))
	var result := store.read("slot_a")
	assert_eq(result.error, ERR_INVALID_DATA)
	assert_eq(result.message, "save.error.newer_version")


# REGRA: PER-002
func test_old_version_is_migrated_in_sequence() -> void:
	var oldest := SaveStore.FORMAT_VERSION - 2
	_write_raw(store.get_save_path("slot_a"), JSON.stringify({"format_version": oldest, "modules": {"old": true}}))
	store.migrations[oldest] = func(document: Dictionary) -> Dictionary:
		document["modules"] = {"migrated": document["modules"]["old"]}
		return document
	store.migrations[oldest + 1] = func(document: Dictionary) -> Dictionary:
		document["modules"]["steps"] = 2
		return document
	var result := store.read("slot_a")
	assert_eq(result.error, OK)
	assert_eq(result.format_version, SaveStore.FORMAT_VERSION)
	assert_eq(result.modules, {"migrated": true, "steps": 2})


# REGRA: PER-002
func test_old_version_without_migration_is_rejected() -> void:
	_write_raw(store.get_save_path("slot_a"), JSON.stringify({"format_version": 0, "modules": {}}))
	assert_eq(store.read("slot_a").error, ERR_UNAVAILABLE)


func test_invalid_slot_names_are_refused() -> void:
	for slot: String in ["", "../fora", "Com Espaco", "a/b"]:
		assert_eq(store.write(slot, {}, "0"), ERR_INVALID_PARAMETER, slot)
		assert_eq(store.read(slot).error, ERR_INVALID_PARAMETER, slot)


func test_missing_save_reports_not_found() -> void:
	assert_eq(store.read("nada").error, ERR_FILE_NOT_FOUND)


# REGRA: PER-001
# Números de ponto flutuante são gravados com todos os dígitos (antes, 6 casas decimais). O
# leitor de JSON do Godot ainda arredonda o último bit, então a tolerância é bem pequena.
func test_floats_round_trip_with_full_precision() -> void:
	var value := 123456789.123456789
	assert_eq(store.write("precisao", {"clock": {"elapsed_seconds": value}}, "0.0.0"), OK)
	var result := store.read_file(store.candidate_paths("precisao")[0])
	assert_almost_eq(float(result.modules["clock"]["elapsed_seconds"]), value, 0.0000001)
