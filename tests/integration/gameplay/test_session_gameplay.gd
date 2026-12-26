extends GutTest
## O loop pela sessão: eventos de jogo chegando às missões, vínculo, derrotas e descanso
## (MUN-004, CRI-002, CRI-003, CMB-006, CMB-009, CON-005).

const SessionScript := preload("res://src/core/session/game_session.gd")

var session: Node


func before_each() -> void:
	var registry := DefinitionRegistry.new()
	registry.load_directory(DataRegistryPaths.DATA_ROOT)
	session = add_child_autofree(SessionScript.new())
	session.start_new_game(registry)
	session.combat.rng.seed = 11


func _free_origin(definition_id: StringName) -> Vector2i:
	var size: Vector2i = session.get_region_definition().size
	for y: int in size.y:
		for x: int in size.x:
			if session.base.check_placement(definition_id, Vector2i(x, y), 0) == BuildGrid.PlacementError.NONE:
				return Vector2i(x, y)
	return Vector2i(-1, -1)


# REGRA: MUN-004
# REGRA: CON-005
# Coletar e terminar uma obra pelo relógio avançam a missão sem ninguém chamá-la.
func test_gathering_and_construction_advance_the_quest() -> void:
	session.quests.on_event(&"gathered", &"item.wood", 5)
	var campfire: BuildingInstance = session.base.place(&"building.campfire", _free_origin(&"building.campfire"), 0).instance
	session.inventory.add(ItemStack.new(&"item.stone", 5))
	session.inventory.add(ItemStack.new(&"item.wood", 3))
	assert_eq(session.base.deliver(campfire.id, session.material_provider()), BaseState.DeliveryStatus.DELIVERED)
	session.clock.skip_hours(1.0)
	assert_true(campfire.is_complete())
	assert_true(session.quests.is_completed(&"quest.first_steps"))
	assert_eq(session.inventory.count_of(&"item.bandage"), 2)


# REGRA: CRI-003
# REGRA: CRI-002
# O dispositivo é gasto em toda tentativa; vinculada, a criatura entra na equipe e sai da natureza.
func test_binding_spends_the_device_and_adds_the_creature() -> void:
	var spawn: RegionSpawn = session.get_region_definition().spawns[0]
	session.inventory.add(ItemStack.new(&"item.binding_cord", 10))
	var outcomes: Array = []
	while session.creatures.size() < 2 and session.inventory.count_of(&"item.binding_cord") > 0:
		if session.fauna.is_present(spawn.spawn_id):
			outcomes.append(session.try_bind(spawn.spawn_id, 0.0))
		else:
			session.clock.skip_hours(spawn.respawn_hours + 0.1)
	assert_eq(session.inventory.count_of(&"item.binding_cord"), 10 - outcomes.size())
	assert_eq(outcomes.back(), Binding.Outcome.BOUND)
	assert_eq(session.creatures.size(), 2)
	assert_false(session.fauna.is_present(spawn.spawn_id))


# REGRA: CMB-009
# REGRA: CRI-001
# Selvagem derrotada deixa o que tinha no chão, dá experiência à equipe e volta depois.
func test_defeating_a_wild_creature() -> void:
	var spawn: RegionSpawn = session.get_region_definition().spawns[2]
	var events: Array = []
	EventBus.creature_defeated.connect(func(species: StringName) -> void: events.append(species))
	session.defeat_wild(spawn.spawn_id, spawn.cell)
	assert_false(session.world_items.find_pile_at(session.region.region.id, spawn.cell).is_empty())
	assert_gt(session.creatures.get_team()[0].experience + session.creatures.get_team()[0].level, 1)
	assert_eq(events, [spawn.species_id])
	assert_false(session.fauna.is_present(spawn.spawn_id))


# REGRA: CMB-006
# Derrota: tudo fica, o equipado perde 10% da durabilidade máxima, recursos cheios, "Exausto",
# a equipe descansa e o jogador volta ao ponto de descanso escolhido.
func test_player_defeat_keeps_items_and_returns_to_rest_point() -> void:
	var pick_index: int = session.inventory.find_tool(&"pickaxe", 1)
	var cap_index := -1
	for index: int in session.inventory.get_capacity():
		var stack: ItemStack = session.inventory.get_slot(index)
		if stack != null and stack.item_id == &"item.leather_cap":
			cap_index = index
	assert_true(session.equipment.equip_from(session.inventory, cap_index, Equipment.Slot.HEAD))
	var cap: ItemStack = session.equipment.get_item(Equipment.Slot.HEAD)
	var before: int = cap.durability
	var bed := ConstructionHelper.build(session.base, session.registry, &"building.bed", _free_origin(&"building.bed"))
	assert_true(session.base.set_rest_point(bed.id))
	session.character.pools.take_damage(9999.0)
	var cell: Vector2i = session.defeat_player()
	var max_durability := (session.registry.get_definition(&"item.leather_cap") as ItemDefinition).max_durability
	assert_eq(cap.durability, before - ceili(max_durability * 0.1))
	assert_eq(session.inventory.find_tool(&"pickaxe", 1), pick_index, "o inventário fica")
	assert_eq(session.character.get_resource(CharacterStats.Pool.LIFE), session.character.get_stat(&"life_max"))
	assert_true(session.character.has_effect(GameSession.EXHAUSTED_SOURCE))
	assert_true(session.creatures.get_team()[0].resting)
	assert_true(Interaction.can_reach(null, cell, bed.origin, 2), "ao lado da cama")
