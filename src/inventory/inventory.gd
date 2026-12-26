class_name Inventory
extends RefCounted
## Inventário em espaços, sem peso (INV-001 a INV-003, INV-005, INV-007).
##
## Toda operação é atômica: ou acontece inteira, ou devolve o que não coube sem perder nada
## (INV-003, GER-005). A interface só pede operações e mostra o resultado.

signal changed()

const SAVE_KEY := "inventory"
const SAVE_VERSION := 1

var settings: InventorySettings
var _registry: DefinitionRegistry
## Um elemento por espaço: `ItemStack` ou `null`.
var _slots: Array[ItemStack] = []
var _load_overflow: Array[ItemStack] = []


func _init(registry: DefinitionRegistry, inventory_settings: InventorySettings, capacity: int = -1) -> void:
	_registry = registry
	settings = inventory_settings
	_slots.resize(capacity if capacity > 0 else settings.slot_count)


func get_capacity() -> int:
	return _slots.size()


func get_slot(index: int) -> ItemStack:
	return _slots[index] if index >= 0 and index < _slots.size() else null


func get_definition(item_id: StringName) -> ItemDefinition:
	return _registry.get_definition(item_id) as ItemDefinition


## O registro de definições deste inventário (o mesmo da sessão que o criou).
func get_registry() -> DefinitionRegistry:
	return _registry


func stack_limit_of(item_id: StringName) -> int:
	var definition := get_definition(item_id)
	return settings.stack_limit(definition) if definition != null else 0


func count_of(item_id: StringName) -> int:
	var total := 0
	for stack: ItemStack in _slots:
		if stack != null and stack.item_id == item_id:
			total += stack.count
	return total


func free_slot_count() -> int:
	return _slots.count(null)


## Quantas unidades de `stack` caberiam, sem mudar nada.
func fit_count(stack: ItemStack) -> int:
	var limit := stack_limit_of(stack.item_id)
	if limit == 0:
		return 0
	if stack.has_state():
		return mini(stack.count, free_slot_count())
	var room := free_slot_count() * limit
	for slot: ItemStack in _slots:
		if slot != null and slot.can_merge_with(stack):
			room += maxi(limit - slot.count, 0)
	return mini(stack.count, room)


## Adiciona o que couber e devolve o que sobrou (`null` se coube tudo). Nunca perde itens (INV-003).
func add(stack: ItemStack) -> ItemStack:
	var fits := fit_count(stack)
	if fits <= 0:
		return stack.copy()
	var remaining := fits
	var limit := stack_limit_of(stack.item_id)
	if not stack.has_state():
		for slot: ItemStack in _slots:
			if remaining == 0:
				break
			if slot != null and slot.can_merge_with(stack) and slot.count < limit:
				var moved := mini(limit - slot.count, remaining)
				slot.count += moved
				remaining -= moved
	for index: int in _slots.size():
		if remaining == 0:
			break
		if _slots[index] == null:
			var moved := mini(limit, remaining)
			_slots[index] = ItemStack.new(stack.item_id, moved, stack.durability, stack.instance_id)
			remaining -= moved
	changed.emit()
	if fits == stack.count:
		return null
	return ItemStack.new(stack.item_id, stack.count - fits, stack.durability, stack.instance_id)


## Remove `amount` unidades de um item sem estado, ou nada se não houver o suficiente.
func remove_item(item_id: StringName, amount: int) -> bool:
	if amount <= 0 or count_of(item_id) < amount:
		return false
	var remaining := amount
	for index: int in range(_slots.size() - 1, -1, -1):
		var slot := _slots[index]
		if slot == null or slot.item_id != item_id or remaining == 0:
			continue
		var taken := mini(slot.count, remaining)
		slot.count -= taken
		remaining -= taken
		if slot.count == 0:
			_slots[index] = null
	changed.emit()
	return true


## Tira até `amount` unidades de um espaço e devolve a pilha retirada (ou `null`).
func take(index: int, amount: int) -> ItemStack:
	var slot := get_slot(index)
	if slot == null or amount <= 0:
		return null
	var taken := mini(amount, slot.count)
	var result := ItemStack.new(slot.item_id, taken, slot.durability, slot.instance_id)
	slot.count -= taken
	if slot.count == 0:
		_slots[index] = null
	changed.emit()
	return result


## Coloca uma pilha num espaço vazio. Falha sem mudar nada se o espaço estiver ocupado.
func put(index: int, stack: ItemStack) -> bool:
	if index < 0 or index >= _slots.size() or _slots[index] != null or stack == null:
		return false
	if stack.count > stack_limit_of(stack.item_id):
		return false
	_slots[index] = stack
	changed.emit()
	return true


## Move o conteúdo de um espaço para outro: soma se forem o mesmo item sem estado (até o limite),
## senão troca os dois de lugar.
func move(from_index: int, to_index: int) -> bool:
	if from_index == to_index or get_slot(from_index) == null or to_index < 0 or to_index >= _slots.size():
		return false
	var source := _slots[from_index]
	var target := _slots[to_index]
	if target != null and target.can_merge_with(source):
		var moved := mini(stack_limit_of(source.item_id) - target.count, source.count)
		if moved <= 0:
			return false
		target.count += moved
		source.count -= moved
		if source.count == 0:
			_slots[from_index] = null
	else:
		_slots[to_index] = source
		_slots[from_index] = target
	changed.emit()
	return true


## Move o conteúdo de um espaço para um espaço de outro inventário (ex.: o baú), com as mesmas
## regras de `move`: soma se for o mesmo item sem estado (até o limite), senão troca os dois de
## lugar. Os dois inventários usam as mesmas definições e limites (INV-001, INV-007).
func move_to(from_index: int, other: Inventory, to_index: int) -> bool:
	if other == self:
		return move(from_index, to_index)
	var source := get_slot(from_index)
	if source == null or to_index < 0 or to_index >= other.get_capacity():
		return false
	var target := other.get_slot(to_index)
	if target != null and target.can_merge_with(source):
		var moved := mini(other.stack_limit_of(source.item_id) - target.count, source.count)
		if moved <= 0:
			return false
		target.count += moved
		source.count -= moved
		if source.count == 0:
			_slots[from_index] = null
	else:
		other._slots[to_index] = source
		_slots[from_index] = target
	changed.emit()
	other.changed.emit()
	return true


## Transfere um espaço inteiro para outro inventário, seguindo INV-001 e INV-003 nos dois lados
## (INV-007). O que não couber fica onde estava. Devolve quantas unidades passaram.
func transfer_to(index: int, other: Inventory) -> int:
	var slot := get_slot(index)
	if slot == null:
		return 0
	var fits := other.fit_count(slot)
	if fits == 0:
		return 0
	var moved := take(index, fits)
	other.add(moved)
	return fits


## Espaço da melhor ferramenta usável do tipo (maior nível, com durabilidade), ou -1 (COL-002).
func find_tool(tool_type: StringName, min_tier: int) -> int:
	var best := -1
	var best_tier := -1
	for index: int in _slots.size():
		var slot := _slots[index]
		if slot == null or slot.is_broken():
			continue
		var definition := get_definition(slot.item_id)
		if definition != null and definition.tool_type == tool_type and definition.tool_tier >= min_tier and definition.tool_tier > best_tier:
			best = index
			best_tier = definition.tool_tier
	return best


## Desgasta o item de um espaço (INV-005). Com durabilidade zero ele fica inutilizável, mas
## continua no inventário até ser reparado.
func wear(index: int, amount: int) -> bool:
	var slot := get_slot(index)
	if slot == null or not slot.has_state() or amount <= 0:
		return false
	slot.durability = maxi(slot.durability - amount, 0)
	changed.emit()
	return true


func to_save_data() -> Dictionary:
	var slots: Array = []
	for slot: ItemStack in _slots:
		slots.append(slot.to_save_data() if slot != null else null)
	return {"version": SAVE_VERSION, "slots": slots}


## Forma do save. O número de espaços pode ser outro (os dados mudaram, PER-006): o que estava
## salvo é reposto no tamanho atual ao carregar.
func validate_save_data(data: Dictionary) -> Error:
	if not data.get("slots") is Array:
		return ERR_INVALID_DATA
	var seen: Dictionary[String, bool] = {}
	for entry: Variant in data["slots"]:
		if entry == null:
			continue
		if not ItemStack.is_valid_save_data(entry, _registry):
			return ERR_INVALID_DATA
		var id := str((entry as Dictionary).get("instance_id", ""))
		if not id.is_empty():
			if seen.has(id):
				return ERR_INVALID_DATA
			seen[id] = true
	return OK


## IDs de instância dos itens com estado (validação de unicidade entre módulos, GER-003).
static func instance_ids_in(data: Dictionary) -> Array[String]:
	var ids: Array[String] = []
	for entry: Variant in data.get("slots", []):
		if entry is Dictionary and (entry as Dictionary).get("instance_id") is String:
			ids.append((entry as Dictionary)["instance_id"])
	return ids


## Carrega o save. Cada pilha volta ao seu espaço; o que não couber mais (menos espaços, pilha
## acima do limite atual) é somado onde houver lugar, e o que ainda sobrar fica em
## `take_load_overflow` para quem carregou pôr no chão (PER-006, COL-004). Nada se perde.
func load_save_data(data: Dictionary) -> Error:
	var error := validate_save_data(data)
	if error != OK:
		return error
	_slots.fill(null)
	_load_overflow.clear()
	var pending: Array[ItemStack] = []
	var saved := data["slots"] as Array
	for index: int in saved.size():
		if saved[index] == null:
			continue
		var entry := saved[index] as Dictionary
		var definition := get_definition(StringName(entry["item_id"]))
		var stacks := ItemStack.normalized(entry, definition, settings.stack_limit(definition))
		if index < _slots.size():
			_slots[index] = stacks.pop_front()
		pending.append_array(stacks)
	for stack: ItemStack in pending:
		var remainder := add(stack)
		if remainder != null:
			_load_overflow.append(remainder)
	changed.emit()
	return OK


## O que o último carregamento não conseguiu repor (e esquece a lista).
func take_load_overflow() -> Array[ItemStack]:
	var overflow := _load_overflow.duplicate()
	_load_overflow.clear()
	return overflow
