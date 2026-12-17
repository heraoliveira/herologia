extends GutTest
## Criaturas vinculadas, equipe, vínculo e fauna (CRI-001 a CRI-005, CRI-011, CRI-012, CMB-009).

var registry: DefinitionRegistry
var settings: CreatureSettings
var fox: SpeciesDefinition


func before_each() -> void:
	registry = DefinitionRegistry.new()
	registry.load_directory(DataRegistryPaths.DATA_ROOT)
	settings = registry.get_definition(&"config.creatures") as CreatureSettings
	fox = registry.get_definition(&"species.ember_fox") as SpeciesDefinition


func _creature(seed_value: int = 3) -> CreatureInstance:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return CreatureInstance.create(InstanceId.generate(), fox, settings, rng)


# REGRA: CRI-001
# A instância tem números próprios dentro da variação, e cresce com o nível.
func test_instance_has_individual_numbers_and_levels_up() -> void:
	var creature := _creature()
	for key: String in CreatureInstance.INDIVIDUAL_KEYS:
		assert_between(creature.individual[key], 1.0 - settings.individual_variance, 1.0 + settings.individual_variance)
	var life_before := creature.get_stat(&"life_max")
	assert_eq(creature.gain_experience(settings.experience_per_level), 1)
	assert_eq(creature.level, 2)
	assert_almost_eq(creature.get_stat(&"life_max"), life_before * (1.0 + settings.growth_per_level), 0.001)


# REGRA: CRI-005
# A equipe tem tamanho limitado; as demais ficam na base.
func test_team_is_limited_and_the_rest_waits_at_the_base() -> void:
	var roster := CreatureRoster.new(registry, settings)
	for index: int in settings.team_size + 1:
		roster.add(_creature(index))
	assert_eq(roster.get_team().size(), settings.team_size)
	assert_eq(roster.get_stored().size(), 1)


# REGRA: CRI-001
# REGRA: CRI-011
# REGRA: PER-005
# Equipe, números e o comando de esperar voltam iguais do save.
func test_roster_survives_save_and_load() -> void:
	var roster := CreatureRoster.new(registry, settings)
	var creature := _creature()
	roster.add(creature)
	creature.gain_experience(15)
	creature.pools.take_damage(5.0)
	roster.set_command(creature.id, true, Vector2(32, 48), 300.0)
	var data: Dictionary = JSON.parse_string(JSON.stringify(roster.to_save_data()))
	var other := CreatureRoster.new(registry, settings)
	assert_eq(other.load_save_data(data), OK)
	var loaded := other.get_creature(creature.id)
	assert_eq(loaded.experience, 15)
	assert_almost_eq(loaded.individual["power"], creature.individual["power"], 0.000001)
	assert_almost_eq(loaded.pools.get_value(ResourcePools.Pool.LIFE), creature.pools.get_value(ResourcePools.Pool.LIFE), 0.0001)
	assert_true(other.get_command(creature.id)["waiting"])
	data["team"] = ["nao-existe"]
	assert_eq(other.load_save_data(data), ERR_INVALID_DATA)


# REGRA: CRI-002
# Menos Vida nunca reduz a chance; o teto vale; espécie não vinculável dá zero.
func test_bind_chance_is_monotonic_and_capped() -> void:
	var last := -1.0
	for step: int in 11:
		var value := Binding.chance(fox, 1.0 - step / 10.0, 0.0, 0.0, settings)
		assert_true(value >= last, "Vida %d%%" % (100 - step * 10))
		last = value
	assert_eq(Binding.chance(fox, 0.0, 1.0, 1.0, settings), settings.bind_ceiling)
	var wild := fox.duplicate() as SpeciesDefinition
	wild.bindable = false
	assert_eq(Binding.chance(wild, 0.0, 1.0, 1.0, settings), 0.0)


# REGRA: CRI-003
# Na falha a criatura resiste ou foge, pelos sorteios com semente.
func test_failed_binding_resists_or_flees() -> void:
	var hard := fox.duplicate() as SpeciesDefinition
	hard.bind_base_chance = 0.0
	hard.flee_chance = 1.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	assert_eq(Binding.attempt(hard, 1.0, 0.0, 0.0, settings, rng), Binding.Outcome.FLED)
	hard.flee_chance = 0.0
	assert_eq(Binding.attempt(hard, 1.0, 0.0, 0.0, settings, rng), Binding.Outcome.RESISTED)


# REGRA: CMB-009
# REGRA: TMP-005
# A criatura selvagem derrotada volta ao ponto dela no instante certo, mesmo num salto de tempo.
func test_wild_creature_returns_on_the_clock() -> void:
	var region := registry.get_definition(&"region.prototype") as RegionDefinition
	var clock := WorldClock.new(registry.get_definition(&"config.world_clock") as ClockSettings)
	var fauna := FaunaState.new(region, clock.settings.day_length_seconds)
	clock.add_consumer(fauna)
	fauna.set_now(clock.processed_seconds)
	var spawn := region.spawns[0]
	fauna.remove(spawn.spawn_id)
	assert_false(fauna.is_present(spawn.spawn_id))
	clock.skip_hours(spawn.respawn_hours - 0.1)
	assert_false(fauna.is_present(spawn.spawn_id))
	clock.skip_hours(0.2)
	assert_true(fauna.is_present(spawn.spawn_id))
	var data: Dictionary = JSON.parse_string(JSON.stringify(fauna.to_save_data()))
	data["returns_at"]["ponto_que_saiu"] = 1.0
	assert_eq(FaunaState.new(region).load_save_data(data), OK, "ponto que saiu da região é ignorado (PER-006)")


# REGRA: CRI-004
# Espécie sem família ou com mais de 2 afinidades é recusada.
func test_species_classification_is_validated() -> void:
	var broken := fox.duplicate(true) as SpeciesDefinition
	broken.id = &"species.test_broken"
	broken.affinities = [&"affinity.ember", &"affinity.tide", &"affinity.root"] as Array[StringName]
	assert_false(registry.register(broken, "teste"))
	var no_family := fox.duplicate(true) as SpeciesDefinition
	no_family.id = &"species.test_no_family"
	no_family.family_id = &"family.nada"
	assert_true(registry.register(no_family, "teste2"))
	registry.resolve_references()
	assert_false(registry.has_definition(&"species.test_no_family"))
