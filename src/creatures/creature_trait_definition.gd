class_name CreatureTraitDefinition
extends GameDefinition
## Família, origem ou capacidade de criatura (CRI-004): listas em dados, nunca fixas no código.
## O tipo do traço é a categoria do ID (`family.`, `origin.` ou `capability.`).

const KINDS: Array[String] = ["family", "origin", "capability"]

@export_enum("family", "origin", "capability") var trait_kind: String = "family"
@export var name_key: String = ""


func get_category() -> String:
	return trait_kind


func _validate_fields() -> PackedStringArray:
	var problems := PackedStringArray()
	if not trait_kind in KINDS:
		problems.append("trait_kind desconhecido: %s" % trait_kind)
	if name_key.is_empty():
		problems.append("name_key vazio (GER-006)")
	return problems
