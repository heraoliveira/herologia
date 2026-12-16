extends GutTest
## Coleta, itens no chão, regeneração e alcance (COL-001 a COL-007, INV-005, TMP-005).

var registry: DefinitionRegistry
var region_def: RegionDefinition
var region: RegionState
var inventory: Inventory
var items: WorldItems
var clock: WorldClock
var service: GatheringService
var _ids := 0


func before_each() -> void:
	registry = DefinitionRegistry.new()
	registry.load_directory(DataRegistryPaths.DATA_ROOT)
	region_def = registry.get_definition(&"region.prototype") as RegionDefinition
	region = RegionState.new(region_def)
	var settings := registry.get_definition(&"config.inventory") as InventorySettings
	inventory = Inventory.new(registry, settings, 4)
	items = WorldItems.new(registry, settings)
	clock = WorldClock.new(registry.get_definition(&"config.world_clock") as ClockSettings)
	clock.add_consumer(region)
	service = GatheringService.new(registry, region, inventory, items, clock, func(_heavy: bool) -> float: return 1.0)
	service.id_source = _next_id


func _next_id() -> String:
	_ids += 1
	return ("teste-%d" % _ids).md5_text()


func _give_pickaxe() -> void:
	inventory.add(ItemStack.create(registry.get_definition(&"item.stone_pickaxe") as ItemDefinition, 1, _next_id)[0])


## Faz as ações até terminar, esperando o intervalo entre elas.
func _gather(placement_id: StringName) -> GatheringService.Result:
	var result := service.act(placement_id)
	var guard := 0
	while result.status in [GatheringService.Status.PROGRESS, GatheringService.Status.TOO_SOON] and guard < 50:
		clock.advance(1.0)
		result = service.act(placement_id)
		guard += 1
	return result


func _total(item_id: StringName) -> int:
	var total := inventory.count_of(item_id)
	for pile_id: String in items.get_pile_ids(region_def.id):
		for stack: ItemStack in items.get_stacks(pile_id):
			if stack.item_id == item_id:
				total += stack.count
	return total


# REGRA: COL-002
func test_resource_that_needs_a_tool_refuses_without_it() -> void:
	assert_eq(service.act(&"stone_a").status, GatheringService.Status.NEEDS_TOOL)
	assert_eq(region.get_progress(&"stone_a"), 0)


# REGRA: COL-001
func test_actions_then_delivery_into_the_inventory() -> void:
	_give_pickaxe()
	var definition := service.get_definition(&"stone_a")
	assert_eq(service.act(&"stone_a").status, GatheringService.Status.PROGRESS)
	assert_eq(service.act(&"stone_a").status, GatheringService.Status.TOO_SOON, "intervalo entre ações")
	var result := _gather(&"stone_a")
	assert_eq(result.status, GatheringService.Status.COMPLETED)
	assert_eq(inventory.count_of(&"item.stone"), 4)
	assert_eq(inventory.count_of(&"item.flint"), 1)
	assert_false(region.is_available(&"stone_a"))
	assert_eq(inventory.get_slot(0).durability, 80 - definition.tool_wear * definition.actions_required, "INV-005: desgaste por ação")


# REGRA: COL-004
func test_overflow_falls_on_the_ground_without_loss_or_duplication() -> void:
	_give_pickaxe()
	inventory.add(ItemStack.new(&"item.wood", 99))
	inventory.add(ItemStack.new(&"item.fiber", 99))
	inventory.add(ItemStack.new(&"item.stone", 97))
	var result := _gather(&"stone_a")
	assert_eq(result.status, GatheringService.Status.COMPLETED)
	assert_eq(inventory.count_of(&"item.stone"), 99, "o que coube entrou")
	assert_eq(result.added_to_inventory, 2)
	assert_eq(result.dropped_count, 3)
	assert_false(result.dropped_pile_id.is_empty())
	assert_eq(items.get_cell(result.dropped_pile_id), region_def.get_resource_placement(&"stone_a").cell)
	assert_eq(_total(&"item.stone"), 97 + 4)
	assert_eq(_total(&"item.flint"), 1)


# REGRA: COL-004
# Se o chão recusar o excedente, nada sai do recurso: o inventário volta ao que era e o recurso
# continua disponível, pronto para tentar de novo.
func test_failed_ground_drop_loses_nothing_and_keeps_the_resource() -> void:
	var refusing := RefusingWorldItems.new(registry, inventory.settings)
	service = GatheringService.new(registry, region, inventory, refusing, clock, func(_heavy: bool) -> float: return 1.0)
	service.id_source = _next_id
	_give_pickaxe()
	inventory.add(ItemStack.new(&"item.wood", 99))
	inventory.add(ItemStack.new(&"item.fiber", 99))
	inventory.add(ItemStack.new(&"item.stone", 97))
	var before := inventory.to_save_data()
	var result := _gather(&"stone_a")
	assert_eq(result.status, GatheringService.Status.DELIVERY_FAILED)
	assert_push_error("recusou o excedente")
	assert_eq(result.added_to_inventory, 0)
	assert_eq(inventory.count_of(&"item.stone"), 97, "nada entrou pela metade")
	assert_eq(inventory.count_of(&"item.flint"), 0)
	assert_true(region.is_available(&"stone_a"), "o recurso não foi consumido")
	assert_eq(refusing.get_pile_ids(region_def.id).size(), 0)
	# Só o desgaste da picareta mudou: as ações aconteceram.
	(before["slots"] as Array)[0] = inventory.to_save_data()["slots"][0]
	assert_eq(inventory.to_save_data(), before)


class RefusingWorldItems:
	extends WorldItems

	func drop(_region_id: StringName, _cell: Vector2i, _stacks: Array[ItemStack], _id_source: Callable = InstanceId.generate) -> String:
		return ""


# REGRA: COL-005
func test_drops_on_the_same_cell_join_one_pile_respecting_stacks_and_state() -> void:
	var settings := registry.get_definition(&"config.inventory") as InventorySettings
	var cell := Vector2i(3, 3)
	var first := items.drop(region_def.id, cell, [ItemStack.new(&"item.stone", 80)] as Array[ItemStack], _next_id)
	var pick := ItemStack.create(registry.get_definition(&"item.stone_pickaxe") as ItemDefinition, 1, _next_id)[0]
	pick.durability = 7
	var second := items.drop(region_def.id, cell, [ItemStack.new(&"item.stone", 50), pick] as Array[ItemStack], _next_id)
	assert_eq(first, second)
	var stacks := items.get_stacks(first)
	assert_eq(stacks.size(), 3)
	assert_eq(stacks[0].count, settings.material_stack_limit)
	assert_eq(stacks[1].count, 130 - settings.material_stack_limit)
	assert_eq(stacks[2].durability, 7, "o estado do item é mantido")
	assert_eq(items.drop(region_def.id, cell, [ItemStack.new(&"item.nada", 1)] as Array[ItemStack]), "", "pilha inválida é recusada")


# REGRA: COL-006
func test_partial_pickup_keeps_the_rest_and_empty_pile_disappears() -> void:
	inventory.add(ItemStack.new(&"item.wood", 99))
	inventory.add(ItemStack.new(&"item.wood", 99))
	inventory.add(ItemStack.new(&"item.wood", 99))
	inventory.add(ItemStack.new(&"item.stone", 95))
	var pile := items.drop(region_def.id, Vector2i(1, 1), [ItemStack.new(&"item.stone", 10)] as Array[ItemStack], _next_id)
	assert_eq(items.pick_up(pile, inventory), 4)
	assert_true(items.has_pile(pile))
	assert_eq(items.get_stacks(pile)[0].count, 6)
	inventory.remove_item(&"item.wood", 99)
	assert_eq(items.pick_up(pile, inventory), 6)
	assert_false(items.has_pile(pile))


# REGRA: COL-006
func test_items_on_the_ground_never_vanish_with_time() -> void:
	var pile := items.drop(region_def.id, Vector2i(1, 1), [ItemStack.new(&"item.fiber", 3)] as Array[ItemStack], _next_id)
	clock.skip_hours(24.0 * 30.0)
	assert_true(items.has_pile(pile))


# REGRA: COL-003
func test_resource_returns_after_its_time_even_through_a_time_skip() -> void:
	var result := _gather(&"branches_a")
	assert_eq(result.status, GatheringService.Status.COMPLETED)
	var definition := service.get_definition(&"branches_a")
	clock.skip_hours(definition.regen_hours - 1.0)
	assert_false(region.is_available(&"branches_a"))
	clock.skip_hours(1.0)
	assert_true(region.is_available(&"branches_a"))


# REGRA: COL-007
func test_interaction_prefers_piles_and_respects_reach() -> void:
	var placement := region_def.get_resource_placement(&"branches_a")
	var near := placement.cell + Vector2i(1, 0)
	var target := Interaction.find_target(region_def, region, items, null, null, near, 1)
	assert_eq(target.placement_id, &"branches_a")
	var pile := items.drop(region_def.id, near, [ItemStack.new(&"item.fiber", 1)] as Array[ItemStack], _next_id)
	assert_eq(Interaction.find_target(region_def, region, items, null, null, near, 1).pile_id, pile)
	assert_true(Interaction.find_target(region_def, region, items, null, null, placement.cell + Vector2i(5, 5), 1).is_empty())


# REGRA: INV-009
# Ordem da interação: monte no chão, depois estrutura com função, depois recurso; a mais próxima,
# empate pelo ID. Um caixote pronto não tem função e não é alvo.
func test_interaction_order_pile_then_chest_then_resource() -> void:
	var placement := region_def.get_resource_placement(&"branches_a")
	var base := BaseState.new(registry)
	for y: int in region_def.size.y:
		for x: int in region_def.size.x:
			base.grid.set_terrain_cell(Vector2i(x, y), Vector2i(x, y) != placement.cell, 0)
	var chest := ConstructionHelper.build(base, registry, &"building.chest", placement.cell + Vector2i(2, 0))
	ConstructionHelper.build(base, registry, &"building.wooden_crate", placement.cell + Vector2i(0, 1))
	var near := placement.cell + Vector2i(1, 0)
	assert_eq(Interaction.find_target(region_def, region, items, base, null, near, 1).building_id, chest.id)
	var pile := items.drop(region_def.id, near, [ItemStack.new(&"item.fiber", 1)] as Array[ItemStack], _next_id)
	assert_eq(Interaction.find_target(region_def, region, items, base, null, near, 1).pile_id, pile)
	assert_eq(Interaction.find_target(region_def, region, items, base, null, placement.cell + Vector2i(-1, 0), 1).placement_id, &"branches_a", "o baú fica fora do alcance")


# REGRA: COL-007
# O alcance respeita o nível lógico (VIS-003): do alto não se alcança o que está embaixo, exceto
# passando por uma rampa.
func test_reach_respects_elevation_except_on_ramps() -> void:
	var terrain := TerrainMap.new(Vector2i(6, 3))
	for x: int in range(3, 6):
		for y: int in 3:
			terrain.set_level(Vector2i(x, y), 1)
	terrain.add_ramp([Vector2i(2, 1)] as Array[Vector2i], TerrainMap.Ramp.new(0, 1, Vector2i(1, 0), 2.0, 1.0))
	assert_true(Interaction.can_reach(terrain, Vector2i(1, 0), Vector2i(2, 0), 1), "mesmo nível")
	assert_false(Interaction.can_reach(terrain, Vector2i(2, 0), Vector2i(3, 0), 1), "do chão para o platô")
	assert_false(Interaction.can_reach(terrain, Vector2i(3, 2), Vector2i(2, 2), 1), "do platô para baixo")
	assert_true(Interaction.can_reach(terrain, Vector2i(2, 1), Vector2i(3, 1), 1), "na rampa")
	assert_false(Interaction.can_reach(terrain, Vector2i(0, 0), Vector2i(2, 0), 1), "fora do alcance")


# REGRA: INV-007
func test_dropping_from_inventory_is_atomic() -> void:
	inventory.add(ItemStack.new(&"item.stone", 12))
	assert_true(ItemTransfer.drop_from_inventory(inventory, 0, items, region_def.id, Vector2i(2, 2)))
	assert_null(inventory.get_slot(0))
	assert_eq(_total(&"item.stone"), 12)
	assert_false(ItemTransfer.drop_from_inventory(inventory, 0, items, region_def.id, Vector2i(2, 2)), "espaço vazio")


# REGRA: PER-005
func test_world_items_and_region_state_save_round_trip() -> void:
	_gather(&"branches_a")
	var pile := items.drop(region_def.id, Vector2i(4, 4), [ItemStack.new(&"item.wood", 3)] as Array[ItemStack], _next_id)
	var items_data: Dictionary = JSON.parse_string(JSON.stringify(items.to_save_data()))
	var region_data: Dictionary = JSON.parse_string(JSON.stringify(region.to_save_data()))
	var other_items := WorldItems.new(registry, registry.get_definition(&"config.inventory") as InventorySettings)
	var other_region := RegionState.new(region_def)
	assert_eq(other_items.load_save_data(items_data), OK)
	assert_eq(other_region.load_save_data(region_data), OK)
	assert_eq(other_items.get_stacks(pile)[0].count, 3)
	assert_false(other_region.is_available(&"branches_a"))
	assert_almost_eq(other_region.get_return_time(&"branches_a"), region.get_return_time(&"branches_a"), 0.001)


# REGRA: PER-004
func test_invalid_world_and_region_saves_are_rejected_without_change() -> void:
	var pile := items.drop(region_def.id, Vector2i(4, 4), [ItemStack.new(&"item.wood", 3)] as Array[ItemStack], _next_id)
	var good := items.to_save_data()
	for broken: Variant in [
		{"piles": [{"id": "x", "region_id": "region.prototype", "cell": [1, 1], "stacks": [{"item_id": "item.wood", "count": 1}]}]},
		{"piles": [{"id": pile, "region_id": "region.nada", "cell": [1, 1], "stacks": [{"item_id": "item.wood", "count": 1}]}]},
		{"piles": [{"id": pile, "region_id": "region.prototype", "cell": [1, 1], "stacks": []}]},
	]:
		assert_eq(items.load_save_data(broken), ERR_INVALID_DATA, str(broken))
	assert_eq(items.to_save_data(), good)
	assert_eq(region.load_save_data({"region_id": "region.prototype", "progress": {"branches_a": 0}, "depleted": {}}), ERR_INVALID_DATA)
	# REGRA: PER-006
	assert_eq(region.load_save_data({"region_id": "region.prototype", "progress": {"nao_existe": 1}, "depleted": {}}), OK, "recurso que saiu da região é ignorado")
	assert_eq(region.load_save_data({"region_id": "region.outra", "progress": {}, "depleted": {}}), ERR_INVALID_DATA)
