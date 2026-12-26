class_name Combatant
extends RefCounted
## Quem participa do combate (CMB-003): o mesmo formato para jogador, companheiras e criaturas
## selvagens. A posição e a invulnerabilidade vêm de quem o registra (a cena); Vida e números
## vêm dos componentes compartilhados.

enum Side { PLAYER, WILD }

var id: String
var side: Side
var pools: ResourcePools
var affinities: Array[StringName] = []
## Callable() -> Vector2: ponto de chão atual, em tela.
var position: Callable
## Callable(stat: StringName) -> float: poder (physical_power, magic_power) e defesa.
var stat: Callable
## Callable() -> bool: esquivando (invulnerável), descansando etc.
var untouchable: Callable = func() -> bool: return false


func _init(combatant_id: String, combatant_side: int, resource_pools: ResourcePools, position_of: Callable, stat_of: Callable) -> void:
	id = combatant_id
	side = combatant_side as Side
	pools = resource_pools
	position = position_of
	stat = stat_of


func is_defeated() -> bool:
	return pools.is_depleted()
