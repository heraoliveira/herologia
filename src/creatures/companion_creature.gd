class_name CompanionCreature
extends ElevationBody
## Criatura da equipe no mundo (CRI-005, CRI-011): segue o jogador, vai até um ponto ordenado e
## espera lá (o comando fica salvo na equipe), e luta contra criaturas hostis perto do jogador
## com o golpe da espécie (CMB-003). Derrotada, descansa: segue de longe, sem lutar, até
## recuperar parte da Vida (CRI-007).

enum Mode { FOLLOW, MOVE_TO, HOLD, FIGHT }

const FOLLOW_DISTANCE := 44.0
const FOLLOW_REPATH_INTERVAL := 0.5
## Raio (células) em que a companheira procura inimigos ao redor do jogador.
const GUARD_RADIUS_CELLS := 5.0
const RESTING_ALPHA := 0.45

var creature: CreatureInstance
var leader: Node2D
var mode: Mode = Mode.FOLLOW
var combatant: Combatant
var _attack: AttackDefinition
var _runner := AttackRunner.new()
var _target: Combatant = null
var _repath_timer: float = 0.0
var _hold_leash: float = 0.0

@onready var agent: NavigationAgent2D = $Agent


func setup(instance: CreatureInstance, map: TerrainMap) -> void:
	creature = instance
	terrain = map
	name = "Companion_%s" % instance.id.left(8)


func _ready() -> void:
	super._ready()
	apply_actor_art(creature.species.art_name)
	_attack = GameSession.registry.get_definition(creature.species.attack_id) as AttackDefinition
	combatant = Combatant.new("creature:%s" % creature.id, Combatant.Side.PLAYER, creature.pools,
		func() -> Vector2: return position, creature.get_stat)
	combatant.affinities.assign(creature.species.affinities)
	combatant.untouchable = func() -> bool: return creature.resting
	GameSession.combat.register(combatant)
	GameSession.combat.struck.connect(_on_struck)
	GameSession.combat.defeated.connect(_on_defeated)
	creature.changed.connect(_refresh_look)
	var command := GameSession.creatures.get_command(creature.id)
	if command["waiting"]:
		mode = Mode.HOLD
		_hold_leash = float(command["resume_distance"])
		position = command["point"]
	agent.target_position = position
	_refresh_look()


func _exit_tree() -> void:
	if GameSession.combat != null:
		GameSession.combat.unregister(combatant.id, combatant)
		for pair: Array in [[GameSession.combat.struck, _on_struck], [GameSession.combat.defeated, _on_defeated]]:
			if (pair[0] as Signal).is_connected(pair[1]):
				(pair[0] as Signal).disconnect(pair[1])
	if creature.changed.is_connected(_refresh_look):
		creature.changed.disconnect(_refresh_look)


func _refresh_look() -> void:
	sprite.self_modulate.a = RESTING_ALPHA if creature.resting else 1.0
	show_life(creature.pools.get_value(ResourcePools.Pool.LIFE) / maxf(creature.pools.get_max(ResourcePools.Pool.LIFE), 1.0))


func _on_struck(_attacker: String, target_id: String, _hit: DamageCalculator.Hit) -> void:
	if target_id == combatant.id:
		flash_hit()


func _on_defeated(target_id: String, _by: String) -> void:
	if target_id == combatant.id:
		creature.resting = true
		_runner.cancel()
		_target = null
		creature.changed.emit()


## Manda a criatura até um ponto de chão; ao chegar, ela espera lá.
func command_to(ground_point: Vector2) -> void:
	mode = Mode.MOVE_TO
	agent.target_position = ground_point
	GameSession.creatures.set_command(creature.id, false)


## Volta a seguir o jogador.
func follow() -> void:
	mode = Mode.FOLLOW
	_repath_timer = 0.0
	GameSession.creatures.set_command(creature.id, false)


func _physics_process(delta: float) -> void:
	var hit := _runner.update(delta)
	if hit != null and _target != null:
		GameSession.combat.strike(combatant.id, hit, _target.position.call() - position)
	_repath_timer -= delta
	var settings := GameSession.creatures.settings
	var leader_distance := position.distance_to(leader.position) if leader != null else 0.0
	_update_fight(settings)
	if mode == Mode.HOLD and leader_distance > _hold_leash:
		follow()
	if mode == Mode.FOLLOW and leader != null and _repath_timer <= 0.0:
		_repath_timer = FOLLOW_REPATH_INTERVAL
		var keep := FOLLOW_DISTANCE * (2.0 if creature.resting else 1.0)
		if leader_distance > keep:
			agent.target_position = leader.position + Vector2(-12, 6)
	var next := agent.get_next_path_position()
	if mode == Mode.HOLD or _runner.is_busy() or agent.is_navigation_finished():
		if mode == Mode.MOVE_TO:
			mode = Mode.HOLD
			_hold_leash = maxf(settings.follow_resume_distance, leader_distance + settings.follow_resume_margin)
			GameSession.creatures.set_command(creature.id, true, position, _hold_leash)
		velocity = Vector2.ZERO
	else:
		var hurry := mode in [Mode.MOVE_TO, Mode.FIGHT] or leader_distance > FOLLOW_DISTANCE * 2.5
		var base_speed := movement.run_speed if hurry else movement.walk_speed
		velocity = screen_velocity_for(next - position, base_speed * creature.get_stat(&"move_speed"))
	move_and_slide()
	update_elevation()
	update_animation(velocity)


## Luta perto do jogador: escolhe o inimigo mais próximo dele, chega perto e golpeia.
func _update_fight(_settings: CreatureSettings) -> void:
	if creature.resting or leader == null or mode in [Mode.MOVE_TO, Mode.HOLD]:
		if mode == Mode.FIGHT:
			mode = Mode.FOLLOW
		return
	if _target == null or _target.is_defeated():
		_target = GameSession.combat.nearest_enemy(Combatant.Side.PLAYER, leader.position, GUARD_RADIUS_CELLS)
	if _target == null:
		if mode == Mode.FIGHT:
			mode = Mode.FOLLOW
		return
	mode = Mode.FIGHT
	var point: Vector2 = _target.position.call()
	if CombatGeometry.in_arc(position, point - position, point, _attack.reach_cells * 0.9, 360.0):
		agent.target_position = position
		facing = Direction8.from_vector(point - position)
		_runner.start(_attack, creature.pools)
	elif _repath_timer <= 0.0:
		_repath_timer = FOLLOW_REPATH_INTERVAL * 0.5
		agent.target_position = point
