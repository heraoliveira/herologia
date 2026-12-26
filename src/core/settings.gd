extends Node
## Autoload `Settings`: registra o mapa de ações e aplica as preferências do jogador
## antes de qualquer tela (ADR 0009, ACE-001, ACE-002).

## Emitido quando o jogador passa a usar outro tipo de dispositivo (teclado e mouse ↔ gamepad).
signal input_device_changed(using_gamepad: bool)

## Força mínima de um analógico para contar como uso do gamepad.
const STICK_ACTIVITY := 0.4

var preferences := PlayerSettings.new()
## Se o último dispositivo usado foi um gamepad. A interface mostra os atalhos dele.
var using_gamepad: bool = false


func _ready() -> void:
	InputActions.register_defaults()
	if preferences.load_from_disk() != OK:
		push_warning("Settings: preferências ilegíveis; usando os padrões")
		return
	preferences.apply_bindings()


func _input(event: InputEvent) -> void:
	var gamepad := using_gamepad
	if event is InputEventJoypadButton:
		gamepad = true
	elif event is InputEventJoypadMotion:
		gamepad = gamepad or absf((event as InputEventJoypadMotion).axis_value) > STICK_ACTIVITY
	elif event is InputEventKey or event is InputEventMouseButton or event is InputEventMouseMotion:
		gamepad = false
	if gamepad != using_gamepad:
		using_gamepad = gamepad
		input_device_changed.emit(using_gamepad)


## Troca os atalhos de uma ação e salva.
func rebind(action: StringName, events: Array[InputEvent]) -> Error:
	if not InputMap.has_action(action) or events.is_empty():
		return ERR_INVALID_PARAMETER
	if _conflicts(action, events):
		return ERR_ALREADY_IN_USE
	InputMap.action_erase_events(action)
	for event: InputEvent in events:
		InputMap.action_add_event(action, event)
	preferences.store_binding(action)
	return preferences.save_to_disk()


## Um botão não pode ter dois papéis no mesmo contexto (ACE-008).
func _conflicts(action: StringName, events: Array[InputEvent]) -> bool:
	for context: int in InputActions.Context.values():
		if not InputActions.allows(context, action):
			continue
		for other: StringName in InputActions.actions_for(context):
			if other == action or not InputMap.has_action(other):
				continue
			for event: InputEvent in events:
				if InputMap.action_has_event(other, event):
					return true
	return false


## Volta todos os atalhos ao padrão e salva.
func reset_bindings() -> Error:
	InputActions.register_defaults()
	preferences.clear_bindings()
	return preferences.save_to_disk()
