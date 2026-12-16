class_name CreatureRoster
extends RefCounted
## Criaturas vinculadas ao jogador (CRI-001, CRI-005): a equipe ativa, de tamanho limitado em
## dados, e as demais, que ficam na base. Guarda também o comando dado a cada companheira da
## equipe (CRI-011): seguir ou esperar num ponto. Consumidor do relógio (regeneração, efeitos).

signal team_changed()
signal creature_added(creature: CreatureInstance)

const SAVE_KEY := "creatures"
const SAVE_VERSION := 1

var settings: CreatureSettings
var _registry: DefinitionRegistry
var _creatures: Dictionary[String, CreatureInstance] = {}
var _team: Array[String] = []
## id → {"waiting": bool, "point": Vector2, "resume_distance": float}
var _commands: Dictionary[String, Dictionary] = {}
var _now: float = 0.0


func _init(registry: DefinitionRegistry, creature_settings: CreatureSettings) -> void:
	_registry = registry
	settings = creature_settings


## Vincula uma criatura: entra na equipe se houver lugar; senão fica na base (CRI-005).
func add(creature: CreatureInstance) -> bool:
	if _creatures.has(creature.id):
		return false
	creature.pools.now = _now
	_creatures[creature.id] = creature
	var joined := _team.size() < settings.team_size
	if joined:
		_team.append(creature.id)
	creature_added.emit(creature)
	if joined:
		team_changed.emit()
	return joined


func get_creature(creature_id: String) -> CreatureInstance:
	return _creatures.get(creature_id)


func get_team() -> Array[CreatureInstance]:
	var team: Array[CreatureInstance] = []
	for creature_id: String in _team:
		team.append(_creatures[creature_id])
	return team


func get_stored() -> Array[CreatureInstance]:
	var stored: Array[CreatureInstance] = []
	var ids: Array[String] = _creatures.keys()
	ids.sort()
	for creature_id: String in ids:
		if not creature_id in _team:
			stored.append(_creatures[creature_id])
	return stored


func size() -> int:
	return _creatures.size()


## Comando da companheira (CRI-011). Sem comando salvo, ela segue.
func get_command(creature_id: String) -> Dictionary:
	return _commands.get(creature_id, {"waiting": false, "point": Vector2.ZERO, "resume_distance": 0.0})


func set_command(creature_id: String, waiting: bool, point: Vector2 = Vector2.ZERO, resume_distance: float = 0.0) -> void:
	if not waiting:
		_commands.erase(creature_id)
	else:
		_commands[creature_id] = {"waiting": true, "point": point, "resume_distance": resume_distance}


func advance_time(from_seconds: float, to_seconds: float) -> void:
	_now = to_seconds
	for creature: CreatureInstance in _creatures.values():
		creature.advance_time(from_seconds, to_seconds)


func next_time_boundary(after: float) -> float:
	var earliest := INF
	for creature: CreatureInstance in _creatures.values():
		earliest = minf(earliest, creature.next_time_boundary(after))
	return earliest


func set_now(seconds: float) -> void:
	_now = seconds


func to_save_data() -> Dictionary:
	var entries: Array = []
	var ids: Array[String] = _creatures.keys()
	ids.sort()
	for creature_id: String in ids:
		entries.append(_creatures[creature_id].to_save_data())
	var commands := {}
	for creature_id: String in _commands:
		var command := _commands[creature_id]
		commands[creature_id] = {"point": SaveCodec.vector2_to_data(command["point"]), "resume_distance": command["resume_distance"]}
	return {"version": SAVE_VERSION, "creatures": entries, "team": _team.duplicate(), "waiting": commands}


func validate_save_data(data: Dictionary) -> Error:
	if not data.get("creatures") is Array or not data.get("team") is Array or not data.get("waiting") is Dictionary:
		return ERR_INVALID_DATA
	var ids: Dictionary[String, bool] = {}
	for entry: Variant in data["creatures"]:
		if not CreatureInstance.is_valid_save_data(entry, _registry, settings) or ids.has((entry as Dictionary)["id"]):
			return ERR_INVALID_DATA
		ids[(entry as Dictionary)["id"]] = true
	var team_seen: Dictionary[String, bool] = {}
	for creature_id: Variant in data["team"]:
		if not creature_id is String or not ids.has(creature_id) or team_seen.has(creature_id):
			return ERR_INVALID_DATA
		team_seen[creature_id] = true
	for creature_id: Variant in data["waiting"]:
		var command: Variant = data["waiting"][creature_id]
		if not team_seen.has(str(creature_id)) or not command is Dictionary:
			return ERR_INVALID_DATA
		if not SaveCodec.is_vector2((command as Dictionary).get("point")) or not SaveCodec.is_number((command as Dictionary).get("resume_distance")):
			return ERR_INVALID_DATA
	return OK


func load_save_data(data: Dictionary) -> Error:
	var error := validate_save_data(data)
	if error != OK:
		return error
	_creatures.clear()
	_team.clear()
	_commands.clear()
	for entry: Dictionary in data["creatures"]:
		var creature := CreatureInstance.from_save_data(entry, _registry, settings, _now)
		_creatures[creature.id] = creature
	for creature_id: String in data["team"]:
		# Equipe maior que o tamanho atual (dados mudaram): as excedentes vão para a base (PER-006).
		if _team.size() < settings.team_size:
			_team.append(creature_id)
	for creature_id: Variant in data["waiting"]:
		if str(creature_id) in _team:
			var command := data["waiting"][creature_id] as Dictionary
			set_command(str(creature_id), true, SaveCodec.data_to_vector2(command["point"]), float(command["resume_distance"]))
	team_changed.emit()
	return OK


## IDs das criaturas (unicidade entre módulos, GER-003).
static func instance_ids_in(data: Dictionary) -> Array[String]:
	var ids: Array[String] = []
	for entry: Variant in data.get("creatures", []):
		if entry is Dictionary and (entry as Dictionary).get("id") is String:
			ids.append((entry as Dictionary)["id"])
	return ids
