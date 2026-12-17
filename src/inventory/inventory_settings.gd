class_name InventorySettings
extends GameDefinition
## Parâmetros do inventário (INV-001, INV-002). Valores provisórios (PD-05).

@export_range(1, 200, 1) var slot_count: int = 30
@export_range(1, 999, 1) var material_stack_limit: int = 99
@export_range(1, 999, 1) var consumable_stack_limit: int = 20


func get_category() -> String:
	return "config"


## Limite de pilha de um item. Itens com estado nunca empilham.
func stack_limit(definition: ItemDefinition) -> int:
	if definition.has_state():
		return 1
	match definition.kind:
		ItemDefinition.Kind.MATERIAL:
			return material_stack_limit
		ItemDefinition.Kind.CONSUMABLE, ItemDefinition.Kind.DEVICE:
			return consumable_stack_limit
		ItemDefinition.Kind.QUEST:
			# Itens de missão não ocupam espaços: ficam com as missões (INV-006).
			return 0
	return 1
