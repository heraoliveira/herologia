extends GutTest
## A cena do protótipo de ponta a ponta, sem tela: criaturas no mundo, combate e companheiras
## (CMB-009, CMB-010, CRI-013).

const SCENE := preload("res://src/prototype/tech_prototype.tscn")

var world: TechPrototype


func before_each() -> void:
	world = SCENE.instantiate() as TechPrototype
	add_child_autofree(world)
	await wait_physics_frames(2)


func after_each() -> void:
	GameSession.end_game()


# REGRA: CMB-009
# A criatura hostil persegue e ataca o jogador que entra no raio de alerta.
func test_hostile_creature_chases_and_hits_the_player() -> void:
	var bristle: WildCreature = world.creatures.wilds[&"bristle_a"]
	world.player.input_enabled = false
	world.player.position = IsoMath.cell_to_screen(bristle.spawn.cell + Vector2i(-2, 0))
	var life_before := GameSession.character.get_resource(CharacterStats.Pool.LIFE)
	await wait_seconds(4.0)
	gut.p("estado %s, posição %s, jogador %s" % [WildCreature.State.keys()[bristle.state], IsoMath.screen_to_cell(bristle.position), IsoMath.screen_to_cell(world.player.position)])
	assert_lt(GameSession.character.get_resource(CharacterStats.Pool.LIFE), life_before)


# REGRA: CMB-010
# O ataque do jogador acerta a criatura à frente e a derrota; ela deixa o que tinha no chão.
func test_player_attacks_defeat_a_creature() -> void:
	var hare: WildCreature = world.creatures.wilds[&"hare_a"]
	hare.set_physics_process(false)
	world.player.input_enabled = false
	world.player.aim_locked = true
	world.player.position = hare.position + Vector2(-12, 0)
	world.player.aim_screen_point = hare.position + Vector2(0, -12)
	for strike: int in 20:
		if not GameSession.fauna.is_present(&"hare_a"):
			break
		world.player_combat._on_action(&"attack_primary")
		await wait_seconds(0.45)
	assert_false(GameSession.fauna.is_present(&"hare_a"), "a lebre foi derrotada")


# REGRA: CMB-009
# A hostil continua perseguindo quem saiu do raio de alerta, até o limite de perseguição.
func test_hostile_keeps_chasing_within_the_leash() -> void:
	var bristle: WildCreature = world.creatures.wilds[&"bristle_a"]
	world.player.input_enabled = false
	world.player.position = IsoMath.cell_to_screen(bristle.spawn.cell + Vector2i(-3, 0))
	await wait_seconds(1.0)
	assert_eq(bristle.state, WildCreature.State.CHASE)
	world.player.position = IsoMath.cell_to_screen(bristle.spawn.cell + Vector2i(-6, 0))
	await wait_seconds(0.6)
	assert_eq(bristle.state, WildCreature.State.CHASE, "fora do alerta, dentro do limite")
