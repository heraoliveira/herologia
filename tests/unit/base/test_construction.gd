extends GutTest
## Obras: estados, entrega de materiais, tempo pelo relógio, revalidação e devolução (CON-005 a
## CON-010).

var registry: DefinitionRegistry
var base: BaseState
var bag: Inventory


func before_each() -> void:
	registry = DefinitionRegistry.new()
	registry.load_directory(DataRegistryPaths.DATA_ROOT)
	base = BaseState.new(registry)
	for y: int in range(0, 8):
		for x: int in range(0, 8):
			base.grid.set_terrain_cell(Vector2i(x, y), true, 0)
	bag = Inventory.new(registry, registry.get_definition(&"config.inventory") as InventorySettings)


func _provider() -> MaterialProvider:
	return MaterialProvider.new([bag] as Array[Inventory])


# REGRA: CON-005
# REGRA: CON-006
# Posicionar não consome nada; a obra recebe o que houver e espera o resto.
func test_placing_plans_and_delivery_is_partial() -> void:
	var hut := base.place(&"building.small_hut", Vector2i(1, 1), 0).instance
	assert_eq(hut.state, BuildingInstance.State.PLANNED)
	bag.add(ItemStack.new(&"item.wood", 12))
	assert_eq(base.deliver(hut.id, _provider()), BaseState.DeliveryStatus.DELIVERED)
	assert_eq(bag.count_of(&"item.wood"), 0)
	assert_eq(hut.delivered[&"item.wood"], 12)
	assert_eq(hut.missing(base.get_definition(&"building.small_hut")), {&"item.wood": 8, &"item.fiber": 10} as Dictionary[StringName, int])
	assert_eq(base.deliver(hut.id, _provider()), BaseState.DeliveryStatus.NO_MATERIALS)
	assert_eq(hut.state, BuildingInstance.State.PLANNED)


# REGRA: CON-009
# Com tudo entregue, a obra corre pelo relógio e termina no instante certo, mesmo num salto.
func test_construction_finishes_on_the_clock() -> void:
	var clock := WorldClock.new(registry.get_definition(&"config.world_clock") as ClockSettings)
	clock.add_consumer(base)
	base.set_now(clock.processed_seconds)
	var chest := base.place(&"building.chest", Vector2i(2, 2), 0).instance
	bag.add(ItemStack.new(&"item.wood", 10))
	assert_eq(base.deliver(chest.id, _provider()), BaseState.DeliveryStatus.DELIVERED)
	assert_eq(chest.state, BuildingInstance.State.BUILDING)
	assert_eq(bag.count_of(&"item.wood"), 2, "entrega só o que falta")
	assert_null(chest.storage, "só estruturas prontas funcionam")
	clock.advance(base.get_definition(&"building.chest").build_seconds - 0.5)
	assert_eq(chest.state, BuildingInstance.State.BUILDING)
	clock.skip_hours(1.0)
	assert_eq(chest.state, BuildingInstance.State.COMPLETE)
	assert_not_null(chest.storage)
	assert_eq(chest.delivered.size(), 0)


# REGRA: CON-007
# A área é conferida de novo quando a obra vai começar: com alguém em cima, ela espera.
func test_construction_waits_while_the_area_is_blocked() -> void:
	var crate := base.place(&"building.wooden_crate", Vector2i(3, 3), 0).instance
	base.obstruction = func(cell: Vector2i) -> BuildGrid.PlacementError:
		return BuildGrid.PlacementError.ACTOR_IN_THE_WAY if cell == Vector2i(3, 3) else BuildGrid.PlacementError.NONE
	bag.add(ItemStack.new(&"item.wood", 4))
	assert_eq(base.deliver(crate.id, _provider()), BaseState.DeliveryStatus.BLOCKED)
	assert_eq(crate.state, BuildingInstance.State.PLANNED)
	assert_eq(crate.delivered[&"item.wood"], 4, "o entregue fica na obra")
	base.obstruction = Callable()
	assert_eq(base.deliver(crate.id, _provider()), BaseState.DeliveryStatus.DELIVERED)
	assert_eq(crate.state, BuildingInstance.State.BUILDING)


# REGRA: CON-006
# Cancelar devolve tudo o que foi entregue; demolir pronta devolve a metade, para baixo.
func test_refunds_for_cancel_and_demolish() -> void:
	var hut := base.place(&"building.small_hut", Vector2i(1, 1), 0).instance
	bag.add(ItemStack.new(&"item.wood", 7))
	base.deliver(hut.id, _provider())
	var refund := base.refund_for(hut.id)
	assert_eq(refund.size(), 1)
	assert_eq(refund[0].count, 7)
	var campfire := ConstructionHelper.build(base, registry, &"building.campfire", Vector2i(5, 5))
	var amounts := {}
	for stack: ItemStack in base.refund_for(campfire.id):
		amounts[stack.item_id] = stack.count
	assert_eq(amounts, {&"item.stone": 2, &"item.wood": 1}, "5 pedras → 2; 3 madeiras → 1")


# REGRA: CON-010
# REGRA: PER-005
# A obra salva e carrega no ponto em que estava; estrutura sem estado salvo está pronta.
func test_construction_state_survives_save_and_load() -> void:
	var hut := base.place(&"building.small_hut", Vector2i(1, 1), 0).instance
	bag.add(ItemStack.new(&"item.wood", 5))
	base.deliver(hut.id, _provider())
	var chest := base.place(&"building.chest", Vector2i(5, 1), 0).instance
	bag.add(ItemStack.new(&"item.wood", 8))
	base.deliver(chest.id, _provider())
	var data: Dictionary = JSON.parse_string(JSON.stringify(base.to_save_data()))
	var other := BaseState.new(registry)
	other.grid = base.grid.duplicate_terrain()
	assert_eq(other.load_save_data(data), OK)
	assert_eq(other.get_building(hut.id).state, BuildingInstance.State.PLANNED)
	assert_eq(other.get_building(hut.id).delivered[&"item.wood"], 5)
	assert_eq(other.get_building(chest.id).state, BuildingInstance.State.BUILDING)
	assert_almost_eq(other.get_building(chest.id).complete_at, chest.complete_at, 0.0001)
	assert_eq(other.next_time_boundary(0.0), chest.complete_at)
	for entry: Dictionary in data["buildings"]:
		entry.erase("state")
		entry.erase("delivered")
		entry.erase("complete_at")
	assert_eq(other.load_save_data(data), OK)
	assert_true(other.get_building(hut.id).is_complete(), "estrutura de save anterior está pronta")


# REGRA: GER-007
# Custos só com materiais existentes e sem estado próprio.
func test_cost_must_use_stateless_items() -> void:
	var definition := (registry.get_definition(&"building.chest") as BuildingDefinition).duplicate(true) as BuildingDefinition
	definition.id = &"building.test_bad_cost"
	definition.cost[0].item_id = &"item.stone_pickaxe"
	assert_true(registry.register(definition, "teste"))
	registry.resolve_references()
	assert_false(registry.has_definition(&"building.test_bad_cost"))


# REGRA: CON-010
# REGRA: CON-006
# Estrutura que entrou pronta sem custo (inicial ou de save antigo) não devolve materiais.
func test_free_existing_structures_refund_nothing() -> void:
	var built := ConstructionHelper.build(base, registry, &"building.campfire", Vector2i(5, 5))
	var data: Dictionary = JSON.parse_string(JSON.stringify(base.to_save_data()))
	for entry: Dictionary in data["buildings"]:
		entry.erase("paid")
	var other := BaseState.new(registry)
	other.grid = base.grid.duplicate_terrain()
	assert_eq(other.load_save_data(data), OK)
	assert_eq(other.refund_for(built.id).size(), 0)
	assert_gt(base.refund_for(built.id).size(), 0, "a paga devolve metade")
