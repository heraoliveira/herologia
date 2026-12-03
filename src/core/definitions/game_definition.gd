class_name GameDefinition
extends Resource
## Base de toda definição estática de dados (GER-002, GER-003).
##
## Definições são imutáveis durante o jogo. O que muda pertence às instâncias.

const ID_PATTERN := "^[a-z][a-z0-9_]*\\.[a-z][a-z0-9_]*$"

## Identificador estável no formato `categoria.nome` (GER-003).
@export var id: StringName = &""


## Categoria exigida no prefixo do ID. Subclasses sobrescrevem.
func get_category() -> String:
	return ""


## Devolve os problemas encontrados; vazio quando a definição é válida.
func validate() -> PackedStringArray:
	var problems := PackedStringArray()
	var regex := RegEx.create_from_string(ID_PATTERN)
	if regex.search(String(id)) == null:
		problems.append("id '%s' fora do formato categoria.nome" % id)
	elif not get_category().is_empty() and not String(id).begins_with(get_category() + "."):
		problems.append("id '%s' deveria começar com '%s.'" % [id, get_category()])
	problems.append_array(_validate_fields())
	return problems


## Validações específicas de cada tipo de definição (etapa 1: só a própria definição).
func _validate_fields() -> PackedStringArray:
	return PackedStringArray()


## Etapa 2 da validação: referências a outras definições, conferidas depois que todas foram
## carregadas. Subclasses sobrescrevem e usam `check_reference`. Devolve os problemas.
func validate_references(_registry: DefinitionRegistry) -> PackedStringArray:
	return PackedStringArray()


## Confere uma referência: precisa existir e ser da categoria esperada. Devolve "" se estiver
## certa, ou a mensagem com o campo, o ID citado e o que se esperava.
static func check_reference(registry: DefinitionRegistry, referenced_id: StringName, category: String, field: String) -> String:
	if referenced_id == &"":
		return "%s vazio (esperava um ID de %s)" % [field, category]
	if not String(referenced_id).begins_with(category + "."):
		return "%s = '%s' não é da categoria %s" % [field, referenced_id, category]
	if not registry.has_definition(referenced_id):
		return "%s = '%s' não existe" % [field, referenced_id]
	return ""
