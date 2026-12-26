class_name ModifierSet
extends RefCounted
## Modificadores de estatísticas por fonte e efeitos com duração (PRG-010, CMB-005), compartilhados
## por personagem, criaturas e inimigos (CMB-003). Quem usa decide as fórmulas; aqui só se soma
## (base + fixos) × (1 + percentuais), sempre na mesma ordem.

signal changed()

## Fonte → modificadores permanentes enquanto a fonte existir (ex.: "equipment").
var _sources: Dictionary[String, Array] = {}
## Efeitos com duração: {source, modifiers, expires_at, negative}.
var _effects: Array[Dictionary] = []


## Troca os modificadores de uma fonte. Lista vazia remove a fonte.
func set_source(source: String, modifiers: Array[StatModifier]) -> void:
	if modifiers.is_empty():
		_sources.erase(source)
	else:
		_sources[source] = modifiers.duplicate()
	changed.emit()


## Aplica um efeito até `expires_at` (tempo do mundo). A mesma fonte renova, não soma.
func add_effect(source: String, modifiers: Array[StatModifier], expires_at: float, negative: bool) -> void:
	_remove(source)
	_effects.append({"source": source, "modifiers": modifiers.duplicate(), "expires_at": expires_at, "negative": negative})
	changed.emit()


func remove_effect(source: String) -> bool:
	if not _remove(source):
		return false
	changed.emit()
	return true


func _remove(source: String) -> bool:
	for index: int in _effects.size():
		if _effects[index]["source"] == source:
			_effects.remove_at(index)
			return true
	return false


func has_effect(source: String) -> bool:
	return _effects.any(func(effect: Dictionary) -> bool: return effect["source"] == source)


## (base + soma dos fixos) × (1 + soma dos percentuais) de todas as fontes e efeitos.
func apply(stat: StringName, base: float) -> float:
	var flat := 0.0
	var percent := 0.0
	for list: Array in _sources.values():
		for modifier: StatModifier in list:
			if modifier.stat == stat:
				if modifier.mode == StatModifier.Mode.FLAT:
					flat += modifier.value
				else:
					percent += modifier.value
	for effect: Dictionary in _effects:
		for modifier: StatModifier in effect["modifiers"]:
			if modifier.stat == stat:
				if modifier.mode == StatModifier.Mode.FLAT:
					flat += modifier.value
				else:
					percent += modifier.value
	return (base + flat) * (1.0 + percent)


## Encerra os efeitos vencidos em `now`. Devolve se algum acabou.
func expire(now: float) -> bool:
	var before := _effects.size()
	_effects = _effects.filter(func(effect: Dictionary) -> bool: return float(effect["expires_at"]) > now + WorldClock.EPSILON)
	if _effects.size() == before:
		return false
	changed.emit()
	return true


## Próximo fim de efeito depois de `after` (instante de mudança para o relógio, TMP-005).
func next_expiry(after: float) -> float:
	var earliest := INF
	for effect: Dictionary in _effects:
		var expires := float(effect["expires_at"])
		if expires > after + WorldClock.EPSILON:
			earliest = minf(earliest, expires)
	return earliest


func effects_to_save_data() -> Array:
	var effects: Array = []
	for effect: Dictionary in _effects:
		var modifiers: Array = []
		for modifier: StatModifier in effect["modifiers"]:
			modifiers.append(modifier.to_save_data())
		effects.append({"source": effect["source"], "negative": effect["negative"], "expires_at": effect["expires_at"], "modifiers": modifiers})
	return effects


static func is_valid_effects_data(data: Variant) -> bool:
	if not data is Array:
		return false
	for effect: Variant in data:
		if not effect is Dictionary:
			return false
		var entry := effect as Dictionary
		if not entry.get("source") is String or not entry.get("negative") is bool or not SaveCodec.is_number(entry.get("expires_at")) or not entry.get("modifiers") is Array:
			return false
		for modifier: Variant in entry["modifiers"]:
			if not StatModifier.is_valid_save_data(modifier):
				return false
	return true


## Troca os efeitos pelos salvos (já validados). As fontes permanentes são do dono.
func load_effects(data: Array) -> void:
	_effects.clear()
	for entry: Dictionary in data:
		var modifiers: Array[StatModifier] = []
		for modifier: Dictionary in entry["modifiers"]:
			modifiers.append(StatModifier.from_save_data(modifier))
		_effects.append({"source": entry["source"], "modifiers": modifiers, "expires_at": float(entry["expires_at"]), "negative": entry["negative"]})
	changed.emit()
