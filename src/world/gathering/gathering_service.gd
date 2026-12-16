class_name GatheringService
extends RefCounted
## Sequência de coleta (COL-001 a COL-004): confere ferramenta e intervalo, registra a ação,
## desgasta a ferramenta e, na última ação, entrega o resultado. O que não cabe no inventário
## cai no chão, na célula do recurso. Nenhum item se perde ou duplica: o recurso só é marcado
## como coletado depois que todas as pilhas estão no inventário ou no chão.

enum Status { PROGRESS, COMPLETED, UNAVAILABLE, TOO_SOON, NEEDS_TOOL, DELIVERY_FAILED }

## Chaves de tradução de cada resultado (GER-006).
const MESSAGE_KEYS := {
	Status.PROGRESS: "",
	Status.COMPLETED: "gather.completed",
	Status.UNAVAILABLE: "gather.error.unavailable",
	Status.TOO_SOON: "",
	Status.NEEDS_TOOL: "gather.error.needs_tool",
	Status.DELIVERY_FAILED: "gather.error.delivery_failed",
}


## Proteção contra velocidade zero vinda de fora (o personagem já limita a sua, PRG-008).
const MIN_SPEED := 0.1


## Resultado de uma ação de coleta.
## Emitido ao terminar uma coleta, por item (o que foi para o chão também conta: foi coletado).
signal gathered(item_id: StringName, count: int)


class Result:
	var status: Status = Status.UNAVAILABLE
	var added_to_inventory: int = 0
	## ID do monte onde caiu o excedente, ou "".
	var dropped_pile_id: String = ""
	var dropped_count: int = 0


var _registry: DefinitionRegistry
var _region: RegionState
var _inventory: Inventory
var _world_items: WorldItems
var _clock: WorldClock
## Callable(heavy: bool) -> float: multiplicador de velocidade de coleta (vem do personagem).
var _speed_of: Callable
var _next_action_at: float = -INF
## IDs de instância das pilhas criadas (testes usam IDs determinísticos).
var id_source: Callable = InstanceId.generate


func _init(registry: DefinitionRegistry, region: RegionState, inventory: Inventory, world_items: WorldItems, clock: WorldClock, speed_of: Callable) -> void:
	_registry = registry
	_region = region
	_inventory = inventory
	_world_items = world_items
	_clock = clock
	_speed_of = speed_of


## Esquece o intervalo entre ações. Ele é estado de momento, fora do save: depois de carregar
## uma partida (que pode voltar no tempo), a próxima ação já pode acontecer.
func reset_cooldown() -> void:
	_next_action_at = -INF


func get_definition(placement_id: StringName) -> ResourceDefinition:
	var placement := _region.region.get_resource_placement(placement_id)
	return _registry.get_definition(placement.resource_id) as ResourceDefinition if placement != null else null


## Uma ação de coleta no recurso posicionado.
func act(placement_id: StringName) -> Result:
	var result := Result.new()
	var definition := get_definition(placement_id)
	if definition == null or not _region.is_available(placement_id):
		return result
	var now := _clock.elapsed_seconds
	if now < _next_action_at:
		result.status = Status.TOO_SOON
		return result
	var tool_index := -1
	if definition.required_tool_type != &"":
		tool_index = _inventory.find_tool(definition.required_tool_type, definition.required_tool_tier)
		if tool_index < 0:
			result.status = Status.NEEDS_TOOL
			return result
	# Tudo o que a entrega usa é conferido antes de mudar qualquer coisa: depois disso a entrega
	# não tem como falhar no meio (o chão aceita qualquer pilha válida).
	for drop: ItemAmount in definition.drops:
		if not _registry.get_definition(drop.item_id) is ItemDefinition:
			push_error("GatheringService: %s entrega item inexistente '%s'" % [definition.id, drop.item_id])
			return result
	var speed := maxf(float(_speed_of.call(definition.heavy)), MIN_SPEED)
	_next_action_at = now + definition.action_seconds / speed
	if tool_index >= 0:
		_inventory.wear(tool_index, definition.tool_wear)
	if _region.add_progress(placement_id) < definition.actions_required:
		result.status = Status.PROGRESS
		return result
	_deliver(placement_id, definition, result)
	return result


## Entrega o resultado. Se o chão recusar o excedente, o inventário volta ao que era antes e o
## recurso continua disponível, com as ações já feitas: nada sai do recurso sem ter para onde ir.
func _deliver(placement_id: StringName, definition: ResourceDefinition, result: Result) -> void:
	var inventory_before := _inventory.to_save_data()
	var leftovers: Array[ItemStack] = []
	for drop: ItemAmount in definition.drops:
		var item := _registry.get_definition(drop.item_id) as ItemDefinition
		for stack: ItemStack in ItemStack.create(item, drop.count, id_source):
			var remainder := _inventory.add(stack)
			result.added_to_inventory += stack.count - (remainder.count if remainder != null else 0)
			if remainder != null:
				leftovers.append(remainder)
	if not leftovers.is_empty():
		var cell := _region.region.get_resource_placement(placement_id).cell
		result.dropped_pile_id = _world_items.drop(_region.region.id, cell, leftovers, id_source)
		if result.dropped_pile_id.is_empty():
			var restored := _inventory.load_save_data(inventory_before)
			push_error("GatheringService: o chão recusou o excedente de %s; inventário restaurado (%s)" % [placement_id, error_string(restored)])
			result.added_to_inventory = 0
			result.status = Status.DELIVERY_FAILED
			return
		for stack: ItemStack in leftovers:
			result.dropped_count += stack.count
	var returns_at := RegionState.NEVER
	if definition.regen_hours > 0.0:
		returns_at = _clock.elapsed_seconds + definition.regen_hours / 24.0 * _clock.settings.day_length_seconds
	_region.deplete(placement_id, returns_at)
	result.status = Status.COMPLETED
	for drop: ItemAmount in definition.drops:
		gathered.emit(drop.item_id, drop.count)
