class_name CharacterStats
extends RefCounted
## Atributos, valores derivados e recursos do personagem (PRG-002, PRG-007 a PRG-011, CMB-002).
##
## Todo cálculo fica aqui; a cena só pergunta valores e pede gastos. Modificadores e efeitos
## (`ModifierSet`) e Vida, Vigor e Energia (`ResourcePools`) são componentes compartilhados com
## criaturas e inimigos (CMB-003); aqui ficam os atributos e as fórmulas do personagem. É
## consumidor do relógio do mundo: regenera e encerra efeitos pelo intervalo recebido (TMP-005).

signal changed()

## Recursos do personagem (CMB-002), na mesma ordem de ResourcePools.Pool.
enum Pool { LIFE, VIGOR, ENERGY }

const SAVE_KEY := "character"
const SAVE_VERSION := 1
const ATTRIBUTES: Array[StringName] = [&"strength", &"agility", &"vitality", &"intelligence", &"spirit"]
const DERIVED: Array[StringName] = [
	&"life_max", &"vigor_max", &"energy_max", &"life_regen", &"vigor_regen", &"energy_regen",
	&"move_speed", &"gather_speed", &"heavy_gather_speed", &"physical_power", &"magic_power",
	&"craft_speed", &"capture_bonus", &"affinity_gain", &"effect_resistance", &"defense",
]
const RESOURCE_KEYS: Array[String] = ResourcePools.KEYS
const RESOURCE_MAX: Array[StringName] = [&"life_max", &"vigor_max", &"energy_max"]
const RESOURCE_REGEN: Array[StringName] = [&"life_regen", &"vigor_regen", &"energy_regen"]
## Multiplicadores nunca ficam abaixo disto, para nenhum valor zerar por modificadores.
const MULTIPLIER_FLOOR := 0.1
## Estatísticas que são multiplicadores (piso MULTIPLIER_FLOOR).
const MULTIPLIERS: Array[StringName] = [&"move_speed", &"gather_speed", &"heavy_gather_speed", &"physical_power", &"magic_power", &"craft_speed", &"affinity_gain"]

var settings: CharacterSettings
## Pontos investidos em cada atributo (sem modificadores).
var _attributes: Dictionary[StringName, int] = {}
var unspent_points: int = 0
var modifiers := ModifierSet.new()
var pools: ResourcePools
## Valores finais já calculados. São lidos a cada quadro (velocidade, HUD) e só mudam quando
## atributos, fontes ou efeitos mudam: o cache é limpo nesses pontos.
var _stat_cache: Dictionary[StringName, float] = {}


## Se `stat` é um atributo ou um valor derivado (alvos válidos de modificadores, PRG-010).
static func is_stat(stat: StringName) -> bool:
	return stat in ATTRIBUTES or stat in DERIVED


func _init(character_settings: CharacterSettings) -> void:
	settings = character_settings
	for attribute: StringName in ATTRIBUTES:
		_attributes[attribute] = settings.attribute_base
	unspent_points = settings.starting_unspent_points
	pools = ResourcePools.new(func(pool: int) -> float: return get_stat(RESOURCE_MAX[pool]),
		func(pool: int) -> float: return get_stat(RESOURCE_REGEN[pool]))
	pools.vigor_regen_delay = settings.vigor_regen_delay
	modifiers.changed.connect(_on_modifiers_changed)
	pools.changed.connect(changed.emit)


## Dados de save de um personagem novo, com recursos cheios (partida nova e migração).
static func initial_save_data(character_settings: CharacterSettings, now: float) -> Dictionary:
	var stats := CharacterStats.new(character_settings)
	stats.pools.now = now
	stats.pools.load_save_data({"resources": stats.pools.to_save_data()["resources"], "vigor_regen_resume_at": now})
	return stats.to_save_data()


# --- Atributos e derivados ---------------------------------------------------------------

func get_invested(attribute: StringName) -> int:
	return _attributes.get(attribute, 0)


## Valor final de um atributo ou derivado, com modificadores (PRG-010).
func get_stat(stat: StringName) -> float:
	if _stat_cache.has(stat):
		return _stat_cache[stat]
	var value: float
	if stat in ATTRIBUTES:
		value = clampf(modifiers.apply(stat, float(_attributes[stat])), settings.attribute_min, settings.attribute_max)
	else:
		value = modifiers.apply(stat, _formula(stat))
		if stat in MULTIPLIERS:
			value = maxf(value, MULTIPLIER_FLOOR)
		elif stat == &"effect_resistance":
			value = clampf(value, 0.0, settings.effect_resistance_cap)
		else:
			value = maxf(value, 0.0)
	_stat_cache[stat] = value
	return value


func _on_modifiers_changed() -> void:
	_stat_cache.clear()
	pools.clamp_to_max()
	changed.emit()


## Investe um ponto num atributo (PRG-011). Falha sem mudar nada se não houver ponto ou o
## atributo estiver no máximo.
func invest(attribute: StringName) -> bool:
	if not attribute in ATTRIBUTES or unspent_points <= 0 or _attributes[attribute] >= settings.attribute_max:
		return false
	_attributes[attribute] += 1
	unspent_points -= 1
	_stat_cache.clear()
	changed.emit()
	return true


## Pontos ganhos (ao subir de nível, F8).
func grant_points(amount: int) -> void:
	if amount > 0:
		unspent_points += amount
		changed.emit()


func _formula(stat: StringName) -> float:
	var s := settings
	var above := func(attribute: StringName) -> float: return get_stat(attribute) - float(s.attribute_base)
	match stat:
		&"life_max":
			return s.life_base + s.life_per_vitality * get_stat(&"vitality")
		&"vigor_max":
			return s.vigor_base + s.vigor_per_vitality * get_stat(&"vitality") + s.vigor_per_agility * get_stat(&"agility")
		&"energy_max":
			return s.energy_base + s.energy_per_spirit * get_stat(&"spirit")
		&"life_regen":
			return s.life_regen_base + s.life_regen_per_vitality * get_stat(&"vitality")
		&"vigor_regen":
			return s.vigor_regen_base + s.vigor_regen_per_agility * get_stat(&"agility")
		&"energy_regen":
			return s.energy_regen_base + s.energy_regen_per_spirit * get_stat(&"spirit")
		&"move_speed":
			return 1.0 + minf(s.move_speed_per_agility * above.call(&"agility"), s.move_speed_cap)
		&"gather_speed":
			return 1.0
		&"heavy_gather_speed":
			return 1.0 + s.heavy_gather_per_strength * above.call(&"strength")
		&"physical_power":
			return 1.0 + s.physical_power_per_strength * above.call(&"strength")
		&"magic_power":
			return 1.0 + s.magic_power_per_intelligence * above.call(&"intelligence")
		&"craft_speed":
			return 1.0 + s.craft_speed_per_intelligence * above.call(&"intelligence")
		&"capture_bonus":
			return s.capture_bonus_per_spirit * above.call(&"spirit")
		&"affinity_gain":
			return 1.0 + s.affinity_gain_per_spirit * above.call(&"spirit")
		&"effect_resistance":
			return s.effect_resistance_per_vitality * above.call(&"vitality")
		&"defense":
			return s.defense_base
	assert(false, "estatística desconhecida: %s" % stat)
	return 0.0


# --- Modificadores e efeitos --------------------------------------------------------------

## Troca os modificadores de uma fonte permanente (ex.: equipamento). Lista vazia remove a fonte.
func set_source_modifiers(source: String, list: Array[StatModifier]) -> void:
	modifiers.set_source(source, list)


## Aplica um efeito com duração em segundos de jogo (PRG-010). Efeitos negativos duram menos
## conforme a resistência da Vitalidade. Um efeito com a mesma fonte é renovado, não somado.
func add_effect(source: String, list: Array[StatModifier], duration: float, negative: bool) -> void:
	if duration <= 0.0 or list.is_empty():
		return
	var effective := duration * (1.0 - get_stat(&"effect_resistance")) if negative else duration
	modifiers.add_effect(source, list, pools.now + effective, negative)


func remove_effect(source: String) -> bool:
	return modifiers.remove_effect(source)


func has_effect(source: String) -> bool:
	return modifiers.has_effect(source)


# --- Recursos ---------------------------------------------------------------------------

func get_resource(resource: Pool) -> float:
	return pools.get_value(resource)


## Gasta um valor fixo (ação). Sem o suficiente, a ação não acontece e nada muda (CMB-002).
func spend(resource: Pool, amount: float) -> bool:
	return pools.spend(resource, amount)


## Gasto contínuo (correr): consome até `amount` e devolve se havia algum recurso para gastar.
func drain(resource: Pool, amount: float) -> bool:
	return pools.drain(resource, amount)


## Restaura um recurso até o máximo (consumíveis, descanso).
func restore(resource: Pool, amount: float) -> void:
	pools.restore(resource, amount)


# --- Tempo (consumidor do WorldClock) -----------------------------------------------------

func advance_time(from_seconds: float, to_seconds: float) -> void:
	pools.regenerate(from_seconds, to_seconds)
	modifiers.expire(to_seconds)


## O fim de um efeito é um instante de mudança: a regeneração antes e depois dele difere.
func next_time_boundary(after: float) -> float:
	return modifiers.next_expiry(after)


# --- Save --------------------------------------------------------------------------------

func to_save_data() -> Dictionary:
	var attributes := {}
	for attribute: StringName in ATTRIBUTES:
		attributes[String(attribute)] = _attributes[attribute]
	var data := {
		"version": SAVE_VERSION, "attributes": attributes, "unspent_points": unspent_points,
		"now": pools.now, "effects": modifiers.effects_to_save_data(),
	}
	data.merge(pools.to_save_data())
	return data


func validate_save_data(data: Dictionary) -> Error:
	if not data.get("attributes") is Dictionary:
		return ERR_INVALID_DATA
	var attributes := data["attributes"] as Dictionary
	if attributes.size() != ATTRIBUTES.size():
		return ERR_INVALID_DATA
	for attribute: StringName in ATTRIBUTES:
		var value: Variant = attributes.get(String(attribute))
		if not SaveCodec.is_integer(value) or int(value) < settings.attribute_min or int(value) > settings.attribute_max:
			return ERR_INVALID_DATA
	if not SaveCodec.is_integer(data.get("unspent_points")) or int(data["unspent_points"]) < 0:
		return ERR_INVALID_DATA
	if not SaveCodec.is_number(data.get("now")) or float(data["now"]) < 0.0:
		return ERR_INVALID_DATA
	if not ResourcePools.is_valid_save_data(data) or not ModifierSet.is_valid_effects_data(data.get("effects")):
		return ERR_INVALID_DATA
	return OK


func load_save_data(data: Dictionary) -> Error:
	var error := validate_save_data(data)
	if error != OK:
		return error
	for attribute: StringName in ATTRIBUTES:
		_attributes[attribute] = int(data["attributes"][String(attribute)])
	unspent_points = int(data["unspent_points"])
	_stat_cache.clear()
	pools.now = float(data["now"])
	modifiers.load_effects(data["effects"])
	pools.load_save_data(data)
	changed.emit()
	return OK
