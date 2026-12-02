class_name InputActions
extends RefCounted
## Mapa padrão de ações do jogo (P-02, ACE-001, ADR 0009).
##
## As ações são definidas aqui, em código, e registradas no InputMap ao iniciar.
## Toda ação tem atalho de teclado ou mouse E de gamepad, exceto as listadas em
## `DEVICE_SPECIFIC` (a mira por analógico existe só no gamepad; no teclado a mira é o mouse).

const DEADZONE := 0.25

## Ações que, por natureza, existem num único tipo de dispositivo.
const DEVICE_SPECIFIC: Array[StringName] = [&"aim_left", &"aim_right", &"aim_up", &"aim_down"]

## Ações de desenvolvimento, fora da regra ACE-001. Não existem em builds de distribuição.
## O carregar fica no F4: no editor, o F9 também pausa o jogo incorporado (barra Game).
const DEBUG_ACTIONS: Array[StringName] = [&"debug_quick_save", &"debug_quick_load", &"debug_time_skip"]


## Ação → lista de eventos padrão.
static func build_defaults() -> Dictionary[StringName, Array]:
	return {
		&"move_left": [_key(KEY_A), _key(KEY_LEFT), _axis(JOY_AXIS_LEFT_X, -1.0)],
		&"move_right": [_key(KEY_D), _key(KEY_RIGHT), _axis(JOY_AXIS_LEFT_X, 1.0)],
		&"move_up": [_key(KEY_W), _key(KEY_UP), _axis(JOY_AXIS_LEFT_Y, -1.0)],
		&"move_down": [_key(KEY_S), _key(KEY_DOWN), _axis(JOY_AXIS_LEFT_Y, 1.0)],
		&"sprint": [_key(KEY_SHIFT), _button(JOY_BUTTON_LEFT_STICK)],
		&"dodge": [_key(KEY_SPACE), _button(JOY_BUTTON_B)],
		&"interact": [_key(KEY_E), _button(JOY_BUTTON_A)],
		&"attack_primary": [_mouse(MOUSE_BUTTON_LEFT), _axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)],
		&"ability_primary": [_mouse(MOUSE_BUTTON_RIGHT), _axis(JOY_AXIS_TRIGGER_LEFT, 1.0)],
		&"ability_1": [_key(KEY_1), _button(JOY_BUTTON_DPAD_UP)],
		&"ability_2": [_key(KEY_2), _button(JOY_BUTTON_DPAD_RIGHT)],
		&"ability_3": [_key(KEY_3), _button(JOY_BUTTON_DPAD_DOWN)],
		&"ability_4": [_key(KEY_4), _button(JOY_BUTTON_DPAD_LEFT)],
		&"inventory_toggle": [_key(KEY_TAB), _button(JOY_BUTTON_Y)],
		&"map_toggle": [_key(KEY_M), _button(JOY_BUTTON_BACK)],
		&"pause_menu": [_key(KEY_ESCAPE), _button(JOY_BUTTON_START)],
		&"build_toggle": [_key(KEY_B), _button(JOY_BUTTON_RIGHT_STICK)],
		&"build_rotate": [_key(KEY_R), _button(JOY_BUTTON_RIGHT_SHOULDER)],
		&"build_next": [_key(KEY_Q), _button(JOY_BUTTON_LEFT_SHOULDER)],
		&"build_confirm": [_mouse(MOUSE_BUTTON_LEFT), _button(JOY_BUTTON_A)],
		&"build_cancel": [_mouse(MOUSE_BUTTON_RIGHT), _button(JOY_BUTTON_B)],
		&"build_remove_mode": [_key(KEY_X), _button(JOY_BUTTON_Y)],
		&"creature_command": [_key(KEY_C), _mouse(MOUSE_BUTTON_MIDDLE), _button(JOY_BUTTON_X)],
		&"aim_left": [_axis(JOY_AXIS_RIGHT_X, -1.0)],
		&"aim_right": [_axis(JOY_AXIS_RIGHT_X, 1.0)],
		&"aim_up": [_axis(JOY_AXIS_RIGHT_Y, -1.0)],
		&"aim_down": [_axis(JOY_AXIS_RIGHT_Y, 1.0)],
		&"debug_quick_save": [_key(KEY_F5)],
		&"debug_quick_load": [_key(KEY_F4)],
		&"debug_time_skip": [_key(KEY_T)],
	}


## Se as ferramentas de desenvolvimento existem nesta build. Em builds de distribuição
## (exportadas sem depuração) as ações `debug_*` nem são registradas (ACE-001).
static func debug_tools_enabled() -> bool:
	return OS.is_debug_build()


## Registra (ou restaura) o mapa padrão no InputMap.
static func register_defaults(include_debug: bool = debug_tools_enabled()) -> void:
	var defaults := build_defaults()
	for action: StringName in defaults:
		if action in DEBUG_ACTIONS and not include_debug:
			if InputMap.has_action(action):
				InputMap.erase_action(action)
			continue
		if not InputMap.has_action(action):
			InputMap.add_action(action, DEADZONE)
		InputMap.action_erase_events(action)
		for event: InputEvent in defaults[action]:
			InputMap.action_add_event(action, event)


static func is_keyboard_or_mouse(event: InputEvent) -> bool:
	return event is InputEventKey or event is InputEventMouseButton


static func is_gamepad(event: InputEvent) -> bool:
	return event is InputEventJoypadButton or event is InputEventJoypadMotion


static func _key(keycode: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = keycode
	return event


static func _mouse(button: MouseButton) -> InputEventMouseButton:
	var event := InputEventMouseButton.new()
	event.button_index = button
	return event


static func _button(button: JoyButton) -> InputEventJoypadButton:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	return event


static func _axis(axis: JoyAxis, value: float) -> InputEventJoypadMotion:
	var event := InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = value
	return event
