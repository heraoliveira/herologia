class_name CreatureInstance
extends RefCounted
## Uma criatura vinculada (CRI-001): nível, experiência, afinidade com o jogador e números
## individuais, independentes da espécie. Usa os mesmos componentes do personagem (CMB-003):
## `ResourcePools` (Vida, Vigor, Energia) e `ModifierSet` (efeitos como "Exausta").

signal changed()

const INDIVIDUAL_KEYS: Array[String] = ["life", "power", "defense"]

var id: String
var species: SpeciesDefinition
var settings: CreatureSettings
var level: int = 1
var experience: int = 0
## Afinidade com o jogador (CRI-006), de 0 a 100.
var bond: int = 0
## Multiplicadores individuais sorteados ao vincular (CRI-001).
var individual: Dictionary[String, float] = {"life": 1.0, "power": 1.0, "defense": 1.0}
var modifiers := ModifierSet.new()
var pools: ResourcePools
## Derrotada: descansa até recuperar parte da Vida (CRI-007, sem morte permanente).
var resting: bool = false


func _init(instance_id: String, species_definition: SpeciesDefinition, creature_settings: CreatureSettings) -> void:
	id = instance_id
	species = species_definition
	settings = creature_settings
	pools = ResourcePools.new(_max_of, _regen_of)
	modifiers.changed.connect(func() -> void:
		pools.clamp_to_max()
		changed.emit())
	pools.changed.connect(changed.emit)


## Criatura recém-vinculada: números individuais sorteados por `rng` (semente fixa nos testes).
static func create(instance_id: String, species_definition: SpeciesDefinition, creature_settings: CreatureSettings, rng: RandomNumberGenerator) -> CreatureInstance:
	var creature := CreatureInstance.new(instance_id, species_definition, creature_settings)
	for key: String in INDIVIDUAL_KEYS:
		creature.individual[key] = 1.0 + rng.randf_range(-creature_settings.individual_variance, creature_settings.individual_variance)
	creature.pools.fill()
	return creature


func _growth() -> float:
	return 1.0 + settings.growth_per_level * float(level - 1)


func get_stat(stat: StringName) -> float:
	match stat:
		&"life_max":
			return modifiers.apply(stat, species.life * _growth() * individual["life"])
		&"physical_power", &"magic_power":
			return maxf(modifiers.apply(stat, species.power * _growth() * individual["power"]), 0.1)
		&"defense":
			return maxf(modifiers.apply(stat, species.defense * _growth() * individual["defense"]), 0.0)
		&"move_speed":
			return maxf(modifiers.apply(stat, 1.0), 0.1)
	return 0.0


func _max_of(pool: int) -> float:
	match pool:
		ResourcePools.Pool.LIFE:
			return get_stat(&"life_max")
		ResourcePools.Pool.VIGOR:
			return settings.vigor_max
	return settings.energy_max


func _regen_of(pool: int) -> float:
	match pool:
		ResourcePools.Pool.LIFE:
			return species.life_regen * _growth()
		ResourcePools.Pool.VIGOR:
			return settings.vigor_regen
	return settings.energy_regen


func experience_to_next_level() -> int:
	return level * settings.experience_per_level


## Ganha experiência e sobe de nível quantas vezes der, até o máximo (CRI-001).
func gain_experience(amount: int) -> int:
	var levels := 0
	experience += maxi(amount, 0)
	while level < settings.max_level and experience >= experience_to_next_level():
		experience -= experience_to_next_level()
		level += 1
		levels += 1
	if level >= settings.max_level:
		experience = 0
	pools.clamp_to_max()
	changed.emit()
	return levels


func advance_time(from_seconds: float, to_seconds: float) -> void:
	pools.regenerate(from_seconds, to_seconds)
	modifiers.expire(to_seconds)
	if resting and pools.get_value(ResourcePools.Pool.LIFE) >= pools.get_max(ResourcePools.Pool.LIFE) * settings.recover_fraction:
		resting = false
		changed.emit()


func next_time_boundary(after: float) -> float:
	return modifiers.next_expiry(after)


func to_save_data() -> Dictionary:
	var data := {
		"id": id, "species_id": String(species.id), "level": level, "experience": experience, "bond": bond,
		"individual": individual.duplicate(), "resting": resting, "effects": modifiers.effects_to_save_data(),
	}
	data.merge(pools.to_save_data())
	return data


static func is_valid_save_data(data: Variant, registry: DefinitionRegistry, creature_settings: CreatureSettings) -> bool:
	if not data is Dictionary:
		return false
	var entry := data as Dictionary
	if not entry.get("id") is String or not InstanceId.is_valid(entry["id"]):
		return false
	if not entry.get("species_id") is String or not registry.get_definition(StringName(entry["species_id"])) is SpeciesDefinition:
		return false
	for key: String in ["level", "experience", "bond"]:
		if not SaveCodec.is_integer(entry.get(key)) or int(entry[key]) < 0:
			return false
	if int(entry["level"]) < 1 or int(entry["bond"]) > 100:
		return false
	if not entry.get("individual") is Dictionary or not entry.get("resting") is bool:
		return false
	for key: String in INDIVIDUAL_KEYS:
		var value: Variant = (entry["individual"] as Dictionary).get(key)
		if not SaveCodec.is_number(value) or float(value) <= 0.0:
			return false
	return ResourcePools.is_valid_save_data(entry) and ModifierSet.is_valid_effects_data(entry.get("effects"))


static func from_save_data(data: Dictionary, registry: DefinitionRegistry, creature_settings: CreatureSettings, now: float) -> CreatureInstance:
	var creature := CreatureInstance.new(data["id"], registry.get_definition(StringName(data["species_id"])) as SpeciesDefinition, creature_settings)
	# Nível acima do máximo atual (dados mudaram) é ajustado, não recusado (PER-006).
	creature.level = mini(int(data["level"]), creature_settings.max_level)
	creature.experience = int(data["experience"])
	creature.bond = int(data["bond"])
	for key: String in INDIVIDUAL_KEYS:
		creature.individual[key] = float(data["individual"][key])
	creature.resting = data["resting"]
	creature.pools.now = now
	creature.modifiers.load_effects(data["effects"])
	creature.pools.load_save_data(data)
	return creature
