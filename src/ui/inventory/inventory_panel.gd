class_name InventoryPanel
extends PanelContainer
## Interface do inventário, do baú e da ficha do personagem (INV-001 a INV-009, PRG-007 a PRG-011,
## ACE-003, ACE-008).
##
## Modal: enquanto aberta, nada chega ao mundo. Navegação inteira por foco (setas, direcional ou
## mouse), com ordem fixa. Duas páginas, trocadas por Q/E ou LB/RB: **Itens** (abas no alto, grade
## de espaços, equipamento à direita e, aberto por um baú, a grade do baú embaixo) e **Personagem**
## (atributos, pontos para investir e valores derivados). Confirmar pega um item e confirmar de
## novo o coloca (move, soma, troca, equipa ou guarda no baú); cancelar solta o item pego ou fecha.
## A interface não calcula regras: pede operações ao domínio e mostra o resultado.

signal opened()
signal closed()
## Uma mensagem para o jogador (chave de tradução já traduzida), ex.: o resultado de usar um item.
signal message(text: String)

enum Page { ITEMS, CHARACTER }
## De onde veio o item pego.
enum Source { NONE, BAG, CHEST }

const COLUMNS := 6
const SLOT_SIZE := Vector2(22, 22)
const FONT_SIZE := 8
const SMALL_FONT := 6
const PAGES: Array[String] = ["inventory.page.items", "inventory.page.character"]
const TABS: Array[String] = ["inventory.tab.all", "inventory.tab.materials", "inventory.tab.tools", "inventory.tab.equipment"]
const TAB_KINDS: Array = [[], [ItemDefinition.Kind.MATERIAL, ItemDefinition.Kind.CONSUMABLE], [ItemDefinition.Kind.TOOL, ItemDefinition.Kind.DEVICE], [ItemDefinition.Kind.EQUIPMENT]]
## Valores mostrados na ficha: estatística → (chave de tradução, formato).
const SHEET_STATS: Array = [
	[&"life_max", "stat.life_max", "%.0f"], [&"vigor_max", "stat.vigor_max", "%.0f"], [&"energy_max", "stat.energy_max", "%.0f"],
	[&"life_regen", "stat.life_regen", "%.1f/s"], [&"vigor_regen", "stat.vigor_regen", "%.1f/s"], [&"energy_regen", "stat.energy_regen", "%.2f/s"],
	[&"move_speed", "stat.move_speed", "×%.2f"], [&"heavy_gather_speed", "stat.heavy_gather_speed", "×%.2f"],
	[&"physical_power", "stat.physical_power", "×%.2f"], [&"magic_power", "stat.magic_power", "×%.2f"],
	[&"craft_speed", "stat.craft_speed", "×%.2f"], [&"capture_bonus", "stat.capture_bonus", "%+.0f%%"],
	[&"affinity_gain", "stat.affinity_gain", "×%.2f"], [&"effect_resistance", "stat.effect_resistance", "%.0f%%"],
]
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
## Espaços do baú, com borda de madeira.
const CHEST_BORDER_COLOR := Color(0.5, 0.36, 0.22)

var inventory: Inventory
var equipment: Equipment
var character: CharacterStats
## Inventário do baú aberto, ou `null` (INV-009).
var container: Inventory = null
## Callable(index: int) -> bool: larga no chão a pilha do espaço (fornecido pelo mundo).
var drop_handler: Callable
## Callable(index: int) -> String: usa o item do espaço e devolve a mensagem traduzida (INV-008).
var use_handler: Callable
## Callable() -> Dictionary[StringName, int]: itens de missão (INV-006), que ficam fora dos espaços.
var quest_items_source: Callable
var _quest_items_label := Label.new()
var slot_buttons: Array[Button] = []
var equip_buttons: Array[Button] = []
var tab_buttons: Array[Button] = []
var container_buttons: Array[Button] = []
var page_buttons: Array[Button] = []
## Botões "+" de cada atributo, na ordem de CharacterStats.ATTRIBUTES.
var invest_buttons: Array[Button] = []
## Espaço pego para mover (-1: nenhum) e de qual grade ele veio.
var held_index: int = -1
var held_source: Source = Source.NONE
var filter: int = 0
var page: Page = Page.ITEMS

var _details := Label.new()
var _hint := Label.new()
var _title := Label.new()
var _items_page := VBoxContainer.new()
var _character_page := VBoxContainer.new()
var _container_section := VBoxContainer.new()
var _container_title := Label.new()
var _attribute_labels: Array[Label] = []
var _points_label := Label.new()
var _resources_label := Label.new()
var _stat_labels: Array[Label] = []


static func create(target_inventory: Inventory, target_equipment: Equipment, target_character: CharacterStats, drop: Callable, use: Callable) -> InventoryPanel:
	var panel := InventoryPanel.new()
	panel.inventory = target_inventory
	panel.equipment = target_equipment
	panel.character = target_character
	panel.drop_handler = drop
	panel.use_handler = use
	panel._build()
	return panel


func _ready() -> void:
	_link_focus()
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	inventory.changed.connect(refresh)
	equipment.changed.connect(refresh)
	character.changed.connect(_refresh_character)
	InputRouter.action_pressed.connect(_on_action)
	Settings.input_device_changed.connect(func(_pad: bool) -> void: _update_hint())


func is_open() -> bool:
	return visible


## Abre o inventário; com `storage`, abre junto o baú (INV-009).
func open(storage: Inventory = null) -> void:
	if visible:
		return
	_set_container(storage)
	visible = true
	_release_held()
	_show_page(Page.ITEMS)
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
	_release_held()
	var focused := get_viewport().gui_get_focus_owner()
	if focused != null and is_ancestor_of(focused):
		focused.release_focus()
	_set_container(null)
	InputRouter.contexts.pop(self)
	closed.emit()


## Ações do contexto modal que chegam pelo roteador (as de navegação são do foco).
func _on_action(action: StringName) -> void:
	if not visible or not InputRouter.contexts.is_top(self) or InputRouter.event_context != InputActions.Context.MODAL:
		return
	match action:
		&"inventory_toggle":
			close()
		&"ui_cancel":
			if held_source != Source.NONE:
				_release_held()
				refresh()
			else:
				close()
		&"inventory_drop":
			var index := focused_slot_index()
			if index >= 0 and drop_handler.is_valid() and bool(drop_handler.call(index)):
				_release_held()
				refresh()
		&"inventory_use":
			var index := focused_slot_index()
			if index >= 0 and use_handler.is_valid():
				message.emit(str(use_handler.call(index)))
				refresh()
		&"inventory_page_prev", &"inventory_page_next":
			_show_page(Page.CHARACTER if page == Page.ITEMS else Page.ITEMS)
			_focus_page_start()


func focused_slot_index() -> int:
	return slot_buttons.find(get_viewport().gui_get_focus_owner())


# --- Itens --------------------------------------------------------------------------------

func _on_slot_pressed(index: int) -> void:
	_on_grid_pressed(Source.BAG, index)


func _on_container_pressed(index: int) -> void:
	_on_grid_pressed(Source.CHEST, index)


## Pega e solta entre a mochila e o baú; o domínio decide se move, soma ou troca.
func _on_grid_pressed(source: Source, index: int) -> void:
	var grid := _inventory_of(source)
	if held_source == Source.NONE:
		if grid.get_slot(index) != null:
			held_source = source
			held_index = index
	elif held_source == source and held_index == index:
		_release_held()
	else:
		_inventory_of(held_source).move_to(held_index, grid, index)
		_release_held()
	refresh()


func _on_equip_pressed(slot: int) -> void:
	if held_source == Source.BAG:
		equipment.equip_from(inventory, held_index, slot as Equipment.Slot)
		_release_held()
	elif held_source == Source.NONE and equipment.get_item(slot as Equipment.Slot) != null:
		equipment.unequip_to(inventory, slot as Equipment.Slot)
	refresh()


func _on_tab_pressed(tab: int) -> void:
	filter = tab
	refresh()


func _inventory_of(source: Source) -> Inventory:
	return container if source == Source.CHEST else inventory


func _release_held() -> void:
	held_index = -1
	held_source = Source.NONE


func _set_container(storage: Inventory) -> void:
	if container != null and container.changed.is_connected(refresh):
		container.changed.disconnect(refresh)
	container = storage
	_container_section.visible = storage != null
	for index: int in container_buttons.size():
		var available := storage != null and index < storage.get_capacity()
		container_buttons[index].visible = available
		container_buttons[index].focus_mode = Control.FOCUS_ALL if available else Control.FOCUS_NONE
	if storage != null:
		storage.changed.connect(refresh)
	_link_focus()


# --- Páginas ------------------------------------------------------------------------------

func _show_page(target: Page) -> void:
	page = target
	_items_page.visible = page == Page.ITEMS
	_character_page.visible = page == Page.CHARACTER
	# A linha de detalhes descreve o espaço focado da página de itens; na ficha ela some.
	_details.visible = page == Page.ITEMS
	for index: int in page_buttons.size():
		_mark_active(page_buttons[index], index == page)
	if page == Page.CHARACTER:
		_refresh_character()
	_update_hint()
	reset_size()


func _focus_page_start() -> void:
	if page == Page.ITEMS:
		_first_focusable_slot().grab_focus()
	else:
		page_buttons[Page.CHARACTER].grab_focus()


func _on_invest_pressed(attribute: int) -> void:
	character.invest(CharacterStats.ATTRIBUTES[attribute])


# --- Apresentação -------------------------------------------------------------------------

## Mostra o estado atual do domínio.
func refresh() -> void:
	for index: int in slot_buttons.size():
		var button := slot_buttons[index]
		var stack := inventory.get_slot(index)
		_show_stack(button, stack)
		var matches := stack == null or _matches_filter(stack)
		button.disabled = not matches
		button.focus_mode = Control.FOCUS_ALL if matches else Control.FOCUS_NONE
		_mark_held(button, held_source == Source.BAG and index == held_index)
	for slot: int in equip_buttons.size():
		_show_stack(equip_buttons[slot], equipment.get_item(slot as Equipment.Slot))
	if container != null:
		for index: int in container.get_capacity():
			_show_stack(container_buttons[index], container.get_slot(index))
			_mark_held(container_buttons[index], held_source == Source.CHEST and index == held_index)
	for tab: int in tab_buttons.size():
		_mark_active(tab_buttons[tab], tab == filter)
	_refresh_quest_items()
	_update_details()
	_update_hint()


func _refresh_quest_items() -> void:
	var items: Dictionary = quest_items_source.call() if quest_items_source.is_valid() else {}
	var parts := PackedStringArray()
	for item_id: StringName in items:
		parts.append("%s ×%d" % [tr(inventory.get_definition(item_id).name_key), items[item_id]])
	_quest_items_label.text = tr("inventory.quest_items") % ", ".join(parts)
	_quest_items_label.visible = not parts.is_empty()


func _refresh_character() -> void:
	# A regeneração muda o personagem a cada quadro: só atualiza a ficha se ela estiver à vista.
	if not visible or page != Page.CHARACTER:
		return
	for index: int in CharacterStats.ATTRIBUTES.size():
		var attribute := CharacterStats.ATTRIBUTES[index]
		_attribute_labels[index].text = tr("stat.%s" % attribute) + "  %d" % roundi(character.get_stat(attribute))
		var can_invest := character.unspent_points > 0 and character.get_invested(attribute) < character.settings.attribute_max
		invest_buttons[index].disabled = not can_invest
	_points_label.text = tr("sheet.points") % character.unspent_points
	_resources_label.text = tr("sheet.resources") % [
		character.get_resource(CharacterStats.Pool.LIFE), character.get_stat(&"life_max"),
		character.get_resource(CharacterStats.Pool.VIGOR), character.get_stat(&"vigor_max"),
		character.get_resource(CharacterStats.Pool.ENERGY), character.get_stat(&"energy_max")]
	for index: int in SHEET_STATS.size():
		var entry: Array = SHEET_STATS[index]
		var value := character.get_stat(entry[0])
		if entry[0] in [&"capture_bonus", &"effect_resistance"]:
			value *= 100.0
		_stat_labels[index].text = "%s  %s" % [tr(entry[1]), String(entry[2]) % value]


## Aba ou página ativa: cor e um marcador no texto, para nunca depender só da cor (ACE-005).
func _mark_active(button: Button, active: bool) -> void:
	if not button.has_meta(&"label"):
		button.set_meta(&"label", button.text)
	var label := String(button.get_meta(&"label"))
	button.text = tr("inventory.mark.active") % label if active else label
	button.modulate = FOCUS_COLOR if active else Color.WHITE


## Espaço com o item pego: cor e um marcador no canto (ACE-005).
func _mark_held(button: Button, held: bool) -> void:
	button.modulate = HELD_COLOR if held else Color.WHITE
	var marker := button.get_node_or_null(^"Held") as Label
	if marker == null:
		if not held:
			return
		marker = Label.new()
		marker.name = "Held"
		marker.text = tr("inventory.mark.held")
		marker.add_theme_font_size_override(&"font_size", SMALL_FONT)
		marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
		marker.position = Vector2(1, -2)
		button.add_child(marker)
	marker.visible = held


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
	count_label.text = str(stack.count) if stack.count > 1 else (tr("inventory.mark.broken") if stack.is_broken() else "")


func _update_details() -> void:
	var focused := get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	var stack: ItemStack = null
	if slot_buttons.has(focused):
		stack = inventory.get_slot(slot_buttons.find(focused))
	elif container != null and container_buttons.has(focused):
		stack = container.get_slot(container_buttons.find(focused))
	elif equip_buttons.has(focused):
		stack = equipment.get_item(equip_buttons.find(focused) as Equipment.Slot)
		if stack == null:
			_details.text = tr("equip." + Equipment.SLOT_KEYS[equip_buttons.find(focused)])
			return
	if stack == null:
		_details.text = tr("inventory.empty")
		return
	var definition := inventory.get_definition(stack.item_id)
	var text := "%s ×%d" % [tr(definition.name_key), stack.count]
	if stack.has_state():
		text += "  " + (tr("inventory.broken") if stack.is_broken() else tr("inventory.durability") % [stack.durability, definition.max_durability])
	if definition.kind == ItemDefinition.Kind.CONSUMABLE:
		text += "  " + tr("inventory.usable")
	_details.text = text


func _update_hint() -> void:
	var pad := Settings.using_gamepad
	var key := "hud.help.sheet" if page == Page.CHARACTER else ("hud.help.chest" if container != null else "hud.help.inventory")
	_hint.text = tr(key + ("_pad" if pad else ""))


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
	var pages := HBoxContainer.new()
	column.add_child(pages)
	for index: int in PAGES.size():
		var button := _text_button(tr(PAGES[index]))
		button.pressed.connect(func() -> void:
			_show_page(index as Page)
			_focus_page_start())
		pages.add_child(button)
		page_buttons.append(button)
	column.add_child(_items_page)
	column.add_child(_character_page)
	_build_items_page()
	_build_character_page()
	for label: Label in [_title, _details, _hint]:
		label.add_theme_font_size_override(&"font_size", FONT_SIZE if label != _hint else SMALL_FONT)
	column.add_child(_details)
	column.add_child(_hint)


func _build_items_page() -> void:
	_items_page.add_theme_constant_override(&"separation", 3)
	var tabs := HBoxContainer.new()
	_items_page.add_child(tabs)
	for tab: int in TABS.size():
		var button := _text_button(tr(TABS[tab]))
		button.pressed.connect(_on_tab_pressed.bind(tab))
		tabs.add_child(button)
		tab_buttons.append(button)
	var body := HBoxContainer.new()
	body.add_theme_constant_override(&"separation", 6)
	_items_page.add_child(body)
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
	# Itens de missão: seção própria, fora da grade (INV-006).
	_quest_items_label.add_theme_font_size_override(&"font_size", SMALL_FONT)
	_items_page.add_child(_quest_items_label)
	# Baú: a grade fica montada com o maior baú possível e mostra só os espaços do aberto.
	_items_page.add_child(_container_section)
	_container_title.text = tr("chest.title")
	_container_title.add_theme_font_size_override(&"font_size", FONT_SIZE)
	_container_section.add_child(_container_title)
	var chest_grid := GridContainer.new()
	chest_grid.columns = COLUMNS
	_container_section.add_child(chest_grid)
	for index: int in _max_container_slots():
		var button := _slot_button(CHEST_BORDER_COLOR)
		button.pressed.connect(_on_container_pressed.bind(index))
		button.focus_entered.connect(_update_details)
		chest_grid.add_child(button)
		container_buttons.append(button)
	_container_section.visible = false


func _build_character_page() -> void:
	_character_page.add_theme_constant_override(&"separation", 2)
	_character_page.visible = false
	_points_label.add_theme_font_size_override(&"font_size", FONT_SIZE)
	_character_page.add_child(_points_label)
	for index: int in CharacterStats.ATTRIBUTES.size():
		var row := HBoxContainer.new()
		var label := Label.new()
		label.custom_minimum_size = Vector2(90, 0)
		label.add_theme_font_size_override(&"font_size", FONT_SIZE)
		row.add_child(label)
		var button := _text_button(tr("sheet.invest_mark"))
		button.pressed.connect(_on_invest_pressed.bind(index))
		row.add_child(button)
		_character_page.add_child(row)
		_attribute_labels.append(label)
		invest_buttons.append(button)
	_resources_label.add_theme_font_size_override(&"font_size", SMALL_FONT)
	_character_page.add_child(_resources_label)
	var stats := GridContainer.new()
	stats.columns = 2
	stats.add_theme_constant_override(&"h_separation", 10)
	_character_page.add_child(stats)
	for entry: Array in SHEET_STATS:
		var label := Label.new()
		label.add_theme_font_size_override(&"font_size", SMALL_FONT)
		stats.add_child(label)
		_stat_labels.append(label)


func _max_container_slots() -> int:
	var largest := 0
	for definition: GameDefinition in inventory.get_registry().get_all("building"):
		largest = maxi(largest, (definition as BuildingDefinition).storage_slots)
	return largest


func _text_button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.add_theme_font_size_override(&"font_size", SMALL_FONT)
	_style_focus(button)
	return button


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


## Ordem de navegação explícita e previsível entre páginas, abas, grade, equipamento e baú.
func _link_focus() -> void:
	if slot_buttons.is_empty():
		return
	var rows := ceili(float(slot_buttons.size()) / COLUMNS)
	var chest := container_buttons.filter(func(button: Button) -> bool: return button.visible)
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
		elif not chest.is_empty():
			button.focus_neighbor_bottom = button.get_path_to(chest[mini(col, chest.size() - 1)])
		else:
			button.focus_neighbor_bottom = button.get_path_to(button)
	for slot: int in equip_buttons.size():
		var button := equip_buttons[slot]
		var row := mini(slot, rows - 1)
		button.focus_neighbor_left = button.get_path_to(slot_buttons[mini(row * COLUMNS + COLUMNS - 1, slot_buttons.size() - 1)])
		button.focus_neighbor_right = button.get_path_to(button)
		button.focus_neighbor_top = button.get_path_to(equip_buttons[slot - 1] if slot > 0 else tab_buttons.back())
		button.focus_neighbor_bottom = button.get_path_to(equip_buttons[mini(slot + 1, equip_buttons.size() - 1)])
	for index: int in chest.size():
		var button: Button = chest[index]
		var col := index % COLUMNS
		button.focus_neighbor_left = button.get_path_to(chest[index - 1] if col > 0 else button)
		button.focus_neighbor_right = button.get_path_to(chest[index + 1] if col < COLUMNS - 1 and index + 1 < chest.size() else button)
		button.focus_neighbor_top = button.get_path_to(chest[index - COLUMNS] if index >= COLUMNS else slot_buttons[(rows - 1) * COLUMNS + col])
		button.focus_neighbor_bottom = button.get_path_to(chest[index + COLUMNS] if index + COLUMNS < chest.size() else button)
	for tab: int in tab_buttons.size():
		var button := tab_buttons[tab]
		button.focus_neighbor_left = button.get_path_to(tab_buttons[maxi(tab - 1, 0)])
		button.focus_neighbor_right = button.get_path_to(tab_buttons[mini(tab + 1, tab_buttons.size() - 1)])
		button.focus_neighbor_top = button.get_path_to(page_buttons[0])
		button.focus_neighbor_bottom = button.get_path_to(slot_buttons[mini(tab * COLUMNS / tab_buttons.size(), COLUMNS - 1)])
	for index: int in page_buttons.size():
		var button := page_buttons[index]
		button.focus_neighbor_left = button.get_path_to(page_buttons[maxi(index - 1, 0)])
		button.focus_neighbor_right = button.get_path_to(page_buttons[mini(index + 1, page_buttons.size() - 1)])
		button.focus_neighbor_top = button.get_path_to(button)
	page_buttons[Page.ITEMS].focus_neighbor_bottom = page_buttons[Page.ITEMS].get_path_to(tab_buttons[0])
	page_buttons[Page.CHARACTER].focus_neighbor_bottom = page_buttons[Page.CHARACTER].get_path_to(invest_buttons[0])
	for index: int in invest_buttons.size():
		var button := invest_buttons[index]
		button.focus_neighbor_top = button.get_path_to(invest_buttons[index - 1] if index > 0 else page_buttons[Page.CHARACTER])
		button.focus_neighbor_bottom = button.get_path_to(invest_buttons[mini(index + 1, invest_buttons.size() - 1)])
		button.focus_neighbor_left = button.get_path_to(button)
		button.focus_neighbor_right = button.get_path_to(button)
