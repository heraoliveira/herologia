class_name CombatSettings
extends GameDefinition
## Tabela de afinidades e parâmetros gerais do combate (CMB-001, CMB-007, CMB-010). Números
## provisórios (PD-05).

## Multiplicadores por par de afinidades. Par ausente vale 1 (neutro).
@export var matchups: Array[AffinityMatchup] = []
## Multiplicador do acerto crítico.
@export_range(1.0, 4.0, 0.05) var critical_multiplier: float = 1.5
## Esquiva: duração do deslocamento, invulnerabilidade e distância em células.
@export_range(0.05, 2.0, 0.01) var dodge_seconds: float = 0.3
@export_range(0.0, 2.0, 0.01) var dodge_invulnerable_seconds: float = 0.25
@export_range(0.0, 6.0, 0.1) var dodge_distance_cells: float = 2.0
## Derrota (CMB-006): fração da durabilidade máxima perdida por item equipado, efeito "Exausto".
@export_range(0.0, 1.0, 0.01) var defeat_durability_loss: float = 0.1
@export var exhausted_modifiers: Array[StatModifier] = []
@export_range(0.0, 3600.0, 1.0) var exhausted_seconds: float = 120.0


func get_category() -> String:
	return "config"


func _validate_fields() -> PackedStringArray:
	var problems := PackedStringArray()
	for index: int in matchups.size():
		if matchups[index] == null or matchups[index].attacker == &"" or matchups[index].defender == &"":
			problems.append("matchups[%d] vazio" % index)
	for index: int in exhausted_modifiers.size():
		if exhausted_modifiers[index] == null or not CharacterStats.is_stat(exhausted_modifiers[index].stat):
			problems.append("exhausted_modifiers[%d] inválido" % index)
	return problems


## A tabela só referencia afinidades existentes (CMB-007).
func validate_references(registry: DefinitionRegistry) -> PackedStringArray:
	var problems := PackedStringArray()
	for index: int in matchups.size():
		for field: String in ["attacker", "defender"]:
			var problem := check_reference(registry, matchups[index].get(field), "affinity", "matchups[%d].%s" % [index, field])
			if not problem.is_empty():
				problems.append(problem)
	return problems


## Produto dos multiplicadores do ataque contra cada afinidade do alvo. Ataque sem afinidade, ou
## alvo sem nenhuma, é Neutro (1).
func affinity_multiplier(attack_affinity: StringName, target_affinities: Array[StringName]) -> float:
	var result := 1.0
	if attack_affinity == &"":
		return result
	for defender: StringName in target_affinities:
		for matchup: AffinityMatchup in matchups:
			if matchup.attacker == attack_affinity and matchup.defender == defender:
				result *= matchup.multiplier
	return result
