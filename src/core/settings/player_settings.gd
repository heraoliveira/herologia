class_name PlayerSettings
extends RefCounted
## Preferências do jogador, fora do save da partida (ACE-002, ADR 0009).
## Ficam em `user://settings.json` e valem para todas as partidas.
##
## Formato JSON, como o save (PER-004): o arquivo só pode conter números, textos, listas e
## dicionários. Um `ConfigFile` aceitaria `Object(...)` e chegaria a executar scripts ao ler.

const DEFAULT_PATH := "user://settings.json"
const INPUT_SECTION := "input"

var path: String = DEFAULT_PATH
## Seção → (chave → valor JSON).
var _data: Dictionary = {}


func _init(settings_path: String = DEFAULT_PATH) -> void:
	path = settings_path


## Lê o arquivo. Ausente não é erro: valem os padrões. Ilegível ou fora do formato é recusado
## sem mudar nada.
func load_from_disk() -> Error:
	if not FileAccess.file_exists(path):
		_data = {}
		return OK
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not json.data is Dictionary:
		return ERR_PARSE_ERROR
	var parsed: Variant = json.data
	for section: Variant in (parsed as Dictionary).values():
		if not section is Dictionary:
			return ERR_INVALID_DATA
	_data = parsed as Dictionary
	return OK


func save_to_disk() -> Error:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify(_data, "\t"))
	file.close()
	return OK


func get_value(section: String, key: String, default_value: Variant) -> Variant:
	return (_data.get(section, {}) as Dictionary).get(key, default_value)


func set_value(section: String, key: String, value: Variant) -> void:
	if not _data.get(section) is Dictionary:
		_data[section] = {}
	(_data[section] as Dictionary)[key] = value


## Guarda os atalhos atuais de uma ação.
func store_binding(action: StringName) -> void:
	var encoded: Array = []
	for event: InputEvent in InputMap.action_get_events(action):
		var data := InputBindingCodec.encode(event)
		if not data.is_empty():
			encoded.append(data)
	set_value(INPUT_SECTION, String(action), encoded)


## Aplica os atalhos guardados por cima do mapa padrão. Entradas inválidas são ignoradas.
func apply_bindings() -> void:
	var section: Variant = _data.get(INPUT_SECTION)
	if not section is Dictionary:
		return
	for key: Variant in (section as Dictionary):
		var action := StringName(str(key))
		if not InputMap.has_action(action):
			continue
		var stored: Variant = (section as Dictionary)[key]
		if not stored is Array:
			continue
		var events: Array[InputEvent] = []
		for data: Variant in stored:
			var event := InputBindingCodec.decode(data)
			if event != null:
				events.append(event)
		if events.is_empty():
			continue
		InputMap.action_erase_events(action)
		for event: InputEvent in events:
			InputMap.action_add_event(action, event)


func clear_bindings() -> void:
	_data.erase(INPUT_SECTION)
