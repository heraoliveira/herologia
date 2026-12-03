class_name ResourceDefinition
extends GameDefinition
## Um recurso coletável do mundo (§2.3, COL-001 a COL-003).

## Chave de tradução do nome (GER-006).
@export var name_key: String = ""
## Arte gerada em assets/generated/resources/ (ADR 0014).
@export var art_name: String = ""
## O que a coleta entrega, de uma vez, ao terminar.
@export var drops: Array[ItemAmount] = []
## Ferramenta exigida (vazio = nenhuma) e nível mínimo (COL-002).
@export var required_tool_type: StringName = &""
@export_range(0, 10, 1) var required_tool_tier: int = 0
## Desgaste da ferramenta por ação (INV-005).
@export_range(0, 100, 1) var tool_wear: int = 1
## Ações necessárias para terminar a coleta e intervalo mínimo entre ações (segundos de jogo).
@export_range(1, 100, 1) var actions_required: int = 3
@export_range(0.05, 10.0, 0.05) var action_seconds: float = 0.6
## Coleta pesada: a Força acelera (PRG-002).
@export var heavy: bool = false
## Horas de jogo até voltar (COL-003). Zero: não volta.
@export_range(0.0, 720.0, 0.5) var regen_hours: float = 24.0


func get_category() -> String:
	return "resource"


func _validate_fields() -> PackedStringArray:
	var problems := PackedStringArray()
	if name_key.is_empty():
		problems.append("name_key vazio (GER-006)")
	if art_name.is_empty():
		problems.append("art_name vazio")
	if drops.is_empty():
		problems.append("drops vazio: a coleta precisa entregar algo")
	if required_tool_type == &"" and required_tool_tier != 0:
		problems.append("required_tool_tier sem required_tool_type")
	if required_tool_type != &"" and required_tool_tier < 1:
		problems.append("required_tool_tier precisa ser >= 1 quando há ferramenta")
	for index: int in drops.size():
		if drops[index] == null or drops[index].count < 1:
			problems.append("drops[%d] inválido" % index)
	return problems


## Etapa 2: os itens entregues existem e a ferramenta exigida existe em algum item (GER-007).
func validate_references(registry: DefinitionRegistry) -> PackedStringArray:
	var problems := PackedStringArray()
	for index: int in drops.size():
		var problem := check_reference(registry, drops[index].item_id, "item", "drops[%d].item_id" % index)
		if not problem.is_empty():
			problems.append(problem)
	if required_tool_type != &"":
		var found := false
		for definition: GameDefinition in registry.get_all("item"):
			var item := definition as ItemDefinition
			if item.tool_type == required_tool_type and item.tool_tier >= required_tool_tier:
				found = true
		if not found:
			problems.append("required_tool_type = '%s' (nível %d): nenhuma ferramenta existente atende" % [required_tool_type, required_tool_tier])
	return problems
