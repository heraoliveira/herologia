extends GutTest
## Interface do inventário (ACE-003, ACE-008, INV-001, INV-004, INV-007): abre e fecha como modal,
## navega por foco com o direcional do gamepad, confirma e cancela, e só pede operações ao domínio.

var registry: DefinitionRegistry
var inventory: Inventory
var equipment: Equipment
var character: CharacterStats
var panel: InventoryPanel
var dropped: Array[int] = []
var messages: Array[String] = []


func before_each() -> void:
	InputActions.register_defaults(true)
	registry = DefinitionRegistry.new()
	registry.load_directory(DataRegistryPaths.DATA_ROOT)
	inventory = Inventory.new(registry, registry.get_definition(&"config.inventory") as InventorySettings)
	equipment = Equipment.new(registry)
	inventory.add(ItemStack.new(&"item.stone", 5))
	inventory.add(ItemStack.create(registry.get_definition(&"item.leather_cap") as ItemDefinition, 1)[0])
	character = CharacterStats.new(registry.get_definition(&"config.character") as CharacterSettings)
	dropped.clear()
	messages.clear()
	panel = InventoryPanel.create(inventory, equipment, character, func(index: int) -> bool:
		dropped.append(index)
		return ItemTransfer.drop_from_inventory(inventory, index, WorldItems.new(registry, inventory.settings), &"region.prototype", Vector2i.ZERO),
		func(index: int) -> String: return ItemUse.MESSAGE_KEYS[ItemUse.use(inventory, index, character)])
	panel.message.connect(func(text: String) -> void: messages.append(text))
	add_child_autofree(panel)


func after_each() -> void:
	panel.close()


func _press(button: JoyButton) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = pressed
		get_viewport().push_input(event)


func _focused() -> Control:
	return get_viewport().gui_get_focus_owner()


# REGRA: ACE-008
func test_open_and_close_push_and_pop_the_modal_context() -> void:
	var builder := RefCounted.new()
	InputRouter.contexts.push(InputActions.Context.BUILD, builder)
	panel.open()
	assert_true(panel.visible)
	assert_eq(InputRouter.contexts.current(), InputActions.Context.MODAL)
	assert_eq(_focused(), panel.slot_buttons[0], "o foco começa no primeiro espaço")
	panel.close()
	assert_false(panel.visible)
	assert_eq(InputRouter.contexts.current(), InputActions.Context.BUILD, "volta ao contexto anterior")
	InputRouter.contexts.pop(builder)


# REGRA: ACE-003
func test_gamepad_dpad_moves_focus_in_a_predictable_order() -> void:
	panel.open()
	_press(JOY_BUTTON_DPAD_RIGHT)
	assert_eq(_focused(), panel.slot_buttons[1])
	_press(JOY_BUTTON_DPAD_DOWN)
	assert_eq(_focused(), panel.slot_buttons[1 + InventoryPanel.COLUMNS])
	_press(JOY_BUTTON_DPAD_UP)
	_press(JOY_BUTTON_DPAD_UP)
	assert_true(panel.tab_buttons.has(_focused()), "da primeira linha sobe para as abas")
	panel.slot_buttons[InventoryPanel.COLUMNS - 1].grab_focus()
	_press(JOY_BUTTON_DPAD_RIGHT)
	assert_eq(_focused(), panel.equip_buttons[0], "da última coluna vai para o equipamento")


# REGRA: INV-001
func test_confirm_picks_and_places_and_cancel_releases() -> void:
	panel.open()
	_press(JOY_BUTTON_A)
	assert_eq(panel.held_index, 0)
	_press(JOY_BUTTON_DPAD_RIGHT)
	_press(JOY_BUTTON_DPAD_RIGHT)
	_press(JOY_BUTTON_A)
	assert_eq(panel.held_index, -1)
	assert_null(inventory.get_slot(0))
	assert_eq(inventory.get_slot(2).item_id, &"item.stone", "a interface pediu o move ao domínio")
	panel.slot_buttons[2].grab_focus()
	_press(JOY_BUTTON_A)
	assert_eq(panel.held_index, 2)
	InputRouter.route(_joy(JOY_BUTTON_B))
	assert_eq(panel.held_index, -1, "cancelar solta o item")
	assert_true(panel.visible)
	InputRouter.route(_joy(JOY_BUTTON_B))
	assert_false(panel.visible, "cancelar sem item pego fecha")


# REGRA: INV-004
func test_equip_and_unequip_from_the_panel() -> void:
	panel.open()
	panel.slot_buttons[1].grab_focus()
	_press(JOY_BUTTON_A)
	panel.equip_buttons[Equipment.Slot.HEAD].grab_focus()
	_press(JOY_BUTTON_A)
	assert_eq(equipment.get_item(Equipment.Slot.HEAD).item_id, &"item.leather_cap")
	assert_null(inventory.get_slot(1))
	_press(JOY_BUTTON_A)
	assert_null(equipment.get_item(Equipment.Slot.HEAD))
	assert_eq(inventory.count_of(&"item.leather_cap"), 1)


# REGRA: INV-007
func test_drop_action_and_toggle_close_through_the_router() -> void:
	panel.open()
	InputRouter.route(_joy(JOY_BUTTON_BACK))
	assert_eq(dropped, [0] as Array[int])
	assert_null(inventory.get_slot(0))
	InputRouter.route(_joy(JOY_BUTTON_Y))
	assert_false(panel.visible)


# REGRA: ACE-003
func test_category_tab_disables_items_of_other_kinds() -> void:
	panel.open()
	panel.tab_buttons[3].grab_focus()
	_press(JOY_BUTTON_A)
	assert_eq(panel.filter, 3)
	assert_true(panel.slot_buttons[0].disabled, "pedra não é equipamento")
	assert_false(panel.slot_buttons[1].disabled)
	assert_eq(panel.slot_buttons[0].focus_mode, Control.FOCUS_NONE)


# REGRA: INV-008
func test_use_action_consumes_through_the_domain() -> void:
	inventory.add(ItemStack.new(&"item.berry", 2))
	character.spend(CharacterStats.Pool.LIFE, 40.0)
	panel.open()
	panel.slot_buttons[2].grab_focus()
	InputRouter.route(_joy(JOY_BUTTON_X))
	assert_eq(inventory.count_of(&"item.berry"), 1)
	assert_eq(messages, ["use.done"] as Array[String])
	panel.slot_buttons[0].grab_focus()
	InputRouter.route(_joy(JOY_BUTTON_X))
	assert_eq(messages.back(), "use.error.not_consumable")


# REGRA: INV-009
func test_chest_grid_trades_items_with_the_bag() -> void:
	var chest := Inventory.new(registry, inventory.settings, 18)
	chest.add(ItemStack.new(&"item.wood", 10))
	panel.open(chest)
	assert_true(panel.container_buttons[0].visible)
	assert_false(panel.container_buttons[18].visible if panel.container_buttons.size() > 18 else false)
	panel.slot_buttons[panel.slot_buttons.size() - 1].grab_focus()
	_press(JOY_BUTTON_DPAD_DOWN)
	assert_eq(_focused(), panel.container_buttons[InventoryPanel.COLUMNS - 1], "da última linha desce para o baú")
	panel.slot_buttons[0].grab_focus()
	_press(JOY_BUTTON_A)
	panel.container_buttons[1].grab_focus()
	_press(JOY_BUTTON_A)
	assert_eq(chest.get_slot(1).item_id, &"item.stone", "mochila → baú")
	assert_null(inventory.get_slot(0))
	panel.container_buttons[0].grab_focus()
	_press(JOY_BUTTON_A)
	panel.slot_buttons[0].grab_focus()
	_press(JOY_BUTTON_A)
	assert_eq(inventory.get_slot(0).item_id, &"item.wood", "baú → mochila")
	panel.close()
	assert_null(panel.container, "fechar solta o baú")


# REGRA: PRG-011
func test_character_page_invests_points_only_when_available() -> void:
	panel.open()
	InputRouter.route(_joy(JOY_BUTTON_RIGHT_SHOULDER))
	assert_eq(panel.page, InventoryPanel.Page.CHARACTER)
	assert_true(panel.invest_buttons[0].disabled, "sem pontos")
	character.grant_points(2)
	assert_false(panel.invest_buttons[0].disabled)
	panel.invest_buttons[2].grab_focus()
	_press(JOY_BUTTON_A)
	assert_eq(character.get_invested(&"vitality"), character.settings.attribute_base + 1)
	assert_eq(character.unspent_points, 1)
	InputRouter.route(_joy(JOY_BUTTON_LEFT_SHOULDER))
	assert_eq(panel.page, InventoryPanel.Page.ITEMS)


func _joy(button: JoyButton) -> InputEventJoypadButton:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = true
	return event
