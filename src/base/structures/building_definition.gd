class_name BuildingDefinition
extends GameDefinition
## Definição de uma estrutura construível (§2.7 e §3.3).

## Chave de tradução do nome (GER-006).
@export var name_key: String = ""
## Área ocupada em células, na orientação 0 (CON-001).
@export var footprint: Vector2i = Vector2i.ONE
## Nome da arte gerada em assets/generated/buildings/ (ADR 0014), com as quatro rotações (CON-004).
@export var art_name: String = ""
## Se a estrutura bloqueia luz (LightOccluder2D).
@export var occludes_light: bool = true
## Espaços de armazenamento (baú, INV-009). Zero: a estrutura não guarda itens.
@export_range(0, 200, 1) var storage_slots: int = 0


func get_category() -> String:
	return "building"


func _validate_fields() -> PackedStringArray:
	var problems := PackedStringArray()
	if footprint.x < 1 or footprint.y < 1:
		problems.append("footprint precisa ter pelo menos 1 × 1")
	if name_key.is_empty():
		problems.append("name_key vazio (GER-006)")
	if art_name.is_empty():
		problems.append("art_name vazio: toda rotação precisa de representação visual (CON-004)")
	return problems
