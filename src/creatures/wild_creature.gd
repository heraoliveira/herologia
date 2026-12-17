class_name WildCreature
extends ElevationBody
## Criatura selvagem de um ponto de surgimento (CMB-009). O comportamento vem do temperamento da
## espécie: passiva vaga perto de casa; tímida foge de quem chega perto ou a ataca; hostil
## persegue e ataca quem entra no raio de alerta e volta para casa se for longe demais. Números,
## alcance e golpes vêm dos dados; o dano passa pelo serviço de combate (CMB-001, CMB-003).

signal defeated(spawn_id: StringName, cell: Vector2i)

enum State { WANDER, FLEE, CHASE, RETURN }

const WANDER_PAUSE := Vector2(1.5, 4.0)
const WANDER_RADIUS_CELLS := 2.0
const REPATH_INTERVAL := 0.4
## Ao ser atingida, mesmo uma passiva fica alerta por este tempo.
const PROVOKED_SECONDS := 8.0

var spawn: RegionSpawn
var species: SpeciesDefinition
var home := Vector2.ZERO
var pools: ResourcePools
var combatant: Combatant
var state: State = State.WANDER
var _attack: AttackDefinition
var _runner := AttackRunner.new()
var _target: Combatant = null
var _timer: float = 0.0
var _repath: float = 0.0
var _provoked: float = 0.0
var _rng := RandomNumberGenerator.new()

@onready var agent: NavigationAgent2D = $Agent


## Prepara antes de entrar na árvore.
func setup(region_spawn: RegionSpawn, definition: SpeciesDefinition, map: TerrainMap) -> void:
	spawn = region_spawn
	species = definition
	terrain = map
	home = IsoMath.cell_to_screen(spawn.cell)
	position = home
	name = "Wild_%s" % spawn.spawn_id
	_rng.seed = hash(spawn.spawn_id)


func _ready() -> void:
	super._ready()
	apply_actor_art(species.art_name)
	_attack = GameSession.registry.get_definition(species.attack_id) as AttackDefinition
	pools = ResourcePools.new(func(pool: int) -> float: return species.life if pool == ResourcePools.Pool.LIFE else 100.0,
		func(pool: int) -> float: return species.life_regen if pool == ResourcePools.Pool.LIFE else 10.0)
	var saved_life := GameSession.fauna.get_life(spawn.spawn_id)
	if saved_life >= 0.0:
		pools.take_damage(species.life - saved_life)
	combatant = Combatant.new("wild:%s" % spawn.spawn_id, Combatant.Side.WILD, pools,
		func() -> Vector2: return position, _stat)
	combatant.affinities.assign(species.affinities)
	GameSession.combat.register(combatant)
	GameSession.combat.struck.connect(_on_struck)
	update_elevation()
	show_life(pools.get_value(ResourcePools.Pool.LIFE) / species.life)


func _exit_tree() -> void:
	if GameSession.combat != null:
		GameSession.combat.unregister(combatant.id, combatant)
		if GameSession.combat.struck.is_connected(_on_struck):
			GameSession.combat.struck.disconnect(_on_struck)


func _stat(stat: StringName) -> float:
	return species.defense if stat == &"defense" else species.power


func life_fraction() -> float:
	return pools.get_value(ResourcePools.Pool.LIFE) / species.life


func _on_struck(attacker_id: String, target_id: String, _hit: DamageCalculator.Hit) -> void:
	if target_id != combatant.id:
		return
	flash_hit()
	GameSession.fauna.set_life(spawn.spawn_id, pools.get_value(ResourcePools.Pool.LIFE))
	show_life(life_fraction())
	_provoked = PROVOKED_SECONDS
	_target = GameSession.combat.get_combatant(attacker_id)
	if combatant.is_defeated():
		_runner.cancel()
		defeated.emit(spawn.spawn_id, IsoMath.screen_to_cell(position))


func _physics_process(delta: float) -> void:
	if combatant == null or combatant.is_defeated():
		return
	_provoked = maxf(_provoked - delta, 0.0)
	var hit := _runner.update(delta)
	if hit != null:
		GameSession.combat.strike(combatant.id, hit, _aim_vector())
	_think(delta)
	# get_next_path_position() atualiza a rota; só depois dá para saber se ela terminou.
	var next := agent.get_next_path_position()
	var desired := Vector2.ZERO
	if not _runner.is_busy() and not agent.is_navigation_finished():
		desired = next - position
	var speed := species.move_speed * (1.6 if state in [State.FLEE, State.CHASE] else 1.0)
	velocity = screen_velocity_for(desired, speed)
	move_and_slide()
	update_elevation()
	update_animation(velocity if not _runner.is_busy() else Vector2.ZERO)


func _aim_vector() -> Vector2:
	return (_target.position.call() - position) if _target != null else Vector2.from_angle(facing * TAU / Direction8.COUNT)


func _think(delta: float) -> void:
	_timer -= delta
	_repath -= delta
	var player_side := GameSession.combat.nearest_enemy(Combatant.Side.WILD, position, species.alert_cells)
	var away_from_home := IsoMath.screen_to_cell_continuous(position).distance_to(Vector2(spawn.cell))
	match species.temperament:
		SpeciesDefinition.Temperament.HOSTILE:
			if state == State.RETURN and away_from_home > 0.8:
				_go(home)
				return
			if player_side != null and away_from_home < species.leash_cells:
				_target = player_side
				state = State.CHASE
			elif state == State.CHASE and _target != null and not _target.is_defeated() and away_from_home < species.leash_cells:
				# Quem já persegue continua até passar do limite de perseguição (CMB-009).
				pass
			elif _provoked > 0.0 and _target != null and not _target.is_defeated() and away_from_home < species.leash_cells:
				state = State.CHASE
			elif state == State.CHASE:
				state = State.RETURN
				_target = null
		_:
			var threat := player_side if player_side != null else (_target if _provoked > 0.0 else null)
			if threat != null and (species.temperament == SpeciesDefinition.Temperament.TIMID or _provoked > 0.0):
				state = State.FLEE
				_target = threat
			elif state == State.FLEE:
				state = State.WANDER
	match state:
		State.CHASE:
			var target_point: Vector2 = _target.position.call()
			if CombatGeometry.in_arc(position, target_point - position, target_point, _attack.reach_cells * 0.9, 360.0):
				agent.target_position = position
				facing = Direction8.from_vector(target_point - position)
				_runner.start(_attack, pools)
			elif _repath <= 0.0:
				_repath = REPATH_INTERVAL
				agent.target_position = target_point
		State.FLEE:
			if _repath <= 0.0:
				_repath = REPATH_INTERVAL
				var away: Vector2 = (position - _target.position.call()).normalized()
				agent.target_position = position + away * 64.0
		State.RETURN:
			_go(home)
			if away_from_home <= 0.8:
				state = State.WANDER
		State.WANDER:
			if _timer <= 0.0:
				_timer = _rng.randf_range(WANDER_PAUSE.x, WANDER_PAUSE.y)
				var offset := Vector2(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-1.0, 1.0)) * WANDER_RADIUS_CELLS
				agent.target_position = IsoMath.cell_to_screen(spawn.cell) + IsoMath.cell_to_screen(Vector2i(roundi(offset.x), roundi(offset.y))) - IsoMath.cell_to_screen(Vector2i.ZERO)


func _go(point: Vector2) -> void:
	state = State.RETURN
	if _repath <= 0.0:
		_repath = REPATH_INTERVAL
		agent.target_position = point


## Regeneração fora do relógio do mundo: a criatura só existe enquanto a região está à vista.
func _process(delta: float) -> void:
	if combatant == null or combatant.is_defeated() or _provoked > 0.0:
		return
	var before := pools.get_value(ResourcePools.Pool.LIFE)
	if before < species.life:
		pools.restore(ResourcePools.Pool.LIFE, species.life_regen * delta)
		GameSession.fauna.set_life(spawn.spawn_id, pools.get_value(ResourcePools.Pool.LIFE))
		show_life(life_fraction())
