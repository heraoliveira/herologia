class_name BaseState
extends RefCounted
## Estado da base: grade de construção, estruturas posicionadas (CON-001 a CON-004) e o
## armazenamento das que guardam itens (baú, INV-009).
##
## A apresentação escuta os sinais para criar e remover as vistas; nunca decide regras.

signal building_added(instance: BuildingInstance)
signal building_removed(instance_id: String)
## Emitido depois de carregar um save: a apresentação deve reconstruir todas as vistas.
signal buildings_reset()

const SAVE_KEY := "base"
const SAVE_VERSION := 1
const INVENTORY_SETTINGS_ID := &"config.inventory"

var grid := BuildGrid.new()
## Callable(cell: Vector2i) -> BuildGrid.PlacementError: o que ocupa a célula fora da grade
## (atores, montes no chão). A sessão liga; sem ele, só a grade é conferida.
var obstruction: Callable
var _registry: DefinitionRegistry
var _buildings: Dictionary[String, BuildingInstance] = {}
var _load_overflow: Array[Dictionary] = []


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


## Motivo de recusa da área (CON-002): primeiro a grade (limites, terreno, nível, ocupação), depois
## o que está em cima dela (atores, montes no chão).
func check_placement(definition_id: StringName, origin: Vector2i, rotation: int) -> BuildGrid.PlacementError:
	var cells := preview_cells(definition_id, origin, rotation)
	if cells.is_empty():
		return BuildGrid.PlacementError.OUT_OF_BOUNDS
	var error := grid.check_cells(cells)
	if error != BuildGrid.PlacementError.NONE or not obstruction.is_valid():
		return error
	for cell: Vector2i in cells:
		error = obstruction.call(cell)
		if error != BuildGrid.PlacementError.NONE:
			return error
	return BuildGrid.PlacementError.NONE


## Posiciona uma estrutura. Nada muda se a área for recusada (GER-005).
func place(definition_id: StringName, origin: Vector2i, rotation: int) -> PlacementResult:
	var result := PlacementResult.new()
	result.error = check_placement(definition_id, origin, rotation)
	if result.error != BuildGrid.PlacementError.NONE:
		return result
	var cells := preview_cells(definition_id, origin, rotation)
	var instance := BuildingInstance.new(InstanceId.generate(), definition_id, origin, rotation)
	result.error = grid.occupy(cells, instance.id)
	if result.error == BuildGrid.PlacementError.NONE:
		instance.storage = _new_storage(get_definition(definition_id))
		_buildings[instance.id] = instance
		result.instance = instance
		building_added.emit(instance)
	return result


## Tira uma estrutura. Recusa (sem mudar nada) se ela ainda guarda itens: quem remove esvazia o
## armazenamento antes, para nada se perder (INV-009, MUN-007).
func remove(instance_id: String) -> bool:
	if not _buildings.has(instance_id):
		return false
	var storage := _buildings[instance_id].storage
	if storage != null and storage.free_slot_count() < storage.get_capacity():
		return false
	grid.release(instance_id)
	_buildings.erase(instance_id)
	building_removed.emit(instance_id)
	return true


## Tira todos os itens do armazenamento de uma estrutura e devolve as pilhas (vazio se não houver).
func take_all_stored(instance_id: String) -> Array[ItemStack]:
	var instance := get_building(instance_id)
	if instance == null or instance.storage == null:
		return []
	return take_all_from(instance.storage)


static func take_all_from(storage: Inventory) -> Array[ItemStack]:
	var stacks: Array[ItemStack] = []
	for index: int in storage.get_capacity():
		var stack := storage.get_slot(index)
		if stack != null:
			stacks.append(storage.take(index, stack.count))
	return stacks


## A estrutura com armazenamento mais próxima ao alcance de `cell` (distância de Chebyshev até
## qualquer célula dela), ou "". Empate: menor identificador (INV-009).
func find_storage_near(cell: Vector2i, reach: int) -> String:
	var best := ""
	var best_distance := reach + 1
	var ids: Array[String] = _buildings.keys()
	ids.sort()
	for instance_id: String in ids:
		if _buildings[instance_id].storage == null:
			continue
		for occupied: Vector2i in grid.get_occupied_cells(instance_id):
			var distance := maxi(absi(occupied.x - cell.x), absi(occupied.y - cell.y))
			if distance < best_distance:
				best = instance_id
				best_distance = distance
	return best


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
		if _validate_storage(entry as Dictionary) != OK:
			return ERR_INVALID_DATA
	return OK


## Se houver conteúdo salvo, ele precisa ser válido. A falta dele num baú, ou a sobra numa
## estrutura que deixou de guardar itens, vem de mudança de dados e é ajustada ao carregar
## (PER-006): o baú começa vazio; o conteúdo sem lugar vai para `take_load_overflow`.
func _validate_storage(entry: Dictionary) -> Error:
	if not entry.has("storage"):
		return OK
	if not entry.get("storage") is Dictionary:
		return ERR_INVALID_DATA
	var probe := Inventory.new(_registry, _inventory_settings(), 1)
	return probe.validate_save_data(entry["storage"] as Dictionary)


func _inventory_settings() -> InventorySettings:
	var settings := _registry.get_definition(INVENTORY_SETTINGS_ID) as InventorySettings
	assert(settings != null, "BaseState: '%s' ausente para criar armazenamento" % INVENTORY_SETTINGS_ID)
	return settings


## IDs de instância guardados nas estruturas (validação entre módulos, GER-003).
static func instance_ids_in(data: Dictionary) -> Array[String]:
	var ids: Array[String] = []
	for entry: Variant in data.get("buildings", []):
		if entry is Dictionary and (entry as Dictionary).get("storage") is Dictionary:
			ids.append_array(Inventory.instance_ids_in((entry as Dictionary)["storage"]))
	return ids


## O que o último carregamento não conseguiu guardar: [{cell, stacks}] (e esquece a lista).
func take_load_overflow() -> Array[Dictionary]:
	var overflow := _load_overflow.duplicate()
	_load_overflow.clear()
	return overflow


func _new_storage(definition: BuildingDefinition) -> Inventory:
	if definition == null or definition.storage_slots <= 0:
		return null
	return Inventory.new(_registry, _inventory_settings(), definition.storage_slots)


func load_save_data(data: Dictionary) -> Error:
	var error := validate_save_data(data)
	if error != OK:
		return error
	grid.clear_occupants()
	_buildings.clear()
	_load_overflow.clear()
	for entry: Variant in data["buildings"]:
		var instance := BuildingInstance.from_save_data(entry as Dictionary)
		grid.occupy(preview_cells(instance.definition_id, instance.origin, instance.rotation), instance.id)
		instance.storage = _new_storage(get_definition(instance.definition_id))
		var saved: Variant = (entry as Dictionary).get("storage")
		if saved is Dictionary:
			var holder := instance.storage if instance.storage != null else Inventory.new(_registry, _inventory_settings(), 1)
			var loaded := holder.load_save_data(saved)
			assert(loaded == OK, "armazenamento validado não carregou")
			var leftovers := holder.take_load_overflow()
			if instance.storage == null:
				leftovers.append_array(take_all_from(holder))
			if not leftovers.is_empty():
				_load_overflow.append({"cell": instance.origin, "stacks": leftovers})
		_buildings[instance.id] = instance
	buildings_reset.emit()
	return OK
