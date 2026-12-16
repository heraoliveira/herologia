class_name AttackRunner
extends RefCounted
## Andamento de um golpe (CMB-004, CMB-010): preparo → golpe → recuperação, e a recarga de cada
## ataque. Os custos (CMB-002) são pagos por quem começa: sem recurso, o golpe não acontece.
## Lógica pura, avançada pelo dono a cada quadro.

var current: AttackDefinition = null
var _elapsed: float = 0.0
var _struck: bool = false
var _time: float = 0.0
var _ready_at: Dictionary[StringName, float] = {}


func is_busy() -> bool:
	return current != null


func cooldown_left(attack: AttackDefinition) -> float:
	return maxf(float(_ready_at.get(attack.id, 0.0)) - _time, 0.0)


func can_start(attack: AttackDefinition) -> bool:
	return attack != null and not is_busy() and cooldown_left(attack) <= 0.0


## Começa o golpe, pagando os custos em `pools` (Vigor e Energia). Devolve se começou.
func start(attack: AttackDefinition, pools: ResourcePools) -> bool:
	if not can_start(attack):
		return false
	if pools.get_value(ResourcePools.Pool.VIGOR) < attack.vigor_cost or pools.get_value(ResourcePools.Pool.ENERGY) < attack.energy_cost:
		return false
	pools.spend(ResourcePools.Pool.VIGOR, attack.vigor_cost)
	pools.spend(ResourcePools.Pool.ENERGY, attack.energy_cost)
	current = attack
	_elapsed = 0.0
	_struck = false
	_ready_at[attack.id] = _time + attack.cooldown_seconds
	return true


## Interrompe (derrota, esquiva não interrompe). A recarga continua contando.
func cancel() -> void:
	current = null


## Avança o tempo. Devolve o ataque no quadro em que o golpe acerta (fim do preparo), senão null.
func update(delta: float) -> AttackDefinition:
	_time += delta
	if current == null:
		return null
	_elapsed += delta
	var hit: AttackDefinition = null
	if not _struck and _elapsed >= current.windup_seconds:
		_struck = true
		hit = current
	if _elapsed >= current.total_seconds():
		current = null
	return hit
