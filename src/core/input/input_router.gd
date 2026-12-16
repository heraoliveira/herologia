extends Node
## Autoload `InputRouter`: única porta de entrada dos comandos do jogo (ACE-008, ADR 0017).
##
## - Interfaces (Control) recebem a entrada antes, pelo foco; o que elas não usam chega aqui.
## - Aqui só passam as ações do contexto ativo, avisadas por `action_pressed`.
## - Com uma interface modal aberta, toda entrada que sobrar é consumida: nada chega ao mundo.
## - Movimento e ações seguradas também são filtrados (`get_vector`, `is_held`).

## Uma ação do contexto ativo foi acionada.
signal action_pressed(action: StringName)

var contexts := InputContexts.new()
## Contexto em que o evento sendo entregue foi acionado. Quem recebe `action_pressed` compara
## com ele, e não com o contexto atual: um ouvinte que abre uma interface no meio da entrega
## não faz outro ouvinte tratar a mesma ação como se fosse do contexto novo.
var event_context: InputActions.Context = InputActions.Context.WORLD


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _unhandled_input(event: InputEvent) -> void:
	if route(event):
		get_viewport().set_input_as_handled()


## Encaminha um evento. Devolve se ele foi consumido.
func route(event: InputEvent) -> bool:
	event_context = contexts.current()
	var actions := contexts.pressed_actions(event)
	for action: StringName in actions:
		action_pressed.emit(action)
	return not actions.is_empty() or (contexts.is_modal() and (event is InputEventKey or event is InputEventJoypadButton or event is InputEventMouseButton))


func is_held(action: StringName) -> bool:
	return contexts.allows(action) and Input.is_action_pressed(action)


func get_vector(negative_x: StringName, positive_x: StringName, negative_y: StringName, positive_y: StringName) -> Vector2:
	if not contexts.allows(negative_x):
		return Vector2.ZERO
	return Input.get_vector(negative_x, positive_x, negative_y, positive_y)
