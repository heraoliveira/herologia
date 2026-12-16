class_name RegionState
extends RefCounted
## Estado dinâmico dos recursos de uma região (COL-001, COL-003): ações já feitas em cada recurso
## e, para os coletados, o instante em que voltam. Consumidor do relógio: um recurso volta no
## instante certo, mesmo num salto de tempo, e os passos param nesse instante (TMP-005).

signal resource_changed(placement_id: StringName)

const SAVE_KEY := "region"
const SAVE_VERSION := 1
## Recurso coletado que nunca volta.
const NEVER := -1.0

var region: RegionDefinition
## placement_id → ações feitas no recurso disponível.
var _progress: Dictionary[StringName, int] = {}
## placement_id → instante em que volta (NEVER: não volta). Ausente: disponível.
var _depleted: Dictionary[StringName, float] = {}


func _init(region_definition: RegionDefinition) -> void:
	region = region_definition


func is_available(placement_id: StringName) -> bool:
	return region.get_resource_placement(placement_id) != null and not _depleted.has(placement_id)


func get_progress(placement_id: StringName) -> int:
	return _progress.get(placement_id, 0)


## Registra uma ação e devolve o total de ações feitas.
func add_progress(placement_id: StringName) -> int:
	_progress[placement_id] = get_progress(placement_id) + 1
	resource_changed.emit(placement_id)
	return _progress[placement_id]


## Marca o recurso como coletado até `returns_at` (ou para sempre, com NEVER).
func deplete(placement_id: StringName, returns_at: float) -> void:
	_progress.erase(placement_id)
	_depleted[placement_id] = returns_at
	resource_changed.emit(placement_id)


func get_return_time(placement_id: StringName) -> float:
	return _depleted.get(placement_id, NEVER)


func advance_time(_from_seconds: float, to_seconds: float) -> void:
	var returned: Array[StringName] = []
	for placement_id: StringName in _depleted:
		var at := _depleted[placement_id]
		if at != NEVER and at <= to_seconds + WorldClock.EPSILON:
			returned.append(placement_id)
	returned.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	for placement_id: StringName in returned:
		_depleted.erase(placement_id)
		resource_changed.emit(placement_id)


func next_time_boundary(after: float) -> float:
	var earliest := INF
	for placement_id: StringName in _depleted:
		var at := _depleted[placement_id]
		if at != NEVER and at > after + WorldClock.EPSILON:
			earliest = minf(earliest, at)
	return earliest


func to_save_data() -> Dictionary:
	var progress := {}
	for placement_id: StringName in _progress:
		progress[String(placement_id)] = _progress[placement_id]
	var depleted := {}
	for placement_id: StringName in _depleted:
		depleted[String(placement_id)] = _depleted[placement_id]
	return {"version": SAVE_VERSION, "region_id": String(region.id), "progress": progress, "depleted": depleted}


func validate_save_data(data: Dictionary) -> Error:
	if data.get("region_id") != String(region.id) or not data.get("progress") is Dictionary or not data.get("depleted") is Dictionary:
		return ERR_INVALID_DATA
	# Recursos que saíram da região (mudança de dados) são ignorados ao carregar (PER-006).
	for key: Variant in data["progress"]:
		var value: Variant = data["progress"][key]
		if not SaveCodec.is_integer(value) or int(value) < 1:
			return ERR_INVALID_DATA
	for key: Variant in data["depleted"]:
		var value: Variant = data["depleted"][key]
		if not SaveCodec.is_number(value):
			return ERR_INVALID_DATA
		if float(value) < 0.0 and not is_equal_approx(float(value), NEVER):
			return ERR_INVALID_DATA
		if (data["progress"] as Dictionary).has(key):
			return ERR_INVALID_DATA
	return OK


func load_save_data(data: Dictionary) -> Error:
	var error := validate_save_data(data)
	if error != OK:
		return error
	_progress.clear()
	_depleted.clear()
	for key: Variant in data["progress"]:
		if region.get_resource_placement(StringName(str(key))) != null:
			_progress[StringName(str(key))] = int(data["progress"][key])
	for key: Variant in data["depleted"]:
		if region.get_resource_placement(StringName(str(key))) != null:
			_depleted[StringName(str(key))] = float(data["depleted"][key])
	for placement: RegionResource in region.resources:
		resource_changed.emit(placement.placement_id)
	return OK
