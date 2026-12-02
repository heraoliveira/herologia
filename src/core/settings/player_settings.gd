class_name PlayerSettings
extends RefCounted
## Preferências do jogador, fora do save da partida (ACE-002, ADR 0009).
## Ficam em `user://settings.cfg` e valem para todas as partidas.

const DEFAULT_PATH := "user://settings.cfg"
const INPUT_SECTION := "input"

var path: String = DEFAULT_PATH
var _config := ConfigFile.new()


func _init(settings_path: String = DEFAULT_PATH) -> void:
	path = settings_path


## Lê o arquivo. Ausente não é erro: valem os padrões.
func load_from_disk() -> Error:
	_config = ConfigFile.new()
	if not FileAccess.file_exists(path):
		return OK
	return _config.load(path)


func save_to_disk() -> Error:
	return _config.save(path)


func get_value(section: String, key: String, default_value: Variant) -> Variant:
	return _config.get_value(section, key, default_value)


func set_value(section: String, key: String, value: Variant) -> void:
	_config.set_value(section, key, value)


## Guarda os atalhos atuais de uma ação.
func store_binding(action: StringName) -> void:
	var encoded: Array = []
	for event: InputEvent in InputMap.action_get_events(action):
		var data := InputBindingCodec.encode(event)
		if not data.is_empty():
			encoded.append(data)
	_config.set_value(INPUT_SECTION, String(action), encoded)


## Aplica os atalhos guardados por cima do mapa padrão. Entradas inválidas são ignoradas.
func apply_bindings() -> void:
	if not _config.has_section(INPUT_SECTION):
		return
	for key: String in _config.get_section_keys(INPUT_SECTION):
		var action := StringName(key)
		if not InputMap.has_action(action):
			continue
		var stored: Variant = _config.get_value(INPUT_SECTION, key)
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
	if _config.has_section(INPUT_SECTION):
		_config.erase_section(INPUT_SECTION)
