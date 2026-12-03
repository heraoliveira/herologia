extends GutTest
## Atributos, derivados, modificadores, recursos e regeneração (PRG-007 a PRG-011, CMB-002,
## CMB-008, TMP-005). Os valores esperados vêm da mesma definição de dados que o jogo usa.

var settings: CharacterSettings
var stats: CharacterStats


func before_each() -> void:
	var registry := DefinitionRegistry.new()
	registry.load_directory(DataRegistryPaths.DATA_ROOT)
	settings = registry.get_definition(&"config.character") as CharacterSettings
	stats = CharacterStats.new(settings)


# REGRA: PRG-007
func test_new_character_starts_balanced_and_full() -> void:
	for attribute: StringName in CharacterStats.ATTRIBUTES:
		assert_eq(stats.get_stat(attribute), float(settings.attribute_base), String(attribute))
	assert_eq(stats.get_resource(CharacterStats.Pool.LIFE), stats.get_stat(&"life_max"))
	assert_eq(stats.get_resource(CharacterStats.Pool.VIGOR), stats.get_stat(&"vigor_max"))
	assert_eq(stats.get_resource(CharacterStats.Pool.ENERGY), stats.get_stat(&"energy_max"))
	assert_eq(stats.get_stat(&"move_speed"), 1.0, "na referência nenhum bônus")
	assert_eq(stats.get_stat(&"effect_resistance"), 0.0)


# REGRA: PRG-008
func test_derived_values_follow_the_formulas() -> void:
	var vit := float(settings.attribute_base)
	assert_almost_eq(stats.get_stat(&"life_max"), settings.life_base + settings.life_per_vitality * vit, 0.001)
	assert_almost_eq(stats.get_stat(&"vigor_max"), settings.vigor_base + (settings.vigor_per_vitality + settings.vigor_per_agility) * vit, 0.001)
	assert_almost_eq(stats.get_stat(&"energy_max"), settings.energy_base + settings.energy_per_spirit * vit, 0.001)
	stats.grant_points(10)
	for point: int in 10:
		stats.invest(&"strength")
	assert_almost_eq(stats.get_stat(&"heavy_gather_speed"), 1.0 + settings.heavy_gather_per_strength * 10.0, 0.001)
	assert_almost_eq(stats.get_stat(&"physical_power"), 1.0 + settings.physical_power_per_strength * 10.0, 0.001)


# REGRA: PRG-008
func test_agility_speed_bonus_has_a_cap() -> void:
	stats.grant_points(45)
	for point: int in 45:
		stats.invest(&"agility")
	assert_almost_eq(stats.get_stat(&"move_speed"), 1.0 + settings.move_speed_cap, 0.001)


# REGRA: PRG-010
func test_flat_then_percent_and_removal_by_source() -> void:
	var gear: Array[StatModifier] = [
		StatModifier.create(&"vitality", StatModifier.Mode.FLAT, 5.0),
		StatModifier.create(&"vitality", StatModifier.Mode.PERCENT, 0.2),
	]
	stats.set_source_modifiers("equipment", gear)
	assert_almost_eq(stats.get_stat(&"vitality"), (settings.attribute_base + 5.0) * 1.2, 0.001)
	assert_almost_eq(stats.get_stat(&"life_max"), settings.life_base + settings.life_per_vitality * 12.0, 0.001)
	stats.set_source_modifiers("equipment", [] as Array[StatModifier])
	assert_eq(stats.get_stat(&"vitality"), float(settings.attribute_base))


# REGRA: PRG-011
func test_investing_needs_points_and_respects_the_maximum() -> void:
	assert_false(stats.invest(&"spirit"), "sem pontos")
	stats.grant_points(1)
	assert_true(stats.invest(&"spirit"))
	assert_eq(stats.get_invested(&"spirit"), settings.attribute_base + 1)
	assert_eq(stats.unspent_points, 0)
	stats.grant_points(100)
	for point: int in 100:
		stats.invest(&"spirit")
	assert_eq(stats.get_invested(&"spirit"), settings.attribute_max)


# REGRA: CMB-002
func test_action_without_enough_resource_does_not_happen() -> void:
	var energy := stats.get_resource(CharacterStats.Pool.ENERGY)
	assert_false(stats.spend(CharacterStats.Pool.ENERGY, energy + 1.0))
	assert_eq(stats.get_resource(CharacterStats.Pool.ENERGY), energy)
	assert_true(stats.spend(CharacterStats.Pool.ENERGY, energy))
	assert_eq(stats.get_resource(CharacterStats.Pool.ENERGY), 0.0)


# REGRA: CMB-008
func test_sprint_drains_vigor_and_regeneration_waits_the_delay() -> void:
	var clock := WorldClock.new(ClockSettings.new())
	stats.advance_time(0.0, clock.elapsed_seconds)
	clock.add_consumer(stats)
	var full := stats.get_resource(CharacterStats.Pool.VIGOR)
	assert_true(stats.drain(CharacterStats.Pool.VIGOR, settings.sprint_vigor_per_second * 2.0))
	var after := stats.get_resource(CharacterStats.Pool.VIGOR)
	assert_almost_eq(after, full - settings.sprint_vigor_per_second * 2.0, 0.001)
	clock.advance(settings.vigor_regen_delay * 0.5)
	clock.catch_up()
	assert_almost_eq(stats.get_resource(CharacterStats.Pool.VIGOR), after, 0.001, "ainda no atraso")
	clock.advance(settings.vigor_regen_delay)
	clock.catch_up()
	assert_gt(stats.get_resource(CharacterStats.Pool.VIGOR), after)


# REGRA: TMP-005
func test_regeneration_is_the_same_in_small_steps_or_one_large_interval() -> void:
	var other := CharacterStats.new(settings)
	for target: CharacterStats in [stats, other]:
		target.spend(CharacterStats.Pool.LIFE, 100.0)
		target.spend(CharacterStats.Pool.ENERGY, 70.0)
	var small := WorldClock.new(ClockSettings.new())
	var large := WorldClock.new(ClockSettings.new())
	stats.advance_time(0.0, small.elapsed_seconds)
	other.advance_time(0.0, large.elapsed_seconds)
	small.add_consumer(stats)
	large.add_consumer(other)
	for frame: int in 600:
		small.advance(0.05)
	large.advance(30.0)
	small.catch_up()
	large.catch_up()
	for pool: CharacterStats.Pool in [CharacterStats.Pool.LIFE, CharacterStats.Pool.ENERGY]:
		assert_almost_eq(stats.get_resource(pool), other.get_resource(pool), 0.001)


# REGRA: PRG-010
func test_negative_effect_is_shortened_by_vitality_and_ends_on_time() -> void:
	stats.grant_points(10)
	for point: int in 10:
		stats.invest(&"vitality")
	var resistance := stats.get_stat(&"effect_resistance")
	assert_almost_eq(resistance, settings.effect_resistance_per_vitality * 10.0, 0.001)
	var clock := WorldClock.new(ClockSettings.new())
	stats.advance_time(0.0, clock.elapsed_seconds)
	clock.add_consumer(stats)
	var slow: Array[StatModifier] = [StatModifier.create(&"move_speed", StatModifier.Mode.PERCENT, -0.3)]
	stats.add_effect("lentidao", slow, 10.0, true)
	assert_almost_eq(stats.get_stat(&"move_speed"), 0.7, 0.001)
	clock.advance(10.0 * (1.0 - resistance) - 0.5)
	clock.catch_up()
	assert_true(stats.has_effect("lentidao"))
	clock.advance(1.0)
	clock.catch_up()
	assert_false(stats.has_effect("lentidao"))
	assert_almost_eq(stats.get_stat(&"move_speed"), 1.0, 0.001)


# REGRA: PER-005
func test_save_round_trip_keeps_attributes_resources_and_effects() -> void:
	stats.grant_points(2)
	stats.invest(&"intelligence")
	stats.spend(CharacterStats.Pool.LIFE, 30.0)
	stats.add_effect("bencao", [StatModifier.create(&"magic_power", StatModifier.Mode.PERCENT, 0.1)] as Array[StatModifier], 50.0, false)
	var data: Dictionary = JSON.parse_string(JSON.stringify(stats.to_save_data()))
	var other := CharacterStats.new(settings)
	assert_eq(other.load_save_data(data), OK)
	assert_eq(other.get_invested(&"intelligence"), settings.attribute_base + 1)
	assert_eq(other.unspent_points, 1)
	assert_almost_eq(other.get_resource(CharacterStats.Pool.LIFE), stats.get_resource(CharacterStats.Pool.LIFE), 0.001)
	assert_true(other.has_effect("bencao"))
	assert_almost_eq(other.get_stat(&"magic_power"), stats.get_stat(&"magic_power"), 0.001)


# REGRA: PER-004
func test_invalid_save_is_rejected_without_change() -> void:
	var good := stats.to_save_data()
	for change: Array in [["attributes", {"strength": 5}], ["unspent_points", -1], ["resources", {"life": -5, "vigor": 1, "energy": 1}], ["effects", [{"source": "x"}]]]:
		var data := good.duplicate(true)
		data[change[0]] = change[1]
		assert_eq(stats.load_save_data(data), ERR_INVALID_DATA, str(change))
	var too_high := good.duplicate(true)
	too_high["attributes"]["agility"] = settings.attribute_max + 1
	assert_eq(stats.load_save_data(too_high), ERR_INVALID_DATA)
	assert_eq(stats.to_save_data(), good)


# REGRA: PRG-009
# Um máximo que cai leva o valor atual junto, e o valor não volta sozinho quando o máximo sobe
# de novo (tirar e repor um equipamento não restaura Vida).
func test_lowered_maximum_clamps_and_does_not_restore_later() -> void:
	var bonus := StatModifier.new()
	bonus.stat = &"life_max"
	bonus.value = 20.0
	var base_max := stats.get_stat(&"life_max")
	stats.set_source_modifiers("equipment", [bonus] as Array[StatModifier])
	stats.advance_time(0.0, 1000.0)
	assert_almost_eq(stats.get_resource(CharacterStats.Pool.LIFE), base_max + 20.0, 0.001)
	stats.set_source_modifiers("equipment", [] as Array[StatModifier])
	assert_almost_eq(stats.get_resource(CharacterStats.Pool.LIFE), base_max, 0.001)
	stats.set_source_modifiers("equipment", [bonus] as Array[StatModifier])
	assert_almost_eq(stats.get_resource(CharacterStats.Pool.LIFE), base_max, 0.001, "não volta sem regenerar")
	# O mesmo vale para um efeito positivo que termina no relógio.
	stats.add_effect("bencao", [bonus] as Array[StatModifier], 10.0, false)
	stats.advance_time(1000.0, 1005.0)
	stats.advance_time(1005.0, 1011.0)
	assert_false(stats.has_effect("bencao"))
	assert_true(stats.get_resource(CharacterStats.Pool.LIFE) <= stats.get_stat(&"life_max") + 0.001)

