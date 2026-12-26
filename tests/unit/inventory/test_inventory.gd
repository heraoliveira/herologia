extends GutTest
## Inventário: pilhas, espaços, atomicidade, durabilidade e transferência (INV-001 a INV-005, INV-007).

var registry: DefinitionRegistry
var settings: InventorySettings
var inventory: Inventory


func before_each() -> void:
	registry = DefinitionRegistry.new()
	registry.load_directory(DataRegistryPaths.DATA_ROOT)
	settings = registry.get_definition(&"config.inventory") as InventorySettings
	inventory = Inventory.new(registry, settings, 3)


func _pickaxe() -> ItemStack:
	return ItemStack.create(registry.get_definition(&"item.stone_pickaxe") as ItemDefinition, 1)[0]


# REGRA: INV-001
func test_same_items_stack_up_to_the_limit_then_overflow_to_a_new_slot() -> void:
	assert_null(inventory.add(ItemStack.new(&"item.stone", 60)))
	assert_null(inventory.add(ItemStack.new(&"item.stone", 60)))
	assert_eq(inventory.get_slot(0).count, settings.material_stack_limit)
	assert_eq(inventory.get_slot(1).count, 120 - settings.material_stack_limit)
	assert_eq(inventory.count_of(&"item.stone"), 120)


# REGRA: INV-001
func test_items_with_state_never_stack() -> void:
	assert_null(inventory.add(_pickaxe()))
	assert_null(inventory.add(_pickaxe()))
	assert_eq(inventory.get_slot(0).count, 1)
	assert_eq(inventory.get_slot(1).count, 1)
	assert_ne(inventory.get_slot(0).instance_id, inventory.get_slot(1).instance_id)


# REGRA: INV-002
func test_capacity_is_counted_in_slots_not_weight() -> void:
	var heavy := Inventory.new(registry, settings)
	assert_eq(heavy.get_capacity(), settings.slot_count)
	for index: int in settings.slot_count:
		assert_null(heavy.add(_pickaxe()))
	assert_eq(heavy.free_slot_count(), 0)


# REGRA: INV-003
func test_add_returns_what_does_not_fit_and_loses_nothing() -> void:
	inventory.add(_pickaxe())
	inventory.add(_pickaxe())
	var remainder := inventory.add(ItemStack.new(&"item.stone", 150))
	assert_not_null(remainder)
	assert_eq(remainder.count, 150 - settings.material_stack_limit)
	assert_eq(inventory.count_of(&"item.stone") + remainder.count, 150)
	assert_eq(inventory.add(_pickaxe()).count, 1, "sem espaço, devolve tudo")


# REGRA: INV-003
func test_remove_is_all_or_nothing() -> void:
	inventory.add(ItemStack.new(&"item.wood", 5))
	assert_false(inventory.remove_item(&"item.wood", 6))
	assert_eq(inventory.count_of(&"item.wood"), 5)
	assert_true(inventory.remove_item(&"item.wood", 5))
	assert_eq(inventory.count_of(&"item.wood"), 0)
	assert_null(inventory.get_slot(0))


# REGRA: INV-001
func test_move_merges_same_items_and_swaps_different_ones() -> void:
	inventory.add(ItemStack.new(&"item.stone", 90))
	inventory.put(1, ItemStack.new(&"item.stone", 30))
	inventory.put(2, ItemStack.new(&"item.wood", 4))
	assert_true(inventory.move(1, 0))
	assert_eq(inventory.get_slot(0).count, 99)
	assert_eq(inventory.get_slot(1).count, 21)
	assert_true(inventory.move(1, 2))
	assert_eq(inventory.get_slot(1).item_id, &"item.wood")
	assert_eq(inventory.get_slot(2).item_id, &"item.stone")


# REGRA: INV-005
func test_worn_out_tool_stays_but_cannot_be_used() -> void:
	inventory.add(_pickaxe())
	var index := inventory.find_tool(&"pickaxe", 1)
	assert_eq(index, 0)
	inventory.wear(index, 1000)
	assert_eq(inventory.get_slot(0).durability, 0)
	assert_true(inventory.get_slot(0).is_broken())
	assert_eq(inventory.find_tool(&"pickaxe", 1), -1)
	assert_eq(inventory.count_of(&"item.stone_pickaxe"), 1, "quebrado, mas não destruído")


# REGRA: INV-007
func test_transfer_follows_stacking_on_both_sides() -> void:
	var chest := Inventory.new(registry, settings, 1)
	chest.add(ItemStack.new(&"item.stone", 90))
	inventory.add(ItemStack.new(&"item.stone", 20))
	assert_eq(inventory.transfer_to(0, chest), 9)
	assert_eq(chest.get_slot(0).count, 99)
	assert_eq(inventory.get_slot(0).count, 11)
	assert_eq(inventory.count_of(&"item.stone") + chest.count_of(&"item.stone"), 110)


# REGRA: PER-005
func test_save_round_trip() -> void:
	inventory.add(ItemStack.new(&"item.stone", 7))
	inventory.add(_pickaxe())
	inventory.wear(1, 5)
	var data: Dictionary = JSON.parse_string(JSON.stringify(inventory.to_save_data()))
	var other := Inventory.new(registry, settings, 3)
	assert_eq(other.load_save_data(data), OK)
	assert_eq(other.get_slot(0).count, 7)
	assert_eq(other.get_slot(1).durability, inventory.get_slot(1).durability)
	assert_eq(other.get_slot(1).instance_id, inventory.get_slot(1).instance_id)


# REGRA: PER-004
func test_invalid_save_is_rejected_without_change() -> void:
	inventory.add(ItemStack.new(&"item.stone", 7))
	var good := inventory.to_save_data()
	var pick := _pickaxe().to_save_data()
	for slots: Array in [
		[{"item_id": "item.nada", "count": 1}, null, null],
		[{"item_id": "item.stone", "count": 0}, null, null],
		[pick, pick, null],
		[{"item_id": "item.stone_pickaxe", "count": 1}, null, null],
		[{"item_id": "item.stone", "count": 2, "durability": 3}, null, null],
	]:
		assert_eq(inventory.load_save_data({"version": 1, "slots": slots}), ERR_INVALID_DATA, str(slots))
	assert_eq(inventory.to_save_data(), good)


# REGRA: PER-006
# Números de balanceamento que mudaram não invalidam o save: a pilha acima do limite é
# dividida, a durabilidade é cortada no máximo, e um inventário menor devolve o que não coube.
func test_save_adapts_to_changed_limits_without_losing_items() -> void:
	var pick := _pickaxe().to_save_data()
	pick["durability"] = 9999
	var limit := inventory.stack_limit_of(&"item.stone")
	var slots: Array = [{"item_id": "item.stone", "count": limit + 5}, pick, null, {"item_id": "item.wood", "count": 2}, {"item_id": "item.fiber", "count": 1}]
	assert_eq(inventory.load_save_data({"version": 1, "slots": slots}), OK)
	assert_eq(inventory.get_slot(0).count, limit)
	assert_eq(inventory.get_slot(1).durability, (registry.get_definition(&"item.stone_pickaxe") as ItemDefinition).max_durability)
	assert_eq(inventory.get_slot(2).count, 5, "o excedente da pilha vai para o espaço livre")
	var overflow := inventory.take_load_overflow()
	var total := 0
	for stack: ItemStack in overflow:
		total += stack.count
	assert_eq(inventory.count_of(&"item.wood") + inventory.count_of(&"item.fiber") + total, 3, "nada some")
	assert_eq(inventory.take_load_overflow().size(), 0, "a lista é entregue uma vez")
