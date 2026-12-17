extends GutTest
## Dano, afinidades, acerto e resolução de golpes (CMB-001, CMB-003, CMB-007, CMB-010).

var registry: DefinitionRegistry
var settings: CombatSettings


func before_each() -> void:
	registry = DefinitionRegistry.new()
	registry.load_directory(DataRegistryPaths.DATA_ROOT)
	settings = registry.get_definition(&"config.combat") as CombatSettings


func _attack(base: float, affinity: StringName = &"", crit: float = 0.0) -> AttackDefinition:
	var attack := AttackDefinition.new()
	attack.base_damage = base
	attack.affinity_id = affinity
	attack.critical_chance = crit
	attack.reach_cells = 1.5
	attack.arc_degrees = 90.0
	return attack


# REGRA: CMB-001
# Ordem: base × poder → afinidade → crítico → mitigação → status → arredondamento, mínimo 1.
func test_damage_follows_the_order_and_has_a_minimum_of_one() -> void:
	var plain := DamageCalculator.compute(_attack(10.0), 1.0, settings, [] as Array[StringName], 0.0, 1.0, 0.5)
	assert_eq(plain.amount, 10)
	var strong := DamageCalculator.compute(_attack(10.0, &"affinity.ember", 1.0), 2.0, settings, [&"affinity.root"] as Array[StringName], 100.0, 0.5, 0.0)
	# 10 × 2 = 20 → × 1,5 (brasa contra raiz) = 30 → crítico × 1,5 = 45 → × 100/200 = 22,5 → × 0,5 = 11,25 → 11
	assert_eq(strong.amount, 11)
	assert_true(strong.critical)
	assert_almost_eq(strong.affinity_multiplier, 1.5, 0.0001)
	var tiny := DamageCalculator.compute(_attack(0.1), 0.1, settings, [] as Array[StringName], 500.0, 0.1, 0.9)
	assert_eq(tiny.amount, 1, "nunca menos de 1")


# REGRA: CMB-007
# Sem afinidade é Neutro; contra duas afinidades, os multiplicadores se multiplicam.
func test_affinity_table_comes_from_data() -> void:
	assert_eq(settings.affinity_multiplier(&"", [&"affinity.root"] as Array[StringName]), 1.0)
	assert_eq(settings.affinity_multiplier(&"affinity.ember", [] as Array[StringName]), 1.0)
	assert_almost_eq(settings.affinity_multiplier(&"affinity.ember", [&"affinity.root", &"affinity.stone"] as Array[StringName]), 1.5 * 0.75, 0.0001)


# REGRA: CMB-007
# A tabela só cita afinidades que existem.
func test_matchup_with_unknown_affinity_is_refused() -> void:
	var broken := settings.duplicate(true) as CombatSettings
	broken.id = &"config.test_combat"
	broken.matchups[0].defender = &"affinity.nada"
	assert_true(registry.register(broken, "teste"))
	registry.resolve_references()
	assert_false(registry.has_definition(&"config.test_combat"))


# REGRA: CMB-010
# O acerto é pela posição no chão, em células: alcance e arco.
func test_hit_shape_uses_ground_cells() -> void:
	var origin := IsoMath.cell_to_screen(Vector2i(5, 5))
	var east := IsoMath.cell_to_screen(Vector2i(6, 5))
	var facing := east - origin
	assert_true(CombatGeometry.in_arc(origin, facing, east, 1.2, 90.0))
	assert_false(CombatGeometry.in_arc(origin, facing, IsoMath.cell_to_screen(Vector2i(4, 5)), 1.2, 90.0), "atrás")
	assert_false(CombatGeometry.in_arc(origin, facing, IsoMath.cell_to_screen(Vector2i(8, 5)), 1.2, 90.0), "longe")
	assert_true(CombatGeometry.in_arc(origin, facing, IsoMath.cell_to_screen(Vector2i(4, 5)), 1.2, 360.0), "giro")


func _combatant(id: String, side: Combatant.Side, cell: Vector2i, life: float = 50.0) -> Combatant:
	var pools := ResourcePools.new(func(_pool: int) -> float: return life, func(_pool: int) -> float: return 0.0)
	var point := IsoMath.cell_to_screen(cell)
	return Combatant.new(id, side, pools, func() -> Vector2: return point, func(_stat: StringName) -> float: return 1.0 if _stat != &"defense" else 0.0)


# REGRA: CMB-010
# REGRA: CMB-003
# Golpes atingem só o lado oposto, no mesmo nível, fora da esquiva; zero de Vida é anunciado.
func test_strike_hits_enemies_only() -> void:
	var terrain := TerrainMap.new(Vector2i(10, 10))
	terrain.set_level(Vector2i(6, 4), 1)
	var service := CombatService.new(registry, settings, terrain, 1)
	service.register(_combatant("jogador", Combatant.Side.PLAYER, Vector2i(5, 5)))
	service.register(_combatant("aliada", Combatant.Side.PLAYER, Vector2i(6, 5)))
	var wild := _combatant("selvagem", Combatant.Side.WILD, Vector2i(6, 6), 5.0)
	service.register(wild)
	service.register(_combatant("no_alto", Combatant.Side.WILD, Vector2i(6, 4)))
	var dodging := _combatant("esquivando", Combatant.Side.WILD, Vector2i(5, 6))
	dodging.untouchable = func() -> bool: return true
	service.register(dodging)
	var defeated: Array[String] = []
	service.defeated.connect(func(target: String, _by: String) -> void: defeated.append(target))
	var hits := service.strike("jogador", _attack(10.0), Vector2(0, 16.0))
	assert_eq(hits, ["selvagem"] as Array[String])
	assert_eq(defeated, ["selvagem"] as Array[String])
	assert_eq(service.strike("selvagem", _attack(10.0), Vector2.UP), [] as Array[String], "derrotada não ataca")


# REGRA: CMB-004
# REGRA: CMB-002
# O golpe acerta uma vez, no fim do preparo; a recarga impede repetir; sem Energia não começa.
func test_attack_runner_timing_costs_and_cooldown() -> void:
	var sweep := registry.get_definition(&"attack.sweep") as AttackDefinition
	var pools := ResourcePools.new(func(_pool: int) -> float: return 100.0, func(_pool: int) -> float: return 0.0)
	var runner := AttackRunner.new()
	assert_true(runner.start(sweep, pools))
	assert_almost_eq(pools.get_value(ResourcePools.Pool.ENERGY), 100.0 - sweep.energy_cost, 0.001)
	assert_null(runner.update(sweep.windup_seconds * 0.5))
	assert_eq(runner.update(sweep.windup_seconds), sweep)
	assert_null(runner.update(0.01), "acerta uma vez")
	runner.update(sweep.total_seconds())
	assert_false(runner.is_busy())
	assert_false(runner.start(sweep, pools), "em recarga")
	runner.update(sweep.cooldown_seconds)
	pools.spend(ResourcePools.Pool.ENERGY, pools.get_value(ResourcePools.Pool.ENERGY))
	assert_false(runner.start(sweep, pools), "sem Energia")


# REGRA: CMB-003
# Um nó antigo que sai da árvore depois de carregar não tira do combate o substituto de mesmo ID.
func test_old_combatant_does_not_unregister_its_replacement() -> void:
	var service := CombatService.new(registry, settings, null, 1)
	var old := _combatant("criatura", Combatant.Side.PLAYER, Vector2i(1, 1))
	service.register(old)
	var replacement := _combatant("criatura", Combatant.Side.PLAYER, Vector2i(1, 1))
	service.register(replacement)
	service.unregister("criatura", old)
	assert_eq(service.get_combatant("criatura"), replacement)
