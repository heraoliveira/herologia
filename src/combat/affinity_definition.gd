class_name AffinityDefinition
extends GameDefinition
## Afinidade de combate (CMB-007): só um identificador com nome e símbolo. Nenhuma afinidade é
## escrita no código; a tabela de multiplicadores fica em `AffinityChart`.

@export var name_key: String = ""
## Símbolo curto mostrado junto da cor (ACE-005).
@export var symbol: String = ""
@export var color: Color = Color.WHITE


func get_category() -> String:
	return "affinity"


func _validate_fields() -> PackedStringArray:
	var problems := PackedStringArray()
	if name_key.is_empty():
		problems.append("name_key vazio (GER-006)")
	if symbol.is_empty():
		problems.append("symbol vazio: a afinidade não pode depender só da cor (ACE-005)")
	return problems
