extends GutTest
## Missões por eventos, itens de missão e recompensas (MUN-004, MUN-010, INV-006).

var registry: DefinitionRegistry
var inventory: Inventory
var log: QuestLog


func before_each() -> void:
	registry = DefinitionRegistry.new()
	registry.load_directory(DataRegistryPaths.DATA_ROOT)
	inventory = Inventory.new(registry, registry.get_definition(&"config.inventory") as InventorySettings)
	log = QuestLog.new(registry, inventory)
	assert_eq(log.load_save_data(QuestLog.initial_save_data(registry)), OK)


# REGRA: MUN-004
# Só eventos do tipo e alvo certos avançam; sem passar do pedido.
func test_events_advance_matching_objectives() -> void:
	assert_eq(log.get_active(), [&"quest.first_steps"] as Array[StringName])
	assert_false(log.on_event(&"gathered", &"item.stone", 3))
	assert_true(log.on_event(&"gathered", &"item.wood", 3))
	log.on_event(&"gathered", &"item.wood", 9)
	assert_eq(log.get_progress(&"quest.first_steps", 0), 5)


# REGRA: MUN-010
# Concluída, entrega a recompensa e abre a seguinte; eventos antes de começar não contam.
func test_completion_rewards_and_chains() -> void:
	log.on_event(&"structure_completed", &"building.workbench")
	log.on_event(&"gathered", &"item.wood", 5)
	log.on_event(&"structure_completed", &"building.campfire")
	assert_true(log.is_completed(&"quest.first_steps"))
	assert_eq(inventory.count_of(&"item.bandage"), 2)
	assert_eq(log.get_active(), [&"quest.tools"] as Array[StringName])
	assert_eq(log.get_progress(&"quest.tools", 0), 0, "a bancada de antes não conta")


# REGRA: INV-006
# Itens de missão ficam fora dos espaços e são entregues ao concluir.
func test_quest_items_live_outside_the_slots() -> void:
	assert_eq(inventory.fit_count(ItemStack.new(&"item.strange_tuft", 1)), 0, "não ocupam espaços")
	log.start(&"quest.strange_trail")
	log.on_event(&"creature_defeated", &"species.bristleback")
	log.on_event(&"creature_defeated", &"species.moss_hare")
	assert_eq(log.quest_item_count(&"item.strange_tuft"), 1)
	assert_eq(log.get_progress(&"quest.strange_trail", 1), 1)
	log.on_event(&"creature_defeated", &"species.bristleback")
	log.on_event(&"creature_bound", &"species.moss_hare")
	assert_true(log.is_completed(&"quest.strange_trail"))
	assert_eq(log.quest_item_count(&"item.strange_tuft"), 0, "entregues ao concluir")


# REGRA: PER-005
func test_quest_log_survives_save_and_load() -> void:
	log.on_event(&"gathered", &"item.wood", 2)
	log.start(&"quest.strange_trail")
	log.on_event(&"creature_defeated", &"species.bristleback")
	var data: Dictionary = JSON.parse_string(JSON.stringify(log.to_save_data()))
	var other := QuestLog.new(registry, inventory)
	assert_eq(other.load_save_data(data), OK)
	assert_eq(other.get_progress(&"quest.first_steps", 0), 2)
	assert_eq(other.quest_item_count(&"item.strange_tuft"), 1)
	data["quest_items"] = {"item.wood": 1}
	assert_eq(other.load_save_data(data), ERR_INVALID_DATA, "só itens de missão ficam aqui")


# REGRA: PRD-004
# Fabricar tira todos os ingredientes do inventário e dos baús, ou nenhum.
func test_crafting_takes_everything_or_nothing() -> void:
	var chest := Inventory.new(registry, inventory.settings, 4)
	inventory.add(ItemStack.new(&"item.fiber", 2))
	chest.add(ItemStack.new(&"item.fiber", 2))
	var provider := MaterialProvider.new([inventory, chest] as Array[Inventory])
	assert_eq(Crafting.craft(registry, &"recipe.binding_cord", provider, inventory).status, Crafting.Status.MISSING_INGREDIENTS)
	assert_eq(inventory.count_of(&"item.fiber") + chest.count_of(&"item.fiber"), 4, "nada saiu")
	chest.add(ItemStack.new(&"item.wood", 1))
	var result := Crafting.craft(registry, &"recipe.binding_cord", provider, inventory)
	assert_eq(result.status, Crafting.Status.CRAFTED)
	assert_eq(inventory.count_of(&"item.binding_cord"), 2)
	assert_eq(chest.count_of(&"item.fiber") + inventory.count_of(&"item.fiber") + chest.count_of(&"item.wood"), 0)
