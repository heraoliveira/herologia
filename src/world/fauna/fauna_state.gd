class_name FaunaState
extends RefCounted
## Criaturas selvagens da região (CMB-009): quem está no mundo, com quanta Vida, e quando volta
## quem foi derrotado ou vinculado. A posição não é salva: ao carregar, cada uma volta ao seu
## ponto de surgimento. Consumidor do relógio: a volta acontece no instante certo (TMP-005).

signal spawn_changed(spawn_id: StringName)

const SAVE_KEY := "fauna"
const SAVE_VERSION := 1

var region: RegionDefinition
## spawn_id → Vida atual (só das que estão no mundo e já levaram dano).
var _life: Dictionary[StringName, float] = {}
## spawn_id → instante em que volta (só das ausentes).
var _returns_at: Dictionary[StringName, float] = {}
var _now: float = 0.0
## Segundos do mundo por hora de jogo (o dia dura `day_length_seconds`).
var _seconds_per_hour: float = 3600.0


func _init(region_definition: RegionDefinition, day_length_seconds: float = 86400.0) -> void:
	region = region_definition
	_seconds_per_hour = day_length_seconds / 24.0


func is_present(spawn_id: StringName) -> bool:
	return region.get_spawn(spawn_id) != null and not _returns_at.has(spawn_id)


## Vida guardada, ou -1 se a criatura está inteira (quem pergunta usa o máximo da espécie).
func get_life(spawn_id: StringName) -> float:
	return _life.get(spawn_id, -1.0)


func set_life(spawn_id: StringName, life: float) -> void:
	_life[spawn_id] = life


## Saiu do mundo (derrotada ou vinculada): volta depois do tempo do ponto de surgimento.
func remove(spawn_id: StringName) -> void:
	var spawn := region.get_spawn(spawn_id)
	if spawn == null or _returns_at.has(spawn_id):
		return
	_life.erase(spawn_id)
	_returns_at[spawn_id] = _now + spawn.respawn_hours * _seconds_per_hour
	spawn_changed.emit(spawn_id)


func advance_time(_from_seconds: float, to_seconds: float) -> void:
	_now = to_seconds
	var back: Array[StringName] = []
	for spawn_id: StringName in _returns_at:
		if _returns_at[spawn_id] <= to_seconds + WorldClock.EPSILON:
			back.append(spawn_id)
	back.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	for spawn_id: StringName in back:
		_returns_at.erase(spawn_id)
		spawn_changed.emit(spawn_id)


func next_time_boundary(after: float) -> float:
	var earliest := INF
	for at: float in _returns_at.values():
		if at > after:
			earliest = minf(earliest, at)
	return earliest


func set_now(seconds: float) -> void:
	_now = seconds


func to_save_data() -> Dictionary:
	var life := {}
	for spawn_id: StringName in _life:
		life[String(spawn_id)] = _life[spawn_id]
	var returns := {}
	for spawn_id: StringName in _returns_at:
		returns[String(spawn_id)] = _returns_at[spawn_id]
	return {"version": SAVE_VERSION, "region_id": String(region.id), "life": life, "returns_at": returns}


func validate_save_data(data: Dictionary) -> Error:
	if str(data.get("region_id")) != String(region.id) or not data.get("life") is Dictionary or not data.get("returns_at") is Dictionary:
		return ERR_INVALID_DATA
	for key: String in ["life", "returns_at"]:
		for spawn_id: Variant in data[key]:
			if not SaveCodec.is_number(data[key][spawn_id]) or float(data[key][spawn_id]) < 0.0:
				return ERR_INVALID_DATA
	return OK


## Pontos de surgimento que saíram da região (mudança de dados) são ignorados (PER-006).
func load_save_data(data: Dictionary) -> Error:
	var error := validate_save_data(data)
	if error != OK:
		return error
	_life.clear()
	_returns_at.clear()
	for spawn_id: Variant in data["life"]:
		if region.get_spawn(StringName(str(spawn_id))) != null:
			_life[StringName(str(spawn_id))] = float(data["life"][spawn_id])
	for spawn_id: Variant in data["returns_at"]:
		if region.get_spawn(StringName(str(spawn_id))) != null:
			_returns_at[StringName(str(spawn_id))] = float(data["returns_at"][spawn_id])
	return OK
