class_name CraftingPanel
extends PanelContainer
## Fabricação na bancada (PRD-004): lista as receitas com os ingredientes e o que há (inventário
## e baús). Navegável por foco (ACE-003); A ou Enter fabrica; B, Esc ou I fecha. Quem fabrica é a
## sessão: o painel só mostra e pede.

signal message(text: String)

var _list := VBoxContainer.new()
var _buttons: Array[Button] = []
var _recipes: Array[RecipeDefinition] = []


static func create() -> CraftingPanel:
	var panel := CraftingPanel.new()
	panel._build()
	return panel


func _build() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	var background := StyleBoxFlat.new()
	background.bg_color = InventoryPanel.BACKGROUND_COLOR
	background.border_color = InventoryPanel.BORDER_COLOR
	background.set_border_width_all(1)
	background.set_content_margin_all(5)
	add_theme_stylebox_override(&"panel", background)
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 3)
	add_child(column)
	var title := Label.new()
	title.text = tr("craft.title")
	title.add_theme_font_size_override(&"font_size", InventoryPanel.FONT_SIZE)
	column.add_child(title)
	_list.add_theme_constant_override(&"separation", 2)
	column.add_child(_list)
	var hint := Label.new()
	hint.text = tr("craft.hint")
	hint.add_theme_font_size_override(&"font_size", InventoryPanel.SMALL_FONT)
	column.add_child(hint)


func _ready() -> void:
	InputRouter.action_pressed.connect(_on_action)


func open() -> void:
	if visible:
		return
	_recipes.clear()
	for definition: GameDefinition in GameSession.registry.get_all("recipe"):
		_recipes.append(definition as RecipeDefinition)
	_rebuild()
	visible = true
	InputRouter.contexts.push(InputActions.Context.MODAL, self)
	reset_size()
	position = ((get_viewport_rect().size - size) * 0.5).floor()
	if not _buttons.is_empty():
		_buttons[0].grab_focus()


func close() -> void:
	if not visible:
		return
	visible = false
	var focused := get_viewport().gui_get_focus_owner()
	if focused != null and is_ancestor_of(focused):
		focused.release_focus()
	InputRouter.contexts.pop(self)


func _on_action(action: StringName) -> void:
	if not visible or not InputRouter.contexts.is_top(self) or InputRouter.event_context != InputActions.Context.MODAL:
		return
	if action in [&"ui_cancel", &"inventory_toggle"]:
		close()


func _rebuild() -> void:
	var focused := _buttons.find(get_viewport().gui_get_focus_owner()) if is_inside_tree() else -1
	for button: Button in _buttons:
		button.queue_free()
	_buttons.clear()
	var provider := GameSession.material_provider()
	for index: int in _recipes.size():
		var recipe := _recipes[index]
		var available := provider.has_all(recipe.ingredient_map())
		var button := Button.new()
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.add_theme_font_size_override(&"font_size", InventoryPanel.SMALL_FONT)
		button.text = _describe(recipe, provider, available)
		button.icon = GeneratedArt.item_icon(GameSession.inventory.get_definition(recipe.result_id).icon_name)
		button.modulate = Color.WHITE if available else Color(1, 1, 1, 0.6)
		var focus := StyleBoxFlat.new()
		focus.draw_center = false
		focus.border_color = InventoryPanel.FOCUS_COLOR
		focus.set_border_width_all(1)
		button.add_theme_stylebox_override(&"focus", focus)
		button.pressed.connect(_craft.bind(recipe.id))
		_list.add_child(button)
		_buttons.append(button)
	if focused >= 0 and focused < _buttons.size():
		_buttons[focused].grab_focus.call_deferred()


## "✓ Corda de vínculo ×2 — Fibra 4/6, Madeira 1/3": marcador e números, não só cor (ACE-005).
func _describe(recipe: RecipeDefinition, provider: MaterialProvider, available: bool) -> String:
	var result := GameSession.inventory.get_definition(recipe.result_id)
	var parts := PackedStringArray()
	for amount: ItemAmount in recipe.ingredients:
		parts.append("%s %d/%d" % [tr(GameSession.inventory.get_definition(amount.item_id).name_key), provider.count_of(amount.item_id), amount.count])
	var mark := tr("craft.mark.ready") if available else tr("craft.mark.missing")
	return "%s %s ×%d — %s" % [mark, tr(result.name_key), recipe.result_count, ", ".join(parts)]


func _craft(recipe_id: StringName) -> void:
	var result := GameSession.craft(recipe_id)
	var recipe := GameSession.registry.get_definition(recipe_id) as RecipeDefinition
	var key: String = Crafting.MESSAGE_KEYS[result.status]
	message.emit(tr(key) % tr(GameSession.inventory.get_definition(recipe.result_id).name_key) if result.status == Crafting.Status.CRAFTED else tr(key))
	_rebuild()
