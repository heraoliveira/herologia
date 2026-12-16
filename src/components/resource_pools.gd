class_name ResourcePools
extends RefCounted
## Vida, Vigor e Energia (CMB-002), compartilhados por personagem, criaturas e inimigos (CMB-003).
## Os máximos e a regeneração vêm do dono (Callables), que aplica atributos e modificadores; aqui
## ficam os valores atuais e as regras de gasto, regeneração e corte (PRG-009).

signal changed()

enum Pool { LIFE, VIGOR, ENERGY }

const KEYS: Array[String] = ["life", "vigor", "energy"]

## Callable(pool: int) -> float: máximo atual.
var _max_of: Callable
## Callable(pool: int) -> float: regeneração por segundo de jogo.
var _regen_of: Callable
## Segundos sem regenerar Vigor depois de gastá-lo (CMB-008).
var vigor_regen_delay: float = 0.0
var _current: Array[float] = [0.0, 0.0, 0.0]
var _vigor_regen_resume_at: float = 0.0
## Até onde os recursos receberam tempo.
var now: float = 0.0


func _init(max_of: Callable, regen_of: Callable) -> void:
	_max_of = max_of
	_regen_of = regen_of
	fill()


## Todos os recursos no máximo (partida nova, criatura nova, reaparecimento).
func fill() -> void:
	for pool: int in 3:
		_current[pool] = _max_of.call(pool)
	changed.emit()


func get_value(pool: int) -> float:
	return minf(_current[pool], _max_of.call(pool))


func get_max(pool: int) -> float:
	return _max_of.call(pool)


## Gasta um valor fixo (ação). Sem o suficiente, a ação não acontece e nada muda (CMB-002).
func spend(pool: int, amount: float) -> bool:
	if amount < 0.0 or get_value(pool) < amount:
		return false
	_current[pool] = get_value(pool) - amount
	if pool == Pool.VIGOR and amount > 0.0:
		_vigor_regen_resume_at = now + vigor_regen_delay
	changed.emit()
	return true


## Gasto contínuo (correr): consome até `amount` e devolve se havia algum recurso para gastar.
func drain(pool: int, amount: float) -> bool:
	var available := get_value(pool)
	if available <= 0.0:
		return false
	return spend(pool, minf(amount, available))


## Restaura até o máximo (consumíveis, descanso).
func restore(pool: int, amount: float) -> void:
	if amount > 0.0:
		_current[pool] = minf(get_value(pool) + amount, _max_of.call(pool))
		changed.emit()


## Tira Vida por dano (nunca abaixo de zero). Devolve a Vida que restou.
func take_damage(amount: float) -> float:
	_current[Pool.LIFE] = maxf(get_value(Pool.LIFE) - maxf(amount, 0.0), 0.0)
	changed.emit()
	return _current[Pool.LIFE]


func is_depleted() -> bool:
	return get_value(Pool.LIFE) <= 0.0


## Se um máximo caiu, o valor atual passa a valer no máximo o novo máximo (PRG-009).
func clamp_to_max() -> void:
	for pool: int in 3:
		_current[pool] = minf(_current[pool], _max_of.call(pool))


## Regenera pelo intervalo do relógio (TMP-005). Sem Vida, nada regenera (derrotado).
func regenerate(from_seconds: float, to_seconds: float) -> void:
	now = to_seconds
	if is_depleted():
		return
	var elapsed := maxf(to_seconds - from_seconds, 0.0)
	for pool: int in 3:
		var duration := elapsed
		if pool == Pool.VIGOR:
			duration = maxf(to_seconds - maxf(from_seconds, _vigor_regen_resume_at), 0.0)
		_current[pool] = minf(get_value(pool) + float(_regen_of.call(pool)) * duration, _max_of.call(pool))
	if elapsed > 0.0:
		changed.emit()


func to_save_data() -> Dictionary:
	var values := {}
	for pool: int in 3:
		values[KEYS[pool]] = _current[pool]
	return {"resources": values, "vigor_regen_resume_at": _vigor_regen_resume_at}


static func is_valid_save_data(data: Dictionary) -> bool:
	if not data.get("resources") is Dictionary or not SaveCodec.is_number(data.get("vigor_regen_resume_at")) or float(data["vigor_regen_resume_at"]) < 0.0:
		return false
	for key: String in KEYS:
		var value: Variant = (data["resources"] as Dictionary).get(key)
		if not SaveCodec.is_number(value) or float(value) < 0.0:
			return false
	return true


func load_save_data(data: Dictionary) -> void:
	for pool: int in 3:
		_current[pool] = float(data["resources"][KEYS[pool]])
	_vigor_regen_resume_at = float(data["vigor_regen_resume_at"])
	clamp_to_max()
	changed.emit()
