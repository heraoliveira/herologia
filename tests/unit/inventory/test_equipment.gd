extends GutTest
## Equipamento: espaços por tipo, troca atômica e modificadores (INV-004, INV-005, PRG-010).

var registry: DefinitionRegistry
var inventory: Inventory
var equipment: Equipment


func before_each() -> void:
	registry = DefinitionRegistry.new()
	registry.load_directory(DataRegistryPaths.DATA_ROOT)
	inventory = Inventory.new(registry, registry.get_definition(&"config.inventory") as InventorySettings, 2)
	equipment = Equipment.new(registry)


func _create(item_id: StringName) -> ItemStack:
	return ItemStack.create(registry.get_definition(item_id) as ItemDefinition, 1)[0]


# REGRA: INV-004
func test_item_only_fits_its_slot_type() -> void:
	inventory.add(_create(&"item.leather_cap"))
	assert_false(equipment.equip_from(inventory, 0, Equipment.Slot.BODY))
	assert_true(equipment.equip_from(inventory, 0, Equipment.Slot.HEAD))
	assert_null(inventory.get_slot(0))
	inventory.add(_create(&"item.stone_pickaxe"))
	assert_false(equipment.equip_from(inventory, 0, Equipment.Slot.HEAD), "ferramenta não é equipamento")


# REGRA: INV-004
func test_accessory_fits_either_accessory_slot_and_swaps_back() -> void:
	inventory.add(_create(&"item.travel_charm"))
	inventory.add(_create(&"item.travel_charm"))
	var first := inventory.get_slot(0).instance_id
	assert_true(equipment.equip_from(inventory, 0, Equipment.Slot.ACCESSORY_2))
	assert_true(equipment.equip_from(inventory, 1, Equipment.Slot.ACCESSORY_2))
	assert_eq(inventory.get_slot(1).instance_id, first, "o anterior volta ao mesmo espaço")


# REGRA: INV-003
func test_unequip_fails_without_room() -> void:
	inventory.add(_create(&"item.leather_cap"))
	equipment.equip_from(inventory, 0, Equipment.Slot.HEAD)
	inventory.add(ItemStack.new(&"item.stone", 5))
	inventory.add(ItemStack.new(&"item.wood", 5))
	assert_false(equipment.unequip_to(inventory, Equipment.Slot.HEAD))
	assert_not_null(equipment.get_item(Equipment.Slot.HEAD))


# REGRA: PRG-010
func test_broken_equipment_gives_no_modifiers() -> void:
	inventory.add(_create(&"item.leather_cap"))
	equipment.equip_from(inventory, 0, Equipment.Slot.HEAD)
	assert_eq(equipment.get_modifiers().size(), 2)
	equipment.get_item(Equipment.Slot.HEAD).durability = 0
	assert_eq(equipment.get_modifiers().size(), 0)


# REGRA: PER-005
func test_save_round_trip_and_invalid_slot_is_refused() -> void:
	inventory.add(_create(&"item.leather_cap"))
	equipment.equip_from(inventory, 0, Equipment.Slot.HEAD)
	var data: Dictionary = JSON.parse_string(JSON.stringify(equipment.to_save_data()))
	var other := Equipment.new(registry)
	assert_eq(other.load_save_data(data), OK)
	assert_eq(other.get_item(Equipment.Slot.HEAD).item_id, &"item.leather_cap")
	var wrong := data.duplicate(true)
	wrong["slots"] = {"body": data["slots"]["head"]}
	assert_eq(other.load_save_data(wrong), ERR_INVALID_DATA)
	assert_not_null(other.get_item(Equipment.Slot.HEAD))
