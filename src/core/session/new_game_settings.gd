class_name NewGameSettings
extends GameDefinition
## O que uma partida nova recebe: região inicial e itens iniciais. Também usado pela migração
## de saves da F1, que ganham o mesmo começo (PER-002).

@export var region_id: StringName = &""
@export var starting_items: Array[ItemAmount] = []


func get_category() -> String:
	return "config"


func validate_references(registry: DefinitionRegistry) -> PackedStringArray:
	var problems := PackedStringArray()
	var problem := check_reference(registry, region_id, "region", "region_id")
	if not problem.is_empty():
		problems.append(problem)
	for index: int in starting_items.size():
		problem = check_reference(registry, starting_items[index].item_id, "item", "starting_items[%d].item_id" % index)
		if not problem.is_empty():
			problems.append(problem)
	return problems
