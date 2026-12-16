extends GutTest
## Contextos de entrada e roteamento (ACE-008): só as ações do contexto ativo chegam ao jogo; uma
## interface modal consome tudo; fechar devolve o contexto anterior. Eventos simulados de teclado
## e de gamepad (sem controle físico).

var contexts: InputContexts
var router: Node
var received: Array[StringName] = []


func before_each() -> void:
	InputActions.register_defaults(true)
	router = add_child_autofree(preload("res://src/core/input/input_router.gd").new())
	contexts = router.contexts
	received.clear()
	router.action_pressed.connect(func(action: StringName) -> void: received.append(action))


func _button(button: JoyButton) -> InputEventJoypadButton:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = true
	return event


func _key(key: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.pressed = true
	return event


# REGRA: ACE-008
func test_same_button_means_different_actions_in_different_contexts() -> void:
	router.route(_button(JOY_BUTTON_A))
	assert_eq(received, [&"interact"] as Array[StringName])
	var builder := RefCounted.new()
	contexts.push(InputActions.Context.BUILD, builder)
	router.route(_button(JOY_BUTTON_A))
	assert_eq(received, [&"interact", &"build_confirm"] as Array[StringName])


# REGRA: ACE-008
func test_modal_blocks_world_commands_and_consumes_everything() -> void:
	var panel := RefCounted.new()
	contexts.push(InputActions.Context.MODAL, panel)
	assert_true(router.route(_button(JOY_BUTTON_A)), "consumido")
	assert_true(router.route(_key(KEY_B)), "construir não passa")
	assert_true(router.route(_key(KEY_C)), "comando de criatura não passa")
	assert_eq(received, [] as Array[StringName])
	router.route(_button(JOY_BUTTON_Y))
	assert_eq(received, [&"inventory_toggle"] as Array[StringName])
	assert_false(router.is_held(&"sprint"))
	assert_eq(router.get_vector(&"move_left", &"move_right", &"move_up", &"move_down"), Vector2.ZERO)


# REGRA: ACE-008
func test_closing_returns_to_the_previous_context() -> void:
	var builder := RefCounted.new()
	var panel := RefCounted.new()
	contexts.push(InputActions.Context.BUILD, builder)
	contexts.push(InputActions.Context.MODAL, panel)
	assert_true(contexts.is_top(panel))
	assert_true(contexts.pop(panel))
	assert_eq(contexts.current(), InputActions.Context.BUILD)
	contexts.push(InputActions.Context.MODAL, panel)
	contexts.pop(builder)
	assert_eq(contexts.current(), InputActions.Context.MODAL, "sair da construção por baixo não fecha o painel")
	contexts.pop(panel)
	assert_eq(contexts.current(), InputActions.Context.WORLD)


# REGRA: ACE-008
func test_no_two_actions_share_an_input_within_a_context() -> void:
	var defaults := InputActions.build_defaults()
	for context: InputActions.Context in [InputActions.Context.WORLD, InputActions.Context.BUILD, InputActions.Context.MODAL]:
		var actions := InputActions.actions_for(context)
		for first: int in actions.size():
			for second: int in range(first + 1, actions.size()):
				for a: InputEvent in _events(defaults, actions[first]):
					for b: InputEvent in _events(defaults, actions[second]):
						assert_false(a.is_match(b, true), "%s e %s usam %s no contexto %d" % [actions[first], actions[second], a.as_text(), context])


func _events(defaults: Dictionary, action: StringName) -> Array:
	if defaults.has(action):
		return defaults[action]
	return InputMap.action_get_events(action) if InputMap.has_action(action) else []


# REGRA: ACE-001
func test_every_routed_action_exists_in_the_input_map() -> void:
	for context: InputActions.Context in [InputActions.Context.WORLD, InputActions.Context.BUILD, InputActions.Context.MODAL]:
		for action: StringName in InputActions.actions_for(context):
			assert_true(InputMap.has_action(action), String(action))


# REGRA: ACE-008
# Correr com Shift segurado não impede as outras ações do teclado.
func test_held_modifier_does_not_block_actions() -> void:
	var event := _key(KEY_E)
	event.shift_pressed = true
	router.route(event)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.shift_pressed = true
	router.route(click)
	assert_eq(received, [&"interact", &"attack_primary"] as Array[StringName])


# REGRA: ACE-008
# Um ouvinte que abre uma interface modal durante a entrega não faz a mesma ação valer como
# ação da interface para os ouvintes seguintes.
func test_action_keeps_the_context_it_was_pressed_in() -> void:
	var panel := RefCounted.new()
	var seen_contexts: Array[int] = []
	router.action_pressed.connect(func(_action: StringName) -> void:
		contexts.push(InputActions.Context.MODAL, panel))
	router.action_pressed.connect(func(_action: StringName) -> void:
		seen_contexts.append(router.event_context))
	router.route(_key(KEY_I))
	assert_eq(contexts.current(), InputActions.Context.MODAL)
	assert_eq(seen_contexts, [InputActions.Context.WORLD] as Array[int])
