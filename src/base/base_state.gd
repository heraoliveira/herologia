class_name BaseState
extends RefCounted
## Estado da base: grade de construção e estruturas posicionadas (CON-001 a CON-004).
##
## A apresentação escuta os sinais para criar e remover as vistas; nunca decide regras.

signal building_added(instance: BuildingInstance)
signal building_removed(instance_id: String)
## Emitido depois de carregar um save: a apresentação deve reconstruir todas as vistas.
signal buildings_reset()

const SAVE_KEY := "base"
const SAVE_VERSION := 1

var grid := BuildGrid.new()
var _registry: DefinitionRegistry
var _buildings: Dictionary[String, BuildingInstance] = {}


## Resultado de uma tentativa de posicionamento.
class PlacementResult:
	var error: BuildGrid.PlacementError = BuildGrid.PlacementError.NONE
	var instance: BuildingInstance = null


func _init(registry: DefinitionRegistry) -> void:
	_registry = registry


func get_definition(definition_id: StringName) -> BuildingDefinition:
	return _registry.get_definition(definition_id) as BuildingDefinition


## Área que a estrutura ocuparia, ou vazio se a definição não existir.
func preview_cells(definition_id: StringName, origin: Vector2i, rotation: int) -> Array[Vector2i]:
	var definition := get_definition(definition_id)
	if definition == null:
		return []
	return BuildGrid.footprint_cells(origin, definition.footprint, rotation)


func check_placement(definition_id: StringName, origin: Vector2i, rotation: int) -> BuildGrid.PlacementError:
	return grid.check_cells(preview_cells(definition_id, origin, rotation))


## Posiciona uma estrutura. Nada muda se a área for recusada (GER-005).
func place(definition_id: StringName, origin: Vector2i, rotation: int) -> PlacementResult:
	var result := PlacementResult.new()
	var cells := preview_cells(definition_id, origin, rotation)
	var instance := BuildingInstance.new(InstanceId.generate(), definition_id, origin, rotation)
	result.error = grid.occupy(cells, instance.id)
	if result.error == BuildGrid.PlacementError.NONE:
		_buildings[instance.id] = instance
		result.instance = instance
		building_added.emit(instance)
	return result


func remove(instance_id: String) -> bool:
	if not _buildings.has(instance_id):
		return false
	grid.release(instance_id)
	_buildings.erase(instance_id)
	building_removed.emit(instance_id)
	return true


func get_building(instance_id: String) -> BuildingInstance:
	return _buildings.get(instance_id)


func get_buildings() -> Array[BuildingInstance]:
	var result: Array[BuildingInstance] = []
	result.assign(_buildings.values())
	return result


func to_save_data() -> Dictionary:
	var entries: Array = []
	var ids: Array[String] = _buildings.keys()
	ids.sort()
	for instance_id: String in ids:
		entries.append(_buildings[instance_id].to_save_data())
	return {"version": SAVE_VERSION, "buildings": entries}


## Confere o save sem alterar o estado atual: estrutura, definições existentes e ocupação possível.
func validate_save_data(data: Dictionary) -> Error:
	if not data.get("buildings") is Array:
		return ERR_INVALID_DATA
	var trial := grid.duplicate_terrain()
	var seen: Dictionary[String, bool] = {}
	for entry: Variant in data["buildings"]:
		if not BuildingInstance.is_valid_save_data(entry):
			return ERR_INVALID_DATA
		var instance := BuildingInstance.from_save_data(entry as Dictionary)
		if seen.has(instance.id) or get_definition(instance.definition_id) == null:
			return ERR_INVALID_DATA
		seen[instance.id] = true
		var cells := BuildGrid.footprint_cells(instance.origin, get_definition(instance.definition_id).footprint, instance.rotation)
		if trial.occupy(cells, instance.id) != BuildGrid.PlacementError.NONE:
			return ERR_INVALID_DATA
	return OK


func load_save_data(data: Dictionary) -> Error:
	var error := validate_save_data(data)
	if error != OK:
		return error
	grid.clear_occupants()
	_buildings.clear()
	for entry: Variant in data["buildings"]:
		var instance := BuildingInstance.from_save_data(entry as Dictionary)
		grid.occupy(preview_cells(instance.definition_id, instance.origin, instance.rotation), instance.id)
		_buildings[instance.id] = instance
	buildings_reset.emit()
	return OK
