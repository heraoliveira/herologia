class_name Equipment
extends RefCounted
## Espaços de equipamento (INV-004): arma principal, arma secundária, cabeça, corpo, pernas e
## dois acessórios. Cada item só entra no espaço do tipo dele. Os modificadores dos itens
## equipados chegam ao personagem pela sessão (PRG-010), sem dependência direta entre módulos.

signal changed()

enum Slot { MAIN_HAND, OFF_HAND, HEAD, BODY, LEGS, ACCESSORY_1, ACCESSORY_2 }

const SAVE_KEY := "equipment"
const SAVE_VERSION := 1
const SLOT_KEYS: Array[String] = ["main_hand", "off_hand", "head", "body", "legs", "accessory_1", "accessory_2"]

var _registry: DefinitionRegistry
var _items: Dictionary[int, ItemStack] = {}


func _init(registry: DefinitionRegistry) -> void:
	_registry = registry


func get_item(slot: Slot) -> ItemStack:
	return _items.get(slot)


## Espaços onde um item pode entrar.
func slots_for(definition: ItemDefinition) -> Array[Slot]:
	match definition.equip_slot:
		ItemDefinition.EquipSlot.MAIN_HAND:
			return [Slot.MAIN_HAND]
		ItemDefinition.EquipSlot.OFF_HAND:
			return [Slot.OFF_HAND]
		ItemDefinition.EquipSlot.HEAD:
			return [Slot.HEAD]
		ItemDefinition.EquipSlot.BODY:
			return [Slot.BODY]
		ItemDefinition.EquipSlot.LEGS:
			return [Slot.LEGS]
		ItemDefinition.EquipSlot.ACCESSORY:
			return [Slot.ACCESSORY_1, Slot.ACCESSORY_2]
	return []


## Equipa o item de um espaço do inventário no espaço indicado. O que estava equipado volta ao
## mesmo espaço do inventário. Nada muda se o item não servir ali.
func equip_from(inventory: Inventory, index: int, slot: Slot) -> bool:
	var stack := inventory.get_slot(index)
	if stack == null:
		return false
	var definition := _registry.get_definition(stack.item_id) as ItemDefinition
	if definition == null or not slot in slots_for(definition):
		return false
	var previous: ItemStack = _items.get(slot)
	var taken := inventory.take(index, 1)
	if previous != null:
		inventory.put(index, previous)
	_items[slot] = taken
	changed.emit()
	return true


## Devolve o item do espaço ao inventário. Falha sem mudar nada se o inventário estiver cheio.
func unequip_to(inventory: Inventory, slot: Slot) -> bool:
	var stack: ItemStack = _items.get(slot)
	if stack == null or inventory.fit_count(stack) < 1:
		return false
	inventory.add(stack)
	_items.erase(slot)
	changed.emit()
	return true


## Modificadores dos itens equipados que estão inteiros (com durabilidade zero não valem, INV-005).
func get_modifiers() -> Array[StatModifier]:
	var result: Array[StatModifier] = []
	for slot: int in _items:
		var stack: ItemStack = _items[slot]
		var definition := _registry.get_definition(stack.item_id) as ItemDefinition
		if definition != null and not stack.is_broken():
			result.append_array(definition.modifiers)
	return result


## Arma principal equipada e utilizável, ou `null` (quebrada não conta, INV-005).
func get_weapon() -> ItemStack:
	var weapon := get_item(Slot.MAIN_HAND)
	return weapon if weapon != null and not weapon.is_broken() else null


## Tira de cada item equipado a fração da durabilidade máxima, para cima e no mínimo 1 (CMB-006).
func wear_all(fraction_of_max: float) -> void:
	for slot: int in _items:
		var stack := _items[slot]
		if stack == null or not stack.has_state():
			continue
		var definition := _registry.get_definition(stack.item_id) as ItemDefinition
		var loss := maxi(ceili(definition.max_durability * fraction_of_max), 1)
		stack.durability = maxi(stack.durability - loss, 0)
	changed.emit()


func to_save_data() -> Dictionary:
	var slots := {}
	for slot: int in _items:
		slots[SLOT_KEYS[slot]] = _items[slot].to_save_data()
	return {"version": SAVE_VERSION, "slots": slots}


func validate_save_data(data: Dictionary) -> Error:
	if not data.get("slots") is Dictionary:
		return ERR_INVALID_DATA
	for key: Variant in data["slots"]:
		var slot := SLOT_KEYS.find(str(key))
		var entry: Variant = data["slots"][key]
		if slot < 0 or not ItemStack.is_valid_save_data(entry, _registry):
			return ERR_INVALID_DATA
		var definition := _registry.get_definition(StringName((entry as Dictionary)["item_id"])) as ItemDefinition
		if not slot in slots_for(definition):
			return ERR_INVALID_DATA
	return OK


## IDs de instância dos itens equipados (validação entre módulos, GER-003).
static func instance_ids_in(data: Dictionary) -> Array[String]:
	var ids: Array[String] = []
	var slots: Variant = data.get("slots", {})
	if slots is Dictionary:
		for entry: Variant in (slots as Dictionary).values():
			if entry is Dictionary and (entry as Dictionary).get("instance_id") is String:
				ids.append((entry as Dictionary)["instance_id"])
	return ids


func load_save_data(data: Dictionary) -> Error:
	var error := validate_save_data(data)
	if error != OK:
		return error
	_items.clear()
	for key: Variant in data["slots"]:
		var entry := data["slots"][key] as Dictionary
		var definition := _registry.get_definition(StringName(entry["item_id"])) as ItemDefinition
		_items[SLOT_KEYS.find(str(key))] = ItemStack.normalized(entry, definition, 1)[0]
	changed.emit()
	return OK
