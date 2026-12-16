class_name Crafting
extends RefCounted
## Fabricação manual (PRD-004): confere os ingredientes no provedor (inventário e baús, CON-008),
## tira todos ou nenhum e entrega o resultado. O que não couber no inventário volta para quem
## chamou pôr no chão (COL-004): nada se perde.

enum Status { CRAFTED, MISSING_INGREDIENTS, UNKNOWN_RECIPE }

const MESSAGE_KEYS: Dictionary = {
	Status.CRAFTED: "craft.done",
	Status.MISSING_INGREDIENTS: "craft.error.missing",
	Status.UNKNOWN_RECIPE: "craft.error.unknown",
}


class Result:
	var status: Status = Status.UNKNOWN_RECIPE
	## Pilhas do resultado que não couberam no inventário.
	var overflow: Array[ItemStack] = []


static func craft(registry: DefinitionRegistry, recipe_id: StringName, provider: MaterialProvider, inventory: Inventory, id_source: Callable = InstanceId.generate) -> Result:
	var result := Result.new()
	var recipe := registry.get_definition(recipe_id) as RecipeDefinition
	if recipe == null:
		return result
	var needed := recipe.ingredient_map()
	if not provider.has_all(needed):
		result.status = Status.MISSING_INGREDIENTS
		return result
	for item_id: StringName in needed:
		var taken := provider.take(item_id, needed[item_id])
		assert(taken == needed[item_id], "ingrediente conferido não saiu inteiro")
	var definition := registry.get_definition(recipe.result_id) as ItemDefinition
	for stack: ItemStack in ItemStack.create(definition, recipe.result_count, id_source):
		var remainder := inventory.add(stack)
		if remainder != null:
			result.overflow.append(remainder)
	result.status = Status.CRAFTED
	return result
