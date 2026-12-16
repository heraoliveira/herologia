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
## Materiais da obra, entregues aos poucos (CON-006). Vazio: a estrutura não custa nada.
@export var cost: Array[ItemAmount] = []
## Tempo de obra, em segundos do relógio do mundo, depois de todos os materiais entregues
## (CON-009). Zero com custo vazio: a estrutura fica pronta ao ser posicionada.
@export_range(0.0, 86400.0, 0.5) var build_seconds: float = 0.0
## Ponto de descanso: o jogador volta aqui ao ser derrotado (CMB-006).
@export var rest_point: bool = false
## Bancada: abre a fabricação (PRD-004).
@export var crafting_station: bool = false
## Emite luz quando pronta (fogueira).
@export var light_source: bool = false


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
	var seen: Dictionary[StringName, bool] = {}
	for index: int in cost.size():
		if cost[index] == null or cost[index].item_id == &"" or cost[index].count < 1:
			problems.append("cost[%d] vazio ou sem item" % index)
		elif seen.has(cost[index].item_id):
			problems.append("cost[%d]: item repetido" % index)
		else:
			seen[cost[index].item_id] = true
	return problems


## Etapa 2: os materiais existem e não têm estado próprio (GER-007, CON-008).
func validate_references(registry: DefinitionRegistry) -> PackedStringArray:
	var problems := PackedStringArray()
	for index: int in cost.size():
		var problem := check_reference(registry, cost[index].item_id, "item", "cost[%d].item_id" % index)
		if not problem.is_empty():
			problems.append(problem)
		elif (registry.get_definition(cost[index].item_id) as ItemDefinition).has_state():
			problems.append("cost[%d]: item com estado não serve de material" % index)
	return problems


## Custo como {item_id: quantidade}.
func cost_map() -> Dictionary[StringName, int]:
	var amounts: Dictionary[StringName, int] = {}
	for amount: ItemAmount in cost:
		amounts[amount.item_id] = amount.count
	return amounts
