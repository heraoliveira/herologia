class_name AttackDefinition
extends GameDefinition
## Um ataque ou habilidade (CMB-001, CMB-004, CMB-010): dano, alcance e tempos em dados. O mesmo
## formato serve ao jogador, às criaturas e aos inimigos (CMB-003).

@export var name_key: String = ""
@export_range(0.0, 500.0, 0.5) var base_damage: float = 5.0
## Estatística que escala o dano (physical_power, magic_power).
@export var power_stat: StringName = &"physical_power"
## Afinidade do golpe; vazio é Neutro (CMB-007).
@export var affinity_id: StringName = &""
## Alcance em células, a partir do ponto de chão de quem ataca, e abertura do arco em graus.
@export_range(0.1, 8.0, 0.05) var reach_cells: float = 1.2
@export_range(10.0, 360.0, 5.0) var arc_degrees: float = 90.0
## Preparo, golpe ativo e recuperação, em segundos.
@export_range(0.0, 3.0, 0.01) var windup_seconds: float = 0.15
@export_range(0.01, 2.0, 0.01) var active_seconds: float = 0.1
@export_range(0.0, 3.0, 0.01) var recovery_seconds: float = 0.25
## Custos (CMB-002) e recarga (CMB-004).
@export_range(0.0, 200.0, 1.0) var vigor_cost: float = 0.0
@export_range(0.0, 200.0, 1.0) var energy_cost: float = 0.0
@export_range(0.0, 120.0, 0.1) var cooldown_seconds: float = 0.0
@export_range(0.0, 1.0, 0.01) var critical_chance: float = 0.05


func get_category() -> String:
	return "attack"


func total_seconds() -> float:
	return windup_seconds + active_seconds + recovery_seconds


func _validate_fields() -> PackedStringArray:
	var problems := PackedStringArray()
	if name_key.is_empty():
		problems.append("name_key vazio (GER-006)")
	if not power_stat in [&"physical_power", &"magic_power"]:
		problems.append("power_stat precisa ser physical_power ou magic_power")
	return problems


func validate_references(registry: DefinitionRegistry) -> PackedStringArray:
	var problems := PackedStringArray()
	if affinity_id != &"":
		var problem := check_reference(registry, affinity_id, "affinity", "affinity_id")
		if not problem.is_empty():
			problems.append(problem)
	return problems
