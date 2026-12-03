class_name DefinitionRegistry
extends RefCounted
## Carrega, valida e resolve definições de dados por ID (GER-003, GER-007).
##
## A validação tem duas etapas: cada definição se confere sozinha ao ser registrada, e depois de
## carregar tudo `resolve_references()` confere as referências entre elas. Uma definição com
## referência quebrada sai do registro, e as que dependiam dela também (em cascata).
## Usado pelo autoload `DataRegistry`; testável isoladamente.

var _definitions: Dictionary[StringName, GameDefinition] = {}
var _sources: Dictionary[StringName, String] = {}

## Problemas encontrados no carregamento. Vazio quando tudo é válido.
var errors: PackedStringArray = PackedStringArray()


## Registra uma definição. Recusa definições inválidas ou com ID repetido.
func register(definition: GameDefinition, source: String = "") -> bool:
	if definition == null:
		errors.append("%s: recurso não é uma GameDefinition" % source)
		return false
	var problems := definition.validate()
	if not problems.is_empty():
		for problem: String in problems:
			errors.append("%s: %s" % [source, problem])
		return false
	if _definitions.has(definition.id):
		errors.append("%s: id '%s' duplicado (já definido em %s)" % [source, definition.id, _sources[definition.id]])
		return false
	_definitions[definition.id] = definition
	_sources[definition.id] = source
	return true


## Carrega recursivamente todos os `.tres` e `.res` de uma pasta e confere as referências.
func load_directory(path: String) -> void:
	_load_files(path)
	resolve_references()


## Etapa 2: confere as referências de todas as definições registradas. Remove as inválidas até
## não sobrar nenhuma referência quebrada. Devolve quantas foram removidas.
func resolve_references() -> int:
	var removed := 0
	var changed := true
	while changed:
		changed = false
		for definition_id: StringName in _sorted_ids():
			var problems := _definitions[definition_id].validate_references(self)
			if problems.is_empty():
				continue
			for problem: String in problems:
				errors.append("%s: id '%s': %s" % [_sources[definition_id], definition_id, problem])
			_definitions.erase(definition_id)
			_sources.erase(definition_id)
			removed += 1
			changed = true
	return removed


## Etapa 1, recursiva. Em builds exportados os arquivos aparecem com o sufixo `.remap`.
func _load_files(path: String) -> void:
	var dir := DirAccess.open(path)
	if dir == null:
		return
	var files: PackedStringArray = dir.get_files()
	files.sort()
	for file_name: String in files:
		var resource_name := file_name.trim_suffix(".remap")
		if not (resource_name.ends_with(".tres") or resource_name.ends_with(".res")):
			continue
		var resource_path := path.path_join(resource_name)
		register(load(resource_path) as GameDefinition, resource_path)
	var subdirs: PackedStringArray = dir.get_directories()
	subdirs.sort()
	for subdir: String in subdirs:
		_load_files(path.path_join(subdir))


func has_definition(definition_id: StringName) -> bool:
	return _definitions.has(definition_id)


## Devolve a definição ou `null` se o ID não existir.
func get_definition(definition_id: StringName) -> GameDefinition:
	return _definitions.get(definition_id) as GameDefinition


## Devolve todas as definições de uma categoria, ordenadas por ID.
func get_all(category: String) -> Array[GameDefinition]:
	var result: Array[GameDefinition] = []
	for definition_id: StringName in _sorted_ids():
		if String(definition_id).begins_with(category + "."):
			result.append(_definitions[definition_id])
	return result


func count() -> int:
	return _definitions.size()


## IDs em ordem alfabética (StringName ordena por endereço, não por texto).
func _sorted_ids() -> Array[StringName]:
	var ids: Array[StringName] = _definitions.keys()
	ids.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	return ids
