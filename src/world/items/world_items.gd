class_name WorldItems
extends RefCounted
## Itens deixados no chão (COL-004 a COL-006): estado real do jogo, não efeito visual.
##
## - Itens no chão ficam em montes, um por célula: o que cai numa célula com monte entra nele,
##   seguindo as regras de pilha (INV-001) e mantendo o estado de cada item (INV-005).
## - Recolher passa ao inventário o que couber; o resto continua no monte (INV-003).
## - Nada some sozinho (MUN-007): um monte só deixa de existir quando fica vazio.

signal pile_changed(pile_id: String)
signal pile_removed(pile_id: String)

const SAVE_KEY := "world_items"
const SAVE_VERSION := 1

var _registry: DefinitionRegistry
var _settings: InventorySettings
## id → {"region_id": StringName, "cell": Vector2i, "stacks": Array[ItemStack]}
var _piles: Dictionary[String, Dictionary] = {}


func _init(registry: DefinitionRegistry, inventory_settings: InventorySettings) -> void:
	_registry = registry
	_settings = inventory_settings


func get_pile_ids(region_id: StringName) -> Array[String]:
	var ids: Array[String] = []
	for pile_id: String in _piles:
		if _piles[pile_id]["region_id"] == region_id:
			ids.append(pile_id)
	ids.sort()
	return ids


func has_pile(pile_id: String) -> bool:
	return _piles.has(pile_id)


func get_cell(pile_id: String) -> Vector2i:
	return _piles[pile_id]["cell"]


## Cópias das pilhas de um monte (a apresentação não mexe no estado).
func get_stacks(pile_id: String) -> Array[ItemStack]:
	var copies: Array[ItemStack] = []
	if _piles.has(pile_id):
		for stack: ItemStack in _piles[pile_id]["stacks"]:
			copies.append(stack.copy())
	return copies


func find_pile_at(region_id: StringName, cell: Vector2i) -> String:
	for pile_id: String in get_pile_ids(region_id):
		if _piles[pile_id]["cell"] == cell:
			return pile_id
	return ""


## Deixa pilhas no chão de uma célula. Devolve o ID do monte, ou "" (sem mudar nada) se alguma
## pilha não for válida. `id_source` permite IDs determinísticos em testes e migrações.
func drop(region_id: StringName, cell: Vector2i, stacks: Array[ItemStack], id_source: Callable = InstanceId.generate) -> String:
	if stacks.is_empty():
		return ""
	for stack: ItemStack in stacks:
		if stack == null or stack.count < 1 or _registry.get_definition(stack.item_id) == null:
			return ""
	var pile_id := find_pile_at(region_id, cell)
	if pile_id.is_empty():
		pile_id = id_source.call()
		_piles[pile_id] = {"region_id": region_id, "cell": cell, "stacks": [] as Array[ItemStack]}
	var pile_stacks: Array[ItemStack] = _piles[pile_id]["stacks"]
	for stack: ItemStack in stacks:
		_merge_into(pile_stacks, stack.copy())
	pile_changed.emit(pile_id)
	return pile_id


## Passa ao inventário o que couber, na ordem das pilhas. Devolve quantas unidades passaram.
func pick_up(pile_id: String, inventory: Inventory) -> int:
	if not _piles.has(pile_id):
		return 0
	var pile_stacks: Array[ItemStack] = _piles[pile_id]["stacks"]
	var moved := 0
	var kept: Array[ItemStack] = []
	for stack: ItemStack in pile_stacks:
		var remainder := inventory.add(stack)
		moved += stack.count - (remainder.count if remainder != null else 0)
		if remainder != null:
			kept.append(remainder)
	if moved == 0:
		return 0
	if kept.is_empty():
		_piles.erase(pile_id)
		pile_removed.emit(pile_id)
	else:
		_piles[pile_id]["stacks"] = kept
		pile_changed.emit(pile_id)
	return moved


func _merge_into(pile_stacks: Array[ItemStack], stack: ItemStack) -> void:
	var limit := _settings.stack_limit(_registry.get_definition(stack.item_id) as ItemDefinition)
	if not stack.has_state():
		for existing: ItemStack in pile_stacks:
			if stack.count == 0:
				return
			if existing.can_merge_with(stack) and existing.count < limit:
				var moved := mini(limit - existing.count, stack.count)
				existing.count += moved
				stack.count -= moved
	while stack.count > 0:
		var part := mini(limit, stack.count)
		pile_stacks.append(ItemStack.new(stack.item_id, part, stack.durability, stack.instance_id))
		stack.count -= part


func to_save_data() -> Dictionary:
	var piles: Array = []
	var ids: Array[String] = _piles.keys()
	ids.sort()
	for pile_id: String in ids:
		var pile := _piles[pile_id]
		var stacks: Array = []
		for stack: ItemStack in pile["stacks"]:
			stacks.append(stack.to_save_data())
		piles.append({"id": pile_id, "region_id": String(pile["region_id"]), "cell": SaveCodec.vector2i_to_data(pile["cell"]), "stacks": stacks})
	return {"version": SAVE_VERSION, "piles": piles}


func validate_save_data(data: Dictionary) -> Error:
	if not data.get("piles") is Array:
		return ERR_INVALID_DATA
	var ids: Dictionary[String, bool] = {}
	var places: Dictionary[String, bool] = {}
	for entry: Variant in data["piles"]:
		if not entry is Dictionary:
			return ERR_INVALID_DATA
		var pile := entry as Dictionary
		if not pile.get("id") is String or not InstanceId.is_valid(pile["id"]) or ids.has(pile["id"]):
			return ERR_INVALID_DATA
		if not pile.get("region_id") is String or not _registry.get_definition(StringName(pile["region_id"])) is RegionDefinition:
			return ERR_INVALID_DATA
		if not SaveCodec.is_vector2i(pile.get("cell")) or not pile.get("stacks") is Array or (pile["stacks"] as Array).is_empty():
			return ERR_INVALID_DATA
		var place := "%s@%s" % [pile["region_id"], str(pile["cell"])]
		if places.has(place):
			return ERR_INVALID_DATA
		places[place] = true
		ids[pile["id"]] = true
		for stack: Variant in pile["stacks"]:
			if not ItemStack.is_valid_save_data(stack, _registry):
				return ERR_INVALID_DATA
	return OK


## IDs de instância dos itens com estado no chão (validação entre módulos, GER-003).
static func instance_ids_in(data: Dictionary) -> Array[String]:
	var ids: Array[String] = []
	for pile: Variant in data.get("piles", []):
		if pile is Dictionary:
			ids.append_array(Inventory.instance_ids_in({"slots": (pile as Dictionary).get("stacks", [])}))
	return ids


func load_save_data(data: Dictionary) -> Error:
	var error := validate_save_data(data)
	if error != OK:
		return error
	for pile_id: String in _piles.keys():
		pile_removed.emit(pile_id)
	_piles.clear()
	for pile: Dictionary in data["piles"]:
		var stacks: Array[ItemStack] = []
		for stack: Dictionary in pile["stacks"]:
			var definition := _registry.get_definition(StringName(stack["item_id"])) as ItemDefinition
			stacks.append_array(ItemStack.normalized(stack, definition, _settings.stack_limit(definition)))
		_piles[pile["id"]] = {"region_id": StringName(pile["region_id"]), "cell": SaveCodec.data_to_vector2i(pile["cell"]), "stacks": stacks}
		pile_changed.emit(pile["id"])
	return OK
