class_name SaveStore
extends RefCounted
## Grava e lê documentos de save em JSON (PER-001 a PER-004, ADR 0005).
##
## - Escrita atômica: grava num `.tmp` completo e só então substitui o arquivo atual.
## - Três backups rotativos (`save.json.bak1` a `.bak3`).
## - Versão de formato com migrações sequenciais; versão mais nova que o jogo é recusada.
## - Validação de estrutura antes de devolver qualquer dado.

## 1: F1. 2: F2 (personagem, inventário, equipamento, itens no chão, região; ver SaveMigrations).
const FORMAT_VERSION := 2
const BACKUP_COUNT := 3
const FILE_NAME := "save.json"
const SLOT_PATTERN := "^[a-z0-9_-]{1,32}$"

## Pasta raiz dos saves. Testes trocam por uma pasta temporária.
var root_dir: String = "user://saves"

## Migrações: versão de origem → Callable(Dictionary) -> Dictionary que devolve o documento na versão seguinte.
var migrations: Dictionary[int, Callable] = {}


## Resultado de uma leitura.
class ReadResult:
	var error: Error = OK
	var message: String = ""
	var modules: Dictionary = {}
	var format_version: int = 0
	var game_version: String = ""
	var source_path: String = ""
	var used_backup: bool = false


static func is_valid_slot(slot: String) -> bool:
	return RegEx.create_from_string(SLOT_PATTERN).search(slot) != null


func get_slot_dir(slot: String) -> String:
	return root_dir.path_join(slot)


func get_save_path(slot: String) -> String:
	return get_slot_dir(slot).path_join(FILE_NAME)


func get_backup_path(slot: String, index: int) -> String:
	return "%s.bak%d" % [get_save_path(slot), index]


## Grava os módulos no espaço `slot`. Não altera o save anterior se algo falhar antes da troca.
func write(slot: String, modules: Dictionary, game_version: String) -> Error:
	if not is_valid_slot(slot):
		return ERR_INVALID_PARAMETER
	var document := {
		"format_version": FORMAT_VERSION,
		"game_version": game_version,
		"saved_at": Time.get_datetime_string_from_system(true),
		"modules": modules,
	}
	# Precisão total: ida e volta de números de ponto flutuante sem arredondar (PER-001).
	var text := JSON.stringify(document, "\t", true, true)
	var dir_error := DirAccess.make_dir_recursive_absolute(get_slot_dir(slot))
	if dir_error != OK:
		return dir_error

	var save_path := get_save_path(slot)
	var temp_path := save_path + ".tmp"
	var file := FileAccess.open(temp_path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(text)
	file.close()
	if _read_text(temp_path) != text:
		DirAccess.remove_absolute(temp_path)
		return ERR_FILE_CORRUPT

	_rotate_backups(slot)
	if FileAccess.file_exists(save_path):
		var backup_error := DirAccess.rename_absolute(save_path, get_backup_path(slot, 1))
		if backup_error != OK:
			return backup_error
	return DirAccess.rename_absolute(temp_path, save_path)


## Lê o save do espaço. Se o principal estiver ausente ou inválido, tenta os backups em ordem
## (PER-003). `accept` (opcional, Callable(modules) -> Error) é a validação de quem vai usar o
## save: um arquivo bem formado que ela recusar também passa para o próximo backup. Um save de
## versão mais nova nunca cai para um backup (PER-004). Devolve o primeiro aceito ou o erro do
## principal.
func read(slot: String, accept: Callable = Callable()) -> ReadResult:
	if not is_valid_slot(slot):
		var invalid := ReadResult.new()
		invalid.error = ERR_INVALID_PARAMETER
		invalid.message = "save.error.invalid_slot"
		return invalid
	var paths := candidate_paths(slot)
	var first: ReadResult = null
	for index: int in paths.size():
		var result := read_file(paths[index])
		if result.error == OK and accept.is_valid():
			result.error = accept.call(result.modules)
			if result.error != OK:
				result.message = "save.error.invalid_structure"
		if result.error == OK:
			result.used_backup = index > 0
			return result
		if index == 0:
			first = result
			if is_newer_version(result):
				break
	return first


## Arquivos de um espaço em ordem de preferência: o save principal e depois os backups,
## do mais recente ao mais antigo (PER-003, PER-004).
func candidate_paths(slot: String) -> PackedStringArray:
	var paths := PackedStringArray([get_save_path(slot)])
	for index: int in range(1, BACKUP_COUNT + 1):
		paths.append(get_backup_path(slot, index))
	return paths


## Um save de versão mais nova que o jogo nunca é trocado por um backup em silêncio (PER-002).
static func is_newer_version(result: ReadResult) -> bool:
	return result.error == ERR_INVALID_DATA and result.message == "save.error.newer_version"


## Lê e valida um arquivo de save específico, aplicando as migrações necessárias.
func read_file(path: String) -> ReadResult:
	var result := ReadResult.new()
	result.source_path = path
	if not FileAccess.file_exists(path):
		result.error = ERR_FILE_NOT_FOUND
		result.message = "save.error.not_found"
		return result
	var json := JSON.new()
	if json.parse(_read_text(path)) != OK or not json.data is Dictionary:
		result.error = ERR_FILE_CORRUPT
		result.message = "save.error.corrupt"
		return result
	var document := json.data as Dictionary
	if not SaveCodec.is_integer(document.get("format_version")) or not document.get("modules") is Dictionary:
		result.error = ERR_INVALID_DATA
		result.message = "save.error.invalid_structure"
		return result
	var version := int(document["format_version"])
	if version > FORMAT_VERSION:
		result.error = ERR_INVALID_DATA
		result.message = "save.error.newer_version"
		return result
	while version < FORMAT_VERSION:
		if not migrations.has(version):
			result.error = ERR_UNAVAILABLE
			result.message = "save.error.missing_migration"
			return result
		document = migrations[version].call(document) as Dictionary
		version += 1
		document["format_version"] = version
	result.format_version = version
	result.game_version = str(document.get("game_version", ""))
	result.modules = document["modules"] as Dictionary
	return result


func has_save(slot: String) -> bool:
	return is_valid_slot(slot) and FileAccess.file_exists(get_save_path(slot))


func _rotate_backups(slot: String) -> void:
	var oldest := get_backup_path(slot, BACKUP_COUNT)
	if FileAccess.file_exists(oldest):
		DirAccess.remove_absolute(oldest)
	for index: int in range(BACKUP_COUNT - 1, 0, -1):
		var path := get_backup_path(slot, index)
		if FileAccess.file_exists(path):
			DirAccess.rename_absolute(path, get_backup_path(slot, index + 1))


func _read_text(path: String) -> String:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return ""
	var text := file.get_as_text()
	file.close()
	return text
