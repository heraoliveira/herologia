extends Node
## Autoload `DataRegistry`: carrega e valida todas as definições de `res://data` ao iniciar.
## Ver docs/ARQUITETURA.md, seções 6 e 9.


var registry := DefinitionRegistry.new()


## Carrega ao entrar na árvore (antes da cena principal entrar), para a partida poder começar
## no `_enter_tree` dela.
func _enter_tree() -> void:
	registry.load_directory(DataRegistryPaths.DATA_ROOT)
	for problem: String in registry.errors:
		push_error("DataRegistry: " + problem)


func get_definition(definition_id: StringName) -> GameDefinition:
	return registry.get_definition(definition_id)


func get_all(category: String) -> Array[GameDefinition]:
	return registry.get_all(category)
