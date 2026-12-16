class_name RecipeDefinition
extends GameDefinition
## Receita de fabricação manual (PRD-001, PRD-004): ingredientes e resultado em dados.
## No protótipo a fabricação é imediata, numa estrutura pronta que seja bancada.

## Ingredientes, só itens sem estado próprio (tirados por quantidade do MaterialProvider).
@export var ingredients: Array[ItemAmount] = []
## Item fabricado e quantidade.
@export var result_id: StringName = &""
@export_range(1, 99, 1) var result_count: int = 1


func get_category() -> String:
	return "recipe"


func _validate_fields() -> PackedStringArray:
	var problems := PackedStringArray()
	if ingredients.is_empty():
		problems.append("receita sem ingredientes")
	var seen: Dictionary[StringName, bool] = {}
	for index: int in ingredients.size():
		var amount := ingredients[index]
		if amount == null or amount.item_id == &"" or amount.count < 1:
			problems.append("ingredients[%d] vazio ou sem item" % index)
		elif seen.has(amount.item_id):
			problems.append("ingredients[%d]: item repetido" % index)
		else:
			seen[amount.item_id] = true
	if result_id == &"":
		problems.append("result_id vazio")
	return problems


## Etapa 2: ingredientes e resultado existem; ingredientes sem estado; um resultado com estado
## sai um por vez (GER-007, INV-001).
func validate_references(registry: DefinitionRegistry) -> PackedStringArray:
	var problems := PackedStringArray()
	for index: int in ingredients.size():
		var problem := check_reference(registry, ingredients[index].item_id, "item", "ingredients[%d].item_id" % index)
		if not problem.is_empty():
			problems.append(problem)
		elif (registry.get_definition(ingredients[index].item_id) as ItemDefinition).has_state():
			problems.append("ingredients[%d]: item com estado não serve de ingrediente" % index)
	var result_problem := check_reference(registry, result_id, "item", "result_id")
	if not result_problem.is_empty():
		problems.append(result_problem)
	elif (registry.get_definition(result_id) as ItemDefinition).has_state() and result_count != 1:
		problems.append("resultado com estado precisa de result_count 1")
	return problems


func ingredient_map() -> Dictionary[StringName, int]:
	var amounts: Dictionary[StringName, int] = {}
	for amount: ItemAmount in ingredients:
		amounts[amount.item_id] = amount.count
	return amounts
