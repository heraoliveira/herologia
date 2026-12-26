class_name NewGameSettings
extends GameDefinition
## O que uma partida nova recebe: região inicial e itens iniciais. Também usado pela migração
## de saves da F1, que ganham o mesmo começo (PER-002).

@export var region_id: StringName = &""
@export var starting_items: Array[ItemAmount] = []
## Criaturas que começam vinculadas ao jogador (espécies), na equipe (CRI-005).
@export var starting_creatures: Array[StringName] = []


func get_category() -> String:
	return "config"


## Etapa 1: entradas vazias são recusadas aqui, antes de qualquer referência ser seguida (GER-007).
func _validate_fields() -> PackedStringArray:
	var problems := PackedStringArray()
	if region_id == &"":
		problems.append("region_id vazio")
	for index: int in starting_items.size():
		if starting_items[index] == null or starting_items[index].item_id == &"" or starting_items[index].count < 1:
			problems.append("starting_items[%d] vazio ou sem item" % index)
	return problems


## Etapa 2: a região e os itens iniciais existem (GER-007).
func validate_references(registry: DefinitionRegistry) -> PackedStringArray:
	var problems := PackedStringArray()
	var problem := check_reference(registry, region_id, "region", "region_id")
	if not problem.is_empty():
		problems.append(problem)
	for index: int in starting_items.size():
		problem = check_reference(registry, starting_items[index].item_id, "item", "starting_items[%d].item_id" % index)
		if not problem.is_empty():
			problems.append(problem)
	for index: int in starting_creatures.size():
		problem = check_reference(registry, starting_creatures[index], "species", "starting_creatures[%d]" % index)
		if not problem.is_empty():
			problems.append(problem)
	if problems.is_empty() and not _starting_items_fit(registry):
		problems.append("os itens iniciais não cabem no inventário inicial (INV-003)")
	return problems


## Os itens iniciais cabem no inventário de uma partida nova: nada se perde em silêncio.
func _starting_items_fit(registry: DefinitionRegistry) -> bool:
	var settings := registry.get_definition(NewGameState.INVENTORY_SETTINGS_ID) as InventorySettings
	if settings == null:
		return false
	var trial := Inventory.new(registry, settings)
	for grant: ItemAmount in starting_items:
		for stack: ItemStack in ItemStack.create(registry.get_definition(grant.item_id) as ItemDefinition, grant.count, func() -> String: return "0".repeat(32)):
			if trial.add(stack) != null:
				return false
	return true
