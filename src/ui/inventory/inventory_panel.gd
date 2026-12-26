class_name InventoryPanel
extends PanelContainer
## Interface do inventário (INV-001 a INV-005, INV-007, ACE-003, ACE-008).
##
## Modal: enquanto aberta, nada chega ao mundo. Navegação inteira por foco (setas, direcional ou
## mouse), com ordem fixa: abas no alto, grade de espaços e, à direita, o equipamento.
## Confirmar pega um item e confirmar de novo o coloca (move, soma, troca ou equipa); cancelar
## solta o item pego ou fecha. A interface não calcula regras: pede operações ao domínio.

signal opened()
signal closed()

const COLUMNS := 6
const SLOT_SIZE := Vector2(22, 22)
const FONT_SIZE := 8
const SMALL_FONT := 6
const TABS: Array[String] = ["inventory.tab.all", "inventory.tab.materials", "inventory.tab.tools", "inventory.tab.equipment"]
const TAB_KINDS: Array = [[], [ItemDefinition.Kind.MATERIAL, ItemDefinition.Kind.CONSUMABLE], [ItemDefinition.Kind.TOOL], [ItemDefinition.Kind.EQUIPMENT]]
const FOCUS_COLOR := Color(1.0, 0.86, 0.35)
const HELD_COLOR := Color(0.45, 0.85, 1.0)
const BACKGROUND_COLOR := Color(0.09, 0.1, 0.12, 0.95)
const BORDER_COLOR := Color(0.55, 0.47, 0.32)
## Espaços visíveis mesmo vazios: fundo um pouco mais claro que o painel e borda discreta.
const SLOT_COLOR := Color(0.17, 0.18, 0.21)
const SLOT_HOVER_COLOR := Color(0.23, 0.24, 0.28)
const SLOT_BORDER_COLOR := Color(0.32, 0.3, 0.27)
## Espaços de equipamento têm borda com a cor do painel, para se distinguirem da grade.
const GEAR_BORDER_COLOR := Color(0.55, 0.47, 0.32)

var inventory: Inventory
var equipment: Equipment
## Callable(index: int) -> bool: larga no chão a pilha do espaço (fornecido pelo mundo).
var drop_handler: Callable
var slot_buttons: Array[Button] = []
var equip_buttons: Array[Button] = []
var tab_buttons: Array[Button] = []
## Espaço do inventário pego para mover (-1: nenhum).
var held_index: int = -1
var filter: int = 0

var _details := Label.new()
var _hint := Label.new()
var _title := Label.new()


static func create(target_inventory: Inventory, target_equipment: Equipment, drop: Callable) -> InventoryPanel:
	var panel := InventoryPanel.new()
	panel.inventory = target_inventory
	panel.equipment = target_equipment
	panel.drop_handler = drop
	panel._build()
	return panel


func _ready() -> void:
	_link_focus()
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	inventory.changed.connect(refresh)
	equipment.changed.connect(refresh)
	InputRouter.action_pressed.connect(_on_action)
	Settings.input_device_changed.connect(func(_pad: bool) -> void: _update_hint())


func is_open() -> bool:
	return visible


func open() -> void:
	if visible:
		return
	visible = true
	held_index = -1
	InputRouter.contexts.push(InputActions.Context.MODAL, self)
	refresh()
	reset_size()
	position = ((get_viewport_rect().size - size) * 0.5).floor()
	_first_focusable_slot().grab_focus()
	opened.emit()


func close() -> void:
	if not visible:
		return
	visible = false
	held_index = -1
	var focused := get_viewport().gui_get_focus_owner()
	if focused != null and is_ancestor_of(focused):
		focused.release_focus()
	InputRouter.contexts.pop(self)
	closed.emit()


## Ações do contexto modal que chegam pelo roteador (as de navegação são do foco).
func _on_action(action: StringName) -> void:
	if not visible or not InputRouter.contexts.is_top(self):
		return
	match action:
		&"inventory_toggle":
			close()
		&"ui_cancel":
			if held_index >= 0:
				held_index = -1
				refresh()
			else:
				close()
		&"inventory_drop":
			var index := focused_slot_index()
			if index >= 0 and drop_handler.is_valid() and bool(drop_handler.call(index)):
				held_index = -1
				refresh()


func focused_slot_index() -> int:
	return slot_buttons.find(get_viewport().gui_get_focus_owner())


func _on_slot_pressed(index: int) -> void:
	if held_index < 0:
		if inventory.get_slot(index) != null:
			held_index = index
	elif held_index == index:
		held_index = -1
	else:
		inventory.move(held_index, index)
		held_index = -1
	refresh()


func _on_equip_pressed(slot: int) -> void:
	if held_index >= 0:
		equipment.equip_from(inventory, held_index, slot as Equipment.Slot)
		held_index = -1
	elif equipment.get_item(slot as Equipment.Slot) != null:
		equipment.unequip_to(inventory, slot as Equipment.Slot)
	refresh()


func _on_tab_pressed(tab: int) -> void:
	filter = tab
	refresh()


## Mostra o estado atual do domínio.
func refresh() -> void:
	for index: int in slot_buttons.size():
		var button := slot_buttons[index]
		var stack := inventory.get_slot(index)
		_show_stack(button, stack)
		var matches := stack == null or _matches_filter(stack)
		button.disabled = not matches
		button.focus_mode = Control.FOCUS_ALL if matches else Control.FOCUS_NONE
		button.modulate = HELD_COLOR if index == held_index else Color.WHITE
	for slot: int in equip_buttons.size():
		_show_stack(equip_buttons[slot], equipment.get_item(slot as Equipment.Slot))
	for tab: int in tab_buttons.size():
		tab_buttons[tab].modulate = FOCUS_COLOR if tab == filter else Color.WHITE
	_update_details()
	_update_hint()


func _matches_filter(stack: ItemStack) -> bool:
	var kinds: Array = TAB_KINDS[filter]
	var definition := inventory.get_definition(stack.item_id)
	return kinds.is_empty() or (definition != null and definition.kind in kinds)


func _show_stack(button: Button, stack: ItemStack) -> void:
	var count_label := button.get_node("Count") as Label
	if stack == null:
		button.icon = null
		count_label.text = ""
		return
	var definition := inventory.get_definition(stack.item_id)
	button.icon = GeneratedArt.item_icon(definition.icon_name) if definition != null else null
	count_label.text = str(stack.count) if stack.count > 1 else ("x" if stack.is_broken() else "")


func _update_details() -> void:
	var focused := get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	var stack: ItemStack = null
	var index := slot_buttons.find(focused)
	if index >= 0:
		stack = inventory.get_slot(index)
	elif equip_buttons.has(focused):
		stack = equipment.get_item(equip_buttons.find(focused) as Equipment.Slot)
	if focused != null and equip_buttons.has(focused) and stack == null:
		_details.text = tr("equip." + Equipment.SLOT_KEYS[equip_buttons.find(focused)])
		return
	if stack == null:
		_details.text = tr("inventory.empty")
		return
	var definition := inventory.get_definition(stack.item_id)
	var text := "%s ×%d" % [tr(definition.name_key), stack.count]
	if stack.has_state():
		text += "  " + (tr("inventory.broken") if stack.is_broken() else tr("inventory.durability") % [stack.durability, definition.max_durability])
	_details.text = text


func _update_hint() -> void:
	_hint.text = tr("hud.help.inventory_pad" if Settings.using_gamepad else "hud.help.inventory")


func _first_focusable_slot() -> Button:
	for button: Button in slot_buttons:
		if button.focus_mode != Control.FOCUS_NONE:
			return button
	return tab_buttons[0]


# --- Montagem -----------------------------------------------------------------------------

func _build() -> void:
	var background := StyleBoxFlat.new()
	background.bg_color = BACKGROUND_COLOR
	background.border_color = BORDER_COLOR
	background.set_border_width_all(1)
	background.set_content_margin_all(5)
	add_theme_stylebox_override(&"panel", background)
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 3)
	add_child(column)
	_title.text = tr("inventory.title")
	column.add_child(_title)
	var tabs := HBoxContainer.new()
	column.add_child(tabs)
	for tab: int in TABS.size():
		var button := Button.new()
		button.text = tr(TABS[tab])
		button.add_theme_font_size_override(&"font_size", SMALL_FONT)
		_style_focus(button)
		button.pressed.connect(_on_tab_pressed.bind(tab))
		tabs.add_child(button)
		tab_buttons.append(button)
	var body := HBoxContainer.new()
	body.add_theme_constant_override(&"separation", 6)
	column.add_child(body)
	var grid := GridContainer.new()
	grid.columns = COLUMNS
	body.add_child(grid)
	for index: int in inventory.get_capacity():
		var button := _slot_button()
		button.pressed.connect(_on_slot_pressed.bind(index))
		button.focus_entered.connect(_update_details)
		grid.add_child(button)
		slot_buttons.append(button)
	var gear := GridContainer.new()
	gear.columns = 1
	body.add_child(gear)
	for slot: int in Equipment.SLOT_KEYS.size():
		var button := _slot_button(GEAR_BORDER_COLOR)
		button.tooltip_text = tr("equip." + Equipment.SLOT_KEYS[slot])
		button.pressed.connect(_on_equip_pressed.bind(slot))
		button.focus_entered.connect(_update_details)
		gear.add_child(button)
		equip_buttons.append(button)
	for label: Label in [_title, _details, _hint]:
		label.add_theme_font_size_override(&"font_size", FONT_SIZE if label != _hint else SMALL_FONT)
	column.add_child(_details)
	column.add_child(_hint)


func _slot_button(border: Color = SLOT_BORDER_COLOR) -> Button:
	var button := Button.new()
	button.custom_minimum_size = SLOT_SIZE
	button.expand_icon = true
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for state: StringName in [&"normal", &"hover", &"pressed", &"disabled"]:
		var box := StyleBoxFlat.new()
		box.bg_color = SLOT_HOVER_COLOR if state == &"hover" else SLOT_COLOR
		if state == &"disabled":
			box.bg_color.a = 0.45
		box.border_color = border
		box.set_border_width_all(1)
		box.set_content_margin_all(2)
		button.add_theme_stylebox_override(state, box)
	_style_focus(button)
	var count := Label.new()
	count.name = "Count"
	count.add_theme_font_size_override(&"font_size", SMALL_FONT)
	# Ocupa o espaço inteiro e alinha o número no canto de baixo, por dentro da borda.
	count.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	count.offset_right = -2
	count.offset_bottom = 1
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	count.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	count.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(count)
	return button


## Destaque claro do elemento com foco (ACE-003): borda clara, além do fundo do tema.
func _style_focus(button: Button) -> void:
	var focus := StyleBoxFlat.new()
	focus.draw_center = false
	focus.border_color = FOCUS_COLOR
	focus.set_border_width_all(1)
	button.add_theme_stylebox_override(&"focus", focus)


## Ordem de navegação explícita e previsível entre abas, grade e equipamento.
func _link_focus() -> void:
	var rows := ceili(float(slot_buttons.size()) / COLUMNS)
	for index: int in slot_buttons.size():
		var button := slot_buttons[index]
		var row := index / COLUMNS
		var col := index % COLUMNS
		if col > 0:
			button.focus_neighbor_left = button.get_path_to(slot_buttons[index - 1])
		if col < COLUMNS - 1 and index + 1 < slot_buttons.size():
			button.focus_neighbor_right = button.get_path_to(slot_buttons[index + 1])
		else:
			button.focus_neighbor_right = button.get_path_to(equip_buttons[mini(row, equip_buttons.size() - 1)])
		if row > 0:
			button.focus_neighbor_top = button.get_path_to(slot_buttons[index - COLUMNS])
		else:
			button.focus_neighbor_top = button.get_path_to(tab_buttons[mini(col * tab_buttons.size() / COLUMNS, tab_buttons.size() - 1)])
		if row < rows - 1 and index + COLUMNS < slot_buttons.size():
			button.focus_neighbor_bottom = button.get_path_to(slot_buttons[index + COLUMNS])
		else:
			button.focus_neighbor_bottom = button.get_path_to(button)
	for slot: int in equip_buttons.size():
		var button := equip_buttons[slot]
		var row := mini(slot, rows - 1)
		button.focus_neighbor_left = button.get_path_to(slot_buttons[mini(row * COLUMNS + COLUMNS - 1, slot_buttons.size() - 1)])
		button.focus_neighbor_right = button.get_path_to(button)
		button.focus_neighbor_top = button.get_path_to(equip_buttons[slot - 1] if slot > 0 else tab_buttons.back())
		button.focus_neighbor_bottom = button.get_path_to(equip_buttons[mini(slot + 1, equip_buttons.size() - 1)])
	for tab: int in tab_buttons.size():
		var button := tab_buttons[tab]
		button.focus_neighbor_left = button.get_path_to(tab_buttons[maxi(tab - 1, 0)])
		button.focus_neighbor_right = button.get_path_to(tab_buttons[mini(tab + 1, tab_buttons.size() - 1)])
		button.focus_neighbor_top = button.get_path_to(button)
		button.focus_neighbor_bottom = button.get_path_to(slot_buttons[mini(tab * COLUMNS / tab_buttons.size(), COLUMNS - 1)])
