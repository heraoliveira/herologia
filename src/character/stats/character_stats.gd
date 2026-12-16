class_name CharacterStats
extends RefCounted
## Atributos, valores derivados e recursos do personagem (PRG-002, PRG-007 a PRG-011, CMB-002).
##
## Todo cálculo fica aqui; a cena só pergunta valores e pede gastos. Modificadores chegam por
## fonte (equipamento, efeitos) e são aplicados sempre na mesma ordem (PRG-010). É consumidor do
## relógio do mundo: regenera e encerra efeitos pelo intervalo recebido (TMP-005).

signal changed()

## Recursos do personagem (CMB-002).
enum Pool { LIFE, VIGOR, ENERGY }

const SAVE_KEY := "character"
const SAVE_VERSION := 1
const ATTRIBUTES: Array[StringName] = [&"strength", &"agility", &"vitality", &"intelligence", &"spirit"]
const DERIVED: Array[StringName] = [
	&"life_max", &"vigor_max", &"energy_max", &"life_regen", &"vigor_regen", &"energy_regen",
	&"move_speed", &"gather_speed", &"heavy_gather_speed", &"physical_power", &"magic_power",
	&"craft_speed", &"capture_bonus", &"affinity_gain", &"effect_resistance",
]
const RESOURCE_KEYS: Array[String] = ["life", "vigor", "energy"]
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
var _current: Array[float] = [0.0, 0.0, 0.0]
## Instante (tempo do mundo) até onde o personagem recebeu tempo.
var _now: float = 0.0
var _vigor_regen_resume_at: float = 0.0
## Fonte → modificadores permanentes enquanto a fonte existir (ex.: "equipment").
var _sources: Dictionary[String, Array] = {}
## Efeitos com duração: {source, modifiers, expires_at, negative}.
var _effects: Array[Dictionary] = []
## Valores finais já calculados. São lidos a cada quadro (velocidade, HUD) e só mudam quando
## atributos, fontes ou efeitos mudam: `_invalidate` limpa o cache nesses pontos.
var _stat_cache: Dictionary[StringName, float] = {}


## Se `stat` é um atributo ou um valor derivado (alvos válidos de modificadores, PRG-010).
static func is_stat(stat: StringName) -> bool:
	return stat in ATTRIBUTES or stat in DERIVED


func _init(character_settings: CharacterSettings) -> void:
	settings = character_settings
	for attribute: StringName in ATTRIBUTES:
		_attributes[attribute] = settings.attribute_base
	unspent_points = settings.starting_unspent_points
	for resource: int in 3:
		_current[resource] = get_stat(RESOURCE_MAX[resource])


## Dados de save de um personagem novo, com recursos cheios (partida nova e migração).
static func initial_save_data(character_settings: CharacterSettings, now: float) -> Dictionary:
	var stats := CharacterStats.new(character_settings)
	stats._now = now
	stats._vigor_regen_resume_at = now
	return stats.to_save_data()


# --- Atributos e derivados ---------------------------------------------------------------

func get_invested(attribute: StringName) -> int:
	return _attributes[attribute]


## Valor final de qualquer estatística, com modificadores (PRG-008, PRG-010).
func get_stat(stat: StringName) -> float:
	if _stat_cache.has(stat):
		return _stat_cache[stat]
	var value: float
	if stat in ATTRIBUTES:
		value = clampf(_apply(stat, float(_attributes[stat])), settings.attribute_min, settings.attribute_max)
	else:
		value = _apply(stat, _formula(stat))
		if stat in MULTIPLIERS:
			value = maxf(value, MULTIPLIER_FLOOR)
		elif stat == &"effect_resistance":
			value = clampf(value, 0.0, settings.effect_resistance_cap)
		else:
			value = maxf(value, 0.0)
	_stat_cache[stat] = value
	return value


func _invalidate() -> void:
	_stat_cache.clear()


## Investe um ponto num atributo (PRG-011). Falha sem mudar nada se não houver ponto ou o
## atributo estiver no máximo.
func invest(attribute: StringName) -> bool:
	if not attribute in ATTRIBUTES or unspent_points <= 0 or _attributes[attribute] >= settings.attribute_max:
		return false
	_attributes[attribute] += 1
	unspent_points -= 1
	_invalidate()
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
	assert(false, "estatística desconhecida: %s" % stat)
	return 0.0


## (base + soma dos fixos) × (1 + soma dos percentuais) (PRG-010).
func _apply(stat: StringName, base: float) -> float:
	var flat := 0.0
	var percent := 0.0
	for list: Array in _modifier_lists():
		for modifier: StatModifier in list:
			if modifier.stat != stat:
				continue
			if modifier.mode == StatModifier.Mode.FLAT:
				flat += modifier.value
			else:
				percent += modifier.value
	return (base + flat) * (1.0 + percent)


## As listas de modificadores ativas (fontes e efeitos), sem copiar os modificadores.
func _modifier_lists() -> Array[Array]:
	var lists: Array[Array] = []
	lists.assign(_sources.values())
	for effect: Dictionary in _effects:
		lists.append(effect["modifiers"])
	return lists


# --- Modificadores e efeitos --------------------------------------------------------------

## Troca os modificadores de uma fonte permanente (ex.: equipamento). Lista vazia remove a fonte.
func set_source_modifiers(source: String, modifiers: Array[StatModifier]) -> void:
	if modifiers.is_empty():
		_sources.erase(source)
	else:
		_sources[source] = modifiers.duplicate()
	_invalidate()
	_clamp_pools()
	changed.emit()


## Aplica um efeito com duração em segundos de jogo (PRG-010). Efeitos negativos duram menos
## conforme a resistência da Vitalidade. Um efeito com a mesma fonte é renovado, não somado.
func add_effect(source: String, modifiers: Array[StatModifier], duration: float, negative: bool) -> void:
	if duration <= 0.0 or modifiers.is_empty():
		return
	remove_effect(source)
	var effective := duration * (1.0 - get_stat(&"effect_resistance")) if negative else duration
	_effects.append({"source": source, "modifiers": modifiers.duplicate(), "expires_at": _now + effective, "negative": negative})
	_invalidate()
	_clamp_pools()
	changed.emit()


func remove_effect(source: String) -> bool:
	for index: int in _effects.size():
		if _effects[index]["source"] == source:
			_effects.remove_at(index)
			_invalidate()
			_clamp_pools()
			changed.emit()
			return true
	return false


func has_effect(source: String) -> bool:
	return _effects.any(func(effect: Dictionary) -> bool: return effect["source"] == source)


# --- Recursos ---------------------------------------------------------------------------

func get_resource(resource: Pool) -> float:
	return minf(_current[resource], get_stat(RESOURCE_MAX[resource]))


## Gasta um valor fixo (ação). Sem o suficiente, a ação não acontece e nada muda (CMB-002).
func spend(resource: Pool, amount: float) -> bool:
	if amount < 0.0 or get_resource(resource) < amount:
		return false
	_current[resource] = get_resource(resource) - amount
	if resource == Pool.VIGOR and amount > 0.0:
		_vigor_regen_resume_at = _now + settings.vigor_regen_delay
	changed.emit()
	return true


## Gasto contínuo (correr): consome até `amount` e devolve se havia algum recurso para gastar.
func drain(resource: Pool, amount: float) -> bool:
	var available := get_resource(resource)
	if available <= 0.0:
		return false
	return spend(resource, minf(amount, available))


## Se um máximo caiu (equipamento tirado, efeito encerrado), o valor atual passa a valer no
## máximo o novo máximo e não volta sozinho se o máximo subir de novo (PRG-009).
func _clamp_pools() -> void:
	for resource: int in 3:
		_current[resource] = minf(_current[resource], get_stat(RESOURCE_MAX[resource]))


## Restaura um recurso até o máximo (consumíveis, descanso).
func restore(resource: Pool, amount: float) -> void:
	if amount > 0.0:
		_current[resource] = minf(get_resource(resource) + amount, get_stat(RESOURCE_MAX[resource]))
		changed.emit()


# --- Tempo (consumidor do WorldClock) -----------------------------------------------------

func advance_time(from_seconds: float, to_seconds: float) -> void:
	var elapsed := maxf(to_seconds - from_seconds, 0.0)
	for resource: int in 3:
		var duration := elapsed
		if resource == Pool.VIGOR:
			duration = maxf(to_seconds - maxf(from_seconds, _vigor_regen_resume_at), 0.0)
		var regen := get_stat(RESOURCE_REGEN[resource]) * duration
		_current[resource] = minf(get_resource(resource) + regen, get_stat(RESOURCE_MAX[resource]))
	_now = to_seconds
	var before := _effects.size()
	var remaining: Array[Dictionary] = []
	for effect: Dictionary in _effects:
		if float(effect["expires_at"]) > _now + WorldClock.EPSILON:
			remaining.append(effect)
	_effects = remaining
	if _effects.size() != before:
		_invalidate()
		_clamp_pools()
	if _effects.size() != before or elapsed > 0.0:
		changed.emit()


## O fim de um efeito é um instante de mudança: a regeneração antes e depois dele difere.
func next_time_boundary(after: float) -> float:
	var earliest := INF
	for effect: Dictionary in _effects:
		var expires := float(effect["expires_at"])
		if expires > after + WorldClock.EPSILON:
			earliest = minf(earliest, expires)
	return earliest


# --- Save --------------------------------------------------------------------------------

func to_save_data() -> Dictionary:
	var attributes := {}
	for attribute: StringName in ATTRIBUTES:
		attributes[String(attribute)] = _attributes[attribute]
	var resources := {}
	for resource: int in 3:
		resources[RESOURCE_KEYS[resource]] = _current[resource]
	var effects: Array = []
	for effect: Dictionary in _effects:
		var modifiers: Array = []
		for modifier: StatModifier in effect["modifiers"]:
			modifiers.append(modifier.to_save_data())
		effects.append({"source": effect["source"], "negative": effect["negative"], "expires_at": effect["expires_at"], "modifiers": modifiers})
	return {
		"version": SAVE_VERSION, "attributes": attributes, "unspent_points": unspent_points,
		"resources": resources, "now": _now, "vigor_regen_resume_at": _vigor_regen_resume_at, "effects": effects,
	}


func validate_save_data(data: Dictionary) -> Error:
	if not data.get("attributes") is Dictionary or not data.get("resources") is Dictionary or not data.get("effects") is Array:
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
	for key: String in RESOURCE_KEYS:
		var value: Variant = (data["resources"] as Dictionary).get(key)
		if not SaveCodec.is_number(value) or float(value) < 0.0:
			return ERR_INVALID_DATA
	for key: String in ["now", "vigor_regen_resume_at"]:
		if not SaveCodec.is_number(data.get(key)) or float(data[key]) < 0.0:
			return ERR_INVALID_DATA
	for effect: Variant in data["effects"]:
		if not effect is Dictionary:
			return ERR_INVALID_DATA
		var entry := effect as Dictionary
		if not entry.get("source") is String or not entry.get("negative") is bool or not SaveCodec.is_number(entry.get("expires_at")) or not entry.get("modifiers") is Array:
			return ERR_INVALID_DATA
		for modifier: Variant in entry["modifiers"]:
			if not StatModifier.is_valid_save_data(modifier):
				return ERR_INVALID_DATA
	return OK


func load_save_data(data: Dictionary) -> Error:
	var error := validate_save_data(data)
	if error != OK:
		return error
	for attribute: StringName in ATTRIBUTES:
		_attributes[attribute] = int(data["attributes"][String(attribute)])
	unspent_points = int(data["unspent_points"])
	for resource: int in 3:
		_current[resource] = float(data["resources"][RESOURCE_KEYS[resource]])
	_now = float(data["now"])
	_vigor_regen_resume_at = float(data["vigor_regen_resume_at"])
	_effects.clear()
	for entry: Dictionary in data["effects"]:
		var modifiers: Array[StatModifier] = []
		for modifier: Dictionary in entry["modifiers"]:
			modifiers.append(StatModifier.from_save_data(modifier))
		_effects.append({"source": entry["source"], "modifiers": modifiers, "expires_at": float(entry["expires_at"]), "negative": entry["negative"]})
	_invalidate()
	_clamp_pools()
	changed.emit()
	return OK
