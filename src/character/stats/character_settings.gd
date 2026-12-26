class_name CharacterSettings
extends GameDefinition
## Parâmetros dos atributos, dos valores derivados e de Vida, Vigor e Energia do personagem
## (PRG-002, PRG-007 a PRG-011, CMB-002, CMB-008). Todos provisórios (PD-05): a estrutura das
## fórmulas é a regra; os números são ajustados no balanceamento sem mudar código.

@export_group("Atributos")
## Valor inicial de cada atributo e referência das fórmulas (um atributo neste valor não dá bônus).
@export_range(1, 100, 1) var attribute_base: int = 5
@export_range(1, 100, 1) var attribute_min: int = 1
@export_range(1, 100, 1) var attribute_max: int = 50
## Pontos para investir ganhos a cada nível (o sistema de níveis entra na F8).
@export_range(0, 20, 1) var points_per_level: int = 3
@export_range(0, 50, 1) var starting_unspent_points: int = 0

@export_group("Vida, Vigor e Energia")
@export var life_base: float = 80.0
@export var life_per_vitality: float = 10.0
@export var vigor_base: float = 50.0
@export var vigor_per_vitality: float = 4.0
@export var vigor_per_agility: float = 3.0
@export var energy_base: float = 40.0
@export var energy_per_spirit: float = 8.0

@export_group("Regeneração (por segundo de jogo)")
@export var life_regen_base: float = 0.5
@export var life_regen_per_vitality: float = 0.1
@export var vigor_regen_base: float = 15.0
@export var vigor_regen_per_agility: float = 1.0
## Segundos sem regenerar Vigor depois de gastá-lo.
@export var vigor_regen_delay: float = 1.0
@export var energy_regen_base: float = 0.4
@export var energy_regen_per_spirit: float = 0.12

@export_group("Bônus por ponto acima da referência")
## Velocidade de movimento por ponto de Agilidade, com teto (P-04).
@export var move_speed_per_agility: float = 0.01
@export var move_speed_cap: float = 0.15
@export var heavy_gather_per_strength: float = 0.04
@export var physical_power_per_strength: float = 0.04
@export var magic_power_per_intelligence: float = 0.04
@export var craft_speed_per_intelligence: float = 0.03
## Pontos percentuais de chance de captura por ponto de Espírito (CRI-002, F5).
@export var capture_bonus_per_spirit: float = 0.01
@export var affinity_gain_per_spirit: float = 0.02
## Redução da duração de efeitos negativos por ponto de Vitalidade, com teto.
@export var effect_resistance_per_vitality: float = 0.02
@export var effect_resistance_cap: float = 0.5

@export_group("Combate (CMB-001)")
## Defesa sem equipamento; armaduras somam por modificador fixo (mitigação de CMB-001).
@export var defense_base: float = 0.0

@export_group("Interação (COL-007)")
## Alcance para coletar e recolher, em células ao redor da célula do personagem.
@export_range(0, 4, 1) var interaction_reach_cells: int = 1

@export_group("Custos de Vigor (CMB-008)")
@export var sprint_vigor_per_second: float = 10.0
@export var dodge_vigor_cost: float = 20.0
@export var block_vigor_cost: float = 10.0
@export var charged_attack_vigor_cost: float = 25.0


func get_category() -> String:
	return "config"


func _validate_fields() -> PackedStringArray:
	var problems := PackedStringArray()
	if not (attribute_min <= attribute_base and attribute_base <= attribute_max):
		problems.append("attribute_base fora de [attribute_min, attribute_max]")
	for field: String in ["life_base", "vigor_base", "energy_base"]:
		if float(get(field)) <= 0.0:
			problems.append("%s precisa ser maior que zero" % field)
	for field: String in ["life_per_vitality", "vigor_per_vitality", "vigor_per_agility", "energy_per_spirit",
			"life_regen_base", "life_regen_per_vitality", "vigor_regen_base", "vigor_regen_per_agility",
			"vigor_regen_delay", "energy_regen_base", "energy_regen_per_spirit", "move_speed_per_agility",
			"move_speed_cap", "heavy_gather_per_strength", "physical_power_per_strength",
			"magic_power_per_intelligence", "craft_speed_per_intelligence", "capture_bonus_per_spirit",
			"affinity_gain_per_spirit", "effect_resistance_per_vitality", "sprint_vigor_per_second",
			"dodge_vigor_cost", "block_vigor_cost", "charged_attack_vigor_cost"]:
		if float(get(field)) < 0.0:
			problems.append("%s negativo" % field)
	if effect_resistance_cap < 0.0 or effect_resistance_cap >= 1.0:
		problems.append("effect_resistance_cap precisa ficar em [0, 1)")
	return problems
