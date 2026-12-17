class_name CreatureSettings
extends GameDefinition
## Parâmetros das criaturas vinculadas e do vínculo (CRI-001, CRI-002, CRI-005, CRI-011,
## CRI-012). Números provisórios (PD-05, PD-06).

@export_group("Equipe (CRI-005)")
@export_range(1, 6, 1) var team_size: int = 2
@export_group("Crescimento (CRI-001)")
## Aumento de vida, poder e defesa por nível acima do 1.
@export_range(0.0, 1.0, 0.01) var growth_per_level: float = 0.1
## Experiência para passar do nível N para o N+1: N × experience_per_level.
@export_range(1, 1000, 1) var experience_per_level: int = 40
@export_range(1, 100, 1) var max_level: int = 30
## Variação individual dos números da espécie (± fração), sorteada ao vincular.
@export_range(0.0, 0.5, 0.01) var individual_variance: float = 0.1
@export_group("Recursos da criatura")
@export var vigor_max: float = 50.0
@export var vigor_regen: float = 12.0
@export var energy_max: float = 30.0
@export var energy_regen: float = 0.3
## Abaixo desta fração da Vida a criatura derrotada continua descansando (CRI-007).
@export_range(0.0, 1.0, 0.05) var recover_fraction: float = 0.5
@export_group("Vínculo (CRI-002, CRI-012)")
## Teto da chance (só condições especiais da espécie passam dele, CRI-002).
@export_range(0.0, 1.0, 0.01) var bind_ceiling: float = 0.95
## Quanto a vida perdida multiplica a chance: × (1 + k × vida perdida/vida máxima).
@export_range(0.0, 10.0, 0.1) var missing_life_weight: float = 2.0
## Alcance do lançamento do dispositivo, em células.
@export_range(0.5, 8.0, 0.1) var bind_reach_cells: float = 2.5
@export_group("Companheira (CRI-011)")
## Distância mínima para voltar a seguir depois de esperar, e margem somada à distância de chegada.
@export_range(16.0, 1000.0, 1.0) var follow_resume_distance: float = 220.0
@export_range(0.0, 1000.0, 1.0) var follow_resume_margin: float = 120.0


func get_category() -> String:
	return "config"
