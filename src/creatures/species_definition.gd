class_name SpeciesDefinition
extends GameDefinition
## Espécie de criatura (CRI-004, CMB-009, CRI-012): classificação, números de combate, comportamento
## na natureza e vínculo, tudo em dados. Instâncias vinculadas ficam em `CreatureInstance` (CRI-001).

enum Temperament {
	## Ignora o jogador.
	PASSIVE,
	## Foge de quem chega perto.
	TIMID,
	## Ataca quem entra no raio de alerta.
	HOSTILE,
}

@export var name_key: String = ""
@export var art_name: String = ""
@export_group("Classificação (CRI-004)")
@export var family_id: StringName = &""
@export var origin_id: StringName = &"origin.natural"
## 0 (Neutro), 1 ou 2 afinidades de combate (CMB-007).
@export var affinities: Array[StringName] = []
@export var capabilities: Array[StringName] = []
@export_group("Combate (CMB-003, CMB-009)")
@export_range(1.0, 2000.0, 1.0) var life: float = 40.0
@export_range(0.0, 200.0, 1.0) var defense: float = 0.0
@export_range(0.1, 5.0, 0.05) var power: float = 1.0
@export_range(0.0, 20.0, 0.1) var life_regen: float = 0.5
@export var attack_id: StringName = &""
## Velocidade em pixels por segundo (andar).
@export_range(10.0, 300.0, 1.0) var move_speed: float = 60.0
@export var temperament: Temperament = Temperament.PASSIVE
## Raio de alerta e distância máxima de perseguição a partir do ponto de origem, em células.
@export_range(0.0, 20.0, 0.5) var alert_cells: float = 4.0
@export_range(1.0, 40.0, 0.5) var leash_cells: float = 8.0
## O que cai ao ser derrotada na natureza (num monte no chão, COL-005).
@export var drops: Array[ItemAmount] = []
## Experiência que a criatura da equipe ganha ao ajudar a derrotar esta (CRI-001).
@export_range(0, 1000, 1) var experience_reward: int = 10
@export_group("Vínculo (CRI-002, CRI-003, CRI-012)")
@export var bindable: bool = true
## Chance base com a criatura de vida cheia, antes dos bônus.
@export_range(0.0, 1.0, 0.01) var bind_base_chance: float = 0.25
## Chance de fugir depois de uma tentativa que falhou.
@export_range(0.0, 1.0, 0.01) var flee_chance: float = 0.2


func get_category() -> String:
	return "species"


func _validate_fields() -> PackedStringArray:
	var problems := PackedStringArray()
	if name_key.is_empty():
		problems.append("name_key vazio (GER-006)")
	if art_name.is_empty():
		problems.append("art_name vazio")
	if family_id == &"":
		problems.append("espécie sem família (CRI-004)")
	if affinities.size() > 2:
		problems.append("mais de 2 afinidades (CRI-004)")
	if attack_id == &"":
		problems.append("attack_id vazio")
	for index: int in drops.size():
		if drops[index] == null or drops[index].item_id == &"" or drops[index].count < 1:
			problems.append("drops[%d] vazio" % index)
	return problems


func validate_references(registry: DefinitionRegistry) -> PackedStringArray:
	var checks: Array = [[family_id, "family", "family_id"], [origin_id, "origin", "origin_id"], [attack_id, "attack", "attack_id"]]
	for index: int in affinities.size():
		checks.append([affinities[index], "affinity", "affinities[%d]" % index])
	for index: int in capabilities.size():
		checks.append([capabilities[index], "capability", "capabilities[%d]" % index])
	for index: int in drops.size():
		checks.append([drops[index].item_id, "item", "drops[%d].item_id" % index])
	var problems := PackedStringArray()
	for check: Array in checks:
		var problem := check_reference(registry, check[0], check[1], check[2])
		if not problem.is_empty():
			problems.append(problem)
	return problems
