extends GutTest
## Baú: estrutura com armazenamento próprio (INV-007, INV-009).

var registry: DefinitionRegistry
var base: BaseState


func before_each() -> void:
	registry = DefinitionRegistry.new()
	registry.load_directory(DataRegistryPaths.DATA_ROOT)
	base = BaseState.new(registry)
	for y: int in range(0, 8):
		for x: int in range(0, 8):
			base.grid.set_terrain_cell(Vector2i(x, y), true, 0)


func _chest_at(cell: Vector2i) -> BuildingInstance:
	return base.place(&"building.chest", cell, 0).instance


# REGRA: INV-009
func test_chest_has_its_own_storage_and_other_buildings_do_not() -> void:
	var chest := _chest_at(Vector2i(1, 1))
	assert_not_null(chest.storage)
	assert_eq(chest.storage.get_capacity(), (registry.get_definition(&"building.chest") as BuildingDefinition).storage_slots)
	assert_null(base.place(&"building.wooden_crate", Vector2i(3, 3), 0).instance.storage)


# REGRA: INV-007
func test_transfer_between_inventory_and_chest_follows_stacking_on_both_sides() -> void:
	var chest := _chest_at(Vector2i(1, 1))
	var bag := Inventory.new(registry, registry.get_definition(&"config.inventory") as InventorySettings, 2)
	bag.add(ItemStack.new(&"item.stone", 99))
	bag.add(ItemStack.new(&"item.stone", 30))
	chest.storage.add(ItemStack.new(&"item.stone", 90))
	assert_eq(bag.transfer_to(0, chest.storage), 99)
	assert_eq(chest.storage.count_of(&"item.stone"), 189)
	assert_eq(bag.count_of(&"item.stone"), 30)


# REGRA: INV-009
func test_chest_with_items_cannot_be_removed_directly() -> void:
	var chest := _chest_at(Vector2i(1, 1))
	chest.storage.add(ItemStack.new(&"item.wood", 4))
	assert_false(base.remove(chest.id), "removeria itens junto")
	assert_not_null(base.get_building(chest.id))
	var taken := base.take_all_stored(chest.id)
	assert_eq(taken.size(), 1)
	assert_eq(taken[0].count, 4)
	assert_true(base.remove(chest.id))


# REGRA: INV-009
func test_nearest_storage_within_reach() -> void:
	var near := _chest_at(Vector2i(2, 2))
	_chest_at(Vector2i(6, 6))
	base.place(&"building.wooden_crate", Vector2i(3, 2), 0)
	assert_eq(base.find_storage_near(Vector2i(3, 3), 1), near.id)
	assert_eq(base.find_storage_near(Vector2i(4, 4), 1), "")


# REGRA: PER-005
func test_storage_survives_save_and_load() -> void:
	var chest := _chest_at(Vector2i(1, 1))
	chest.storage.add(ItemStack.new(&"item.berry", 7))
	chest.storage.add(ItemStack.create(registry.get_definition(&"item.stone_pickaxe") as ItemDefinition, 1)[0])
	var data: Dictionary = JSON.parse_string(JSON.stringify(base.to_save_data()))
	var other := BaseState.new(registry)
	for y: int in range(0, 8):
		for x: int in range(0, 8):
			other.grid.set_terrain_cell(Vector2i(x, y), true, 0)
	assert_eq(other.load_save_data(data), OK)
	var loaded := other.get_building(chest.id)
	assert_eq(loaded.storage.count_of(&"item.berry"), 7)
	assert_eq(loaded.storage.count_of(&"item.stone_pickaxe"), 1)


# REGRA: PER-004
func test_invalid_storage_in_save_is_refused_without_change() -> void:
	_chest_at(Vector2i(1, 1))
	var data: Dictionary = JSON.parse_string(JSON.stringify(base.to_save_data()))
	var broken := data.duplicate(true)
	for entry: Dictionary in broken["buildings"]:
		if entry.has("storage"):
			entry["storage"] = {"slots": [{"item_id": "item.nada", "count": 1}]}
	assert_eq(base.validate_save_data(broken), ERR_INVALID_DATA, "item inexistente")
	broken = data.duplicate(true)
	for entry: Dictionary in broken["buildings"]:
		if entry.has("storage"):
			entry["storage"] = "lista"
	assert_eq(base.validate_save_data(broken), ERR_INVALID_DATA, "conteúdo malformado")
	assert_eq(base.get_buildings().size(), 1)


# REGRA: PER-006
# Mudanças nos dados (espaços do baú, estrutura que deixou de guardar itens) não invalidam o
# save: o baú carrega no tamanho atual e o que não couber fica para ir ao chão.
func test_storage_adapts_to_changed_data_without_losing_items() -> void:
	var chest := _chest_at(Vector2i(1, 1))
	var crate := base.place(&"building.wooden_crate", Vector2i(4, 4), 0).instance
	var data: Dictionary = JSON.parse_string(JSON.stringify(base.to_save_data()))
	var slots: Array = []
	for index: int in chest.storage.get_capacity() + 2:
		slots.append({"item_id": "item.wood", "count": 1} if index >= chest.storage.get_capacity() - 1 else null)
	for entry: Dictionary in data["buildings"]:
		if entry["id"] == chest.id:
			entry["storage"] = {"version": 1, "slots": slots}
		elif entry["id"] == crate.id:
			entry["storage"] = {"version": 1, "slots": [{"item_id": "item.stone", "count": 4}]}
	assert_eq(base.load_save_data(data), OK)
	assert_eq(base.get_building(chest.id).storage.count_of(&"item.wood"), 3, "os 3 somam no último espaço")
	var overflow := base.take_load_overflow()
	assert_eq(overflow.size(), 1)
	assert_eq(overflow[0]["cell"], Vector2i(4, 4))
	assert_eq((overflow[0]["stacks"] as Array)[0].count, 4)
	for entry: Dictionary in data["buildings"]:
		entry.erase("storage")
	assert_eq(base.load_save_data(data), OK, "baú sem conteúdo salvo começa vazio")
	assert_eq(base.get_building(chest.id).storage.free_slot_count(), chest.storage.get_capacity())