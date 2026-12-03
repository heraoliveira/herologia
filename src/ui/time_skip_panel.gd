class_name TimeSkipPanel
extends PanelContainer
## Painel de desenvolvimento para passar o tempo de uma vez (de 1 a 48 horas de jogo).
## Pausa o jogo enquanto está aberto e é modal (ACE-008): nada chega ao mundo. Funciona com
## mouse, teclado (setas, Enter, Esc) e gamepad (direcional, A, B).

## Horas escolhidas.
signal skipped(hours: int)

const MIN_HOURS := 1
const MAX_HOURS := 48
const DEFAULT_HOURS := 8
const FONT_SIZE := 8

var _hours := HSlider.new()
var _value := Label.new()
var _confirm := Button.new()
var _cancel := Button.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	var title := Label.new()
	title.text = tr("time_skip.title")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hours.min_value = MIN_HOURS
	_hours.max_value = MAX_HOURS
	_hours.step = 1
	_hours.value = DEFAULT_HOURS
	_hours.custom_minimum_size = Vector2(140, 12)
	_hours.value_changed.connect(func(_value_changed: float) -> void: _update_value())
	_hours.gui_input.connect(_on_slider_input)
	InputRouter.action_pressed.connect(_on_action)
	_value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_confirm.text = tr("time_skip.confirm")
	_cancel.text = tr("time_skip.cancel")
	_confirm.pressed.connect(_skip)
	_cancel.pressed.connect(close)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_child(_confirm)
	buttons.add_child(_cancel)
	var column := VBoxContainer.new()
	for child: Control in [title, _hours, _value, buttons] as Array[Control]:
		column.add_child(child)
	add_child(column)
	for control: Control in [title, _value, _confirm, _cancel] as Array[Control]:
		control.add_theme_font_size_override(&"font_size", FONT_SIZE)
	_update_value()


func open() -> void:
	visible = true
	InputRouter.contexts.push(InputActions.Context.MODAL, self)
	get_tree().paused = true
	reset_size()
	position = (get_viewport_rect().size - size) * 0.5
	_hours.grab_focus()


func close() -> void:
	visible = false
	InputRouter.contexts.pop(self)
	get_tree().paused = false


func _on_action(action: StringName) -> void:
	if visible and action == &"ui_cancel" and InputRouter.contexts.is_top(self):
		close()


func _on_slider_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_accept"):
		_hours.accept_event()
		_skip()


func _skip() -> void:
	var hours := int(_hours.value)
	if GameSession.clock != null:
		GameSession.clock.skip_hours(float(hours))
	close()
	skipped.emit(hours)


func _update_value() -> void:
	_value.text = tr("time_skip.hours") % int(_hours.value)
