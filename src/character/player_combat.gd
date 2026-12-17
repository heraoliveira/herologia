class_name PlayerCombat
extends Node
## Combate do jogador (CMB-001 a CMB-004, CMB-008, CMB-010, CRI-002): ataque da arma (ou
## desarmado), uma habilidade com recarga, esquiva com invulnerabilidade e o lançamento da corda
## de vínculo. Lê as ações do contexto do mundo (ACE-008); o dano e o vínculo são do domínio.

signal message(text: String)

const UNARMED_ID := &"attack.unarmed"
const ABILITY_ID := &"attack.sweep"

var player: PlayerCharacter
var director: CreatureDirector
var combatant: Combatant
var _runner := AttackRunner.new()
var _dodge_left: float = 0.0
var _invulnerable_left: float = 0.0
var _dodge_velocity := Vector2.ZERO


func _ready() -> void:
	var stats := GameSession.character
	combatant = Combatant.new("player", Combatant.Side.PLAYER, stats.pools,
		func() -> Vector2: return player.position, stats.get_stat)
	combatant.untouchable = func() -> bool: return _invulnerable_left > 0.0
	GameSession.combat.register(combatant)
	GameSession.combat.struck.connect(_on_struck)
	GameSession.combat.defeated.connect(_on_defeated)
	InputRouter.action_pressed.connect(_on_action)


func _exit_tree() -> void:
	if GameSession.combat != null:
		GameSession.combat.unregister(combatant.id, combatant)


func is_dodging() -> bool:
	return _dodge_left > 0.0


## Velocidade da esquiva enquanto ela dura (o jogador usa no lugar da entrada).
func dodge_velocity() -> Vector2:
	return _dodge_velocity


func is_attacking() -> bool:
	return _runner.is_busy()


func current_attack() -> AttackDefinition:
	var weapon := GameSession.equipment.get_weapon()
	var attack_id := UNARMED_ID
	if weapon != null:
		var definition := GameSession.inventory.get_definition(weapon.item_id)
		if definition.attack_id != &"":
			attack_id = definition.attack_id
	return GameSession.registry.get_definition(attack_id) as AttackDefinition


func ability() -> AttackDefinition:
	return GameSession.registry.get_definition(ABILITY_ID) as AttackDefinition


func ability_cooldown_left() -> float:
	return _runner.cooldown_left(ability())


func _on_action(action: StringName) -> void:
	if not player.input_enabled or InputRouter.event_context != InputActions.Context.WORLD:
		return
	match action:
		&"attack_primary":
			_runner.start(current_attack(), GameSession.character.pools)
		&"ability_primary":
			var sweep := ability()
			if _runner.cooldown_left(sweep) > 0.0:
				message.emit(tr("combat.cooldown") % ceili(_runner.cooldown_left(sweep)))
			elif not _runner.start(sweep, GameSession.character.pools):
				message.emit(tr("combat.no_energy"))
		&"dodge":
			_try_dodge()
		&"ability_1":
			_try_bind()


func _try_dodge() -> void:
	var settings := GameSession.combat.settings
	if is_dodging() or _runner.is_busy() or not GameSession.character.spend(CharacterStats.Pool.VIGOR, GameSession.character.settings.dodge_vigor_cost):
		return
	var input := InputRouter.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	var direction := IsoMath.ground_direction_to_screen(input) if not input.is_zero_approx() else Vector2.from_angle(player.facing * TAU / Direction8.COUNT)
	_dodge_left = settings.dodge_seconds
	_invulnerable_left = settings.dodge_invulnerable_seconds
	var distance := (IsoMath.cell_to_screen(Vector2i(1, 0)) - IsoMath.cell_to_screen(Vector2i.ZERO)).length() * settings.dodge_distance_cells
	_dodge_velocity = ElevationBody.screen_velocity_for(direction, distance / settings.dodge_seconds)


func _try_bind() -> void:
	if GameSession.find_binding_device() < 0:
		message.emit(tr("bind.no_device"))
		return
	var target := director.nearest_wild(player.position, GameSession.creatures.settings.bind_reach_cells)
	if target == null:
		message.emit(tr("bind.no_target"))
		return
	var outcome := GameSession.try_bind(target.spawn.spawn_id, target.life_fraction())
	message.emit(tr(Binding.MESSAGE_KEYS[outcome]) % tr(target.species.name_key))


func _physics_process(delta: float) -> void:
	_dodge_left = maxf(_dodge_left - delta, 0.0)
	_invulnerable_left = maxf(_invulnerable_left - delta, 0.0)
	var hit := _runner.update(delta)
	if hit != null:
		GameSession.combat.strike(combatant.id, hit, player.aim_screen_point - player.get_visual_center())


func _on_struck(_attacker: String, target_id: String, _hit: DamageCalculator.Hit) -> void:
	if target_id == combatant.id:
		player.flash_hit()


## Derrota (CMB-006): a sessão aplica as consequências; aqui o jogador volta ao ponto de descanso.
func _on_defeated(target_id: String, _by: String) -> void:
	if target_id != combatant.id:
		return
	_runner.cancel()
	var cell := GameSession.defeat_player()
	player.position = IsoMath.cell_to_screen(cell)
	player.velocity = Vector2.ZERO
	player.update_elevation()
	message.emit(tr("combat.defeated"))
