class_name BaseState
extends RefCounted
## Estado da base: grade de construção, estruturas posicionadas (CON-001 a CON-004), obras com
## entrega de materiais e tempo de construção (CON-005 a CON-009) e o armazenamento das que
## guardam itens (baú, INV-009). Consumidor do relógio do mundo: obras terminam no instante
## certo mesmo num salto de tempo (TMP-005).
##
## A apresentação escuta os sinais para criar e remover as vistas; nunca decide regras.

signal building_added(instance: BuildingInstance)
signal building_removed(instance_id: String)
## Emitido depois de carregar um save: a apresentação deve reconstruir todas as vistas.
signal buildings_reset()
## O estado da obra mudou (materiais entregues, obra iniciada, pronta).
signal building_changed(instance: BuildingInstance)

const SAVE_KEY := "base"
const SAVE_VERSION := 1
const INVENTORY_SETTINGS_ID := &"config.inventory"
const CONSTRUCTION_SETTINGS_ID := &"config.construction"

enum DeliveryStatus {
	## Materiais entregues; a obra pode ter começado (ver a instância).
	DELIVERED,
	## Nenhum dos materiais que faltam está disponível.
	NO_MATERIALS,
	## Materiais completos, mas a área está ocupada agora (CON-007): a obra espera.
	BLOCKED,
	## A estrutura não está esperando materiais.
	NOT_PLANNED,
}

var grid := BuildGrid.new()
## Callable(cell: Vector2i) -> BuildGrid.PlacementError: o que ocupa a célula fora da grade
## (atores, montes no chão). A sessão liga; sem ele, só a grade é conferida.
var obstruction: Callable
var _registry: DefinitionRegistry
var _buildings: Dictionary[String, BuildingInstance] = {}
var _load_overflow: Array[Dictionary] = []
## Até onde o relógio já entregou o tempo à base.
var _now: float = 0.0
## Ponto de descanso escolhido pelo jogador (CMB-006): cama ou fogueira pronta, ou "".
var rest_point_id: String = ""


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
		var definition := get_definition(definition_id)
		instance.state = BuildingInstance.State.PLANNED
		_buildings[instance.id] = instance
		result.instance = instance
		if definition.cost.is_empty():
			_start_building(instance, definition)
		building_added.emit(instance)
	return result


## Entrega à obra planejada o que houver dos materiais que faltam (CON-006, CON-008). Com tudo
## entregue, a área é conferida de novo (CON-007) e a obra começa.
func deliver(instance_id: String, provider: MaterialProvider) -> DeliveryStatus:
	var instance := get_building(instance_id)
	if instance == null or instance.state != BuildingInstance.State.PLANNED:
		return DeliveryStatus.NOT_PLANNED
	var definition := get_definition(instance.definition_id)
	var missing := instance.missing(definition)
	var any := false
	for item_id: StringName in missing:
		var taken := provider.take(item_id, missing[item_id])
		if taken > 0:
			instance.delivered[item_id] = int(instance.delivered.get(item_id, 0)) + taken
			any = true
	if not instance.missing(definition).is_empty():
		if any:
			building_changed.emit(instance)
		return DeliveryStatus.DELIVERED if any else DeliveryStatus.NO_MATERIALS
	if not _start_building(instance, definition):
		if any:
			building_changed.emit(instance)
		return DeliveryStatus.BLOCKED
	return DeliveryStatus.DELIVERED


## Começa a obra (materiais completos). Recusa, sem mudar o estado, se a área tiver alguém ou
## itens em cima agora (CON-007).
func _start_building(instance: BuildingInstance, definition: BuildingDefinition) -> bool:
	if obstruction.is_valid():
		for cell: Vector2i in grid.get_occupied_cells(instance.id):
			if obstruction.call(cell) != BuildGrid.PlacementError.NONE:
				return false
	if definition.build_seconds <= 0.0:
		_complete(instance, definition)
		return true
	instance.state = BuildingInstance.State.BUILDING
	instance.complete_at = _now + definition.build_seconds
	building_changed.emit(instance)
	return true


func _complete(instance: BuildingInstance, definition: BuildingDefinition) -> void:
	instance.paid = not definition.cost.is_empty()
	instance.state = BuildingInstance.State.COMPLETE
	instance.delivered.clear()
	instance.complete_at = 0.0
	instance.storage = _new_storage(definition)
	building_changed.emit(instance)


## O que volta ao desfazer a estrutura (CON-006): obra não pronta devolve tudo o que foi
## entregue; pronta devolve a parte de demolição do custo, arredondada para baixo por item.
func refund_for(instance_id: String) -> Array[ItemStack]:
	var stacks: Array[ItemStack] = []
	var instance := get_building(instance_id)
	if instance == null:
		return stacks
	var amounts: Dictionary[StringName, int] = {}
	if instance.is_complete() and not instance.paid:
		return stacks
	if instance.is_complete():
		var settings := _registry.get_definition(CONSTRUCTION_SETTINGS_ID) as ConstructionSettings
		var share := settings.demolish_refund if settings != null else 0.0
		for amount: ItemAmount in get_definition(instance.definition_id).cost:
			amounts[amount.item_id] = floori(amount.count * share)
	else:
		amounts = instance.delivered.duplicate()
	for item_id: StringName in amounts:
		if amounts[item_id] > 0:
			stacks.append(ItemStack.new(item_id, amounts[item_id]))
	return stacks


# --- Relógio (TMP-005) --------------------------------------------------------------------------

func advance_time(_from_seconds: float, to_seconds: float) -> void:
	_now = to_seconds
	var ids: Array[String] = _buildings.keys()
	ids.sort()
	for instance_id: String in ids:
		var instance := _buildings[instance_id]
		if instance.state == BuildingInstance.State.BUILDING and instance.complete_at <= to_seconds + WorldClock.EPSILON:
			_complete(instance, get_definition(instance.definition_id))


## Próximo instante em que uma obra termina, para o relógio não atravessá-lo.
func next_time_boundary(after_seconds: float) -> float:
	var next := INF
	for instance: BuildingInstance in _buildings.values():
		if instance.state == BuildingInstance.State.BUILDING and instance.complete_at > after_seconds:
			next = minf(next, instance.complete_at)
	return next


## Sincroniza o instante atual (a sessão chama ao carregar ou começar, antes de o relógio andar).
func set_now(seconds: float) -> void:
	_now = seconds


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
	if rest_point_id == instance_id:
		rest_point_id = ""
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


## Se o jogador interage com a estrutura: obra não pronta (entregar materiais, ver o andamento)
## ou estrutura pronta com função (guardar, fabricar, descansar).
func is_interactable(instance: BuildingInstance) -> bool:
	if not instance.is_complete():
		return true
	var definition := get_definition(instance.definition_id)
	return instance.storage != null or definition.crafting_station or definition.rest_point


## Escolhe o ponto de descanso (descansar numa cama ou fogueira pronta). Recusa outras estruturas.
func set_rest_point(instance_id: String) -> bool:
	var instance := get_building(instance_id)
	if instance == null or not instance.is_complete() or not get_definition(instance.definition_id).rest_point:
		return false
	rest_point_id = instance_id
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
	var data := {"version": SAVE_VERSION, "buildings": entries}
	if not rest_point_id.is_empty():
		data["rest_point_id"] = rest_point_id
	return data


## Confere o save sem alterar o estado atual: estrutura, definições existentes e ocupação possível.
func validate_save_data(data: Dictionary) -> Error:
	if not data.get("buildings") is Array:
		return ERR_INVALID_DATA
	if data.has("rest_point_id") and not data["rest_point_id"] is String:
		return ERR_INVALID_DATA
	var trial := grid.duplicate_terrain()
	var seen: Dictionary[String, bool] = {}
	for entry: Variant in data["buildings"]:
		if not BuildingInstance.is_valid_save_data(entry):
			return ERR_INVALID_DATA
		var instance := BuildingInstance.from_save_data(entry as Dictionary)
		if seen.has(instance.id) or get_definition(instance.definition_id) == null:
			return ERR_INVALID_DATA
		for item_id: StringName in instance.delivered:
			if not _registry.get_definition(item_id) is ItemDefinition:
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
		if instance.is_complete():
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
	rest_point_id = str(data.get("rest_point_id", ""))
	if not _buildings.has(rest_point_id):
		rest_point_id = ""
	buildings_reset.emit()
	return OK
