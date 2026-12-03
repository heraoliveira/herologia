class_name ItemTransfer
extends RefCounted
## Transferências entre o inventário e o chão que precisam ser atômicas (INV-003, INV-007, COL-005).


## Larga no chão a pilha inteira de um espaço do inventário. Se o chão recusar, a pilha volta ao
## mesmo espaço: nada se perde nem se duplica.
static func drop_from_inventory(inventory: Inventory, index: int, items: WorldItems, region_id: StringName, cell: Vector2i) -> bool:
	var stack := inventory.get_slot(index)
	if stack == null:
		return false
	var taken := inventory.take(index, stack.count)
	if items.drop(region_id, cell, [taken] as Array[ItemStack]).is_empty():
		inventory.put(index, taken)
		return false
	return true
