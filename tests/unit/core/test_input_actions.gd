extends GutTest
## Testes do mapa de ações (ACE-001, ACE-002).


# REGRA: ACE-001
func test_every_game_action_has_keyboard_and_gamepad_binding() -> void:
	var defaults := InputActions.build_defaults()
	for action: StringName in defaults:
		if action in InputActions.DEVICE_SPECIFIC or action in InputActions.DEBUG_ACTIONS:
			continue
		var has_keyboard := false
		var has_gamepad := false
		for event: InputEvent in defaults[action]:
			has_keyboard = has_keyboard or InputActions.is_keyboard_or_mouse(event)
			has_gamepad = has_gamepad or InputActions.is_gamepad(event)
		assert_true(has_keyboard, "%s sem atalho de teclado ou mouse" % action)
		assert_true(has_gamepad, "%s sem atalho de gamepad" % action)


# REGRA: ACE-001
func test_registered_actions_exist_in_input_map() -> void:
	InputActions.register_defaults()
	for action: StringName in InputActions.build_defaults():
		assert_true(InputMap.has_action(action), String(action))
		assert_gt(InputMap.action_get_events(action).size(), 0, String(action))


# REGRA: ACE-001
func test_debug_actions_are_left_out_of_distribution_builds() -> void:
	InputActions.register_defaults(false)
	for action: StringName in InputActions.DEBUG_ACTIONS:
		assert_false(InputMap.has_action(action), String(action))
	assert_true(InputMap.has_action(&"move_left"))
	InputActions.register_defaults(true)
	for action: StringName in InputActions.DEBUG_ACTIONS:
		assert_true(InputMap.has_action(action), String(action))


# REGRA: ACE-002
func test_binding_codec_round_trip() -> void:
	for event: InputEvent in [InputActions._key(KEY_F), InputActions._mouse(MOUSE_BUTTON_RIGHT), InputActions._button(JOY_BUTTON_X), InputActions._axis(JOY_AXIS_LEFT_Y, -0.7)]:
		var decoded := InputBindingCodec.decode(JSON.parse_string(JSON.stringify(InputBindingCodec.encode(event))))
		assert_not_null(decoded)
		assert_eq(decoded.get_class(), event.get_class())
		assert_true(decoded.is_match(event, true), event.as_text())


# REGRA: ACE-002
func test_codec_rejects_invalid_data() -> void:
	for data: Variant in [null, 3, {}, {"type": "key"}, {"type": "x", "code": 1}, {"type": "joy_axis", "code": 1}]:
		assert_null(InputBindingCodec.decode(data), str(data))


# REGRA: ACE-002
func test_remapped_binding_survives_reload_from_disk() -> void:
	var path := "user://test_settings_%s.json" % InstanceId.generate()
	InputActions.register_defaults()
	InputMap.action_erase_events(&"interact")
	InputMap.action_add_event(&"interact", InputActions._key(KEY_F))
	InputMap.action_add_event(&"interact", InputActions._button(JOY_BUTTON_Y))
	var settings := PlayerSettings.new(path)
	settings.store_binding(&"interact")
	assert_eq(settings.save_to_disk(), OK)
	InputActions.register_defaults()
	var reloaded := PlayerSettings.new(path)
	assert_eq(reloaded.load_from_disk(), OK)
	reloaded.apply_bindings()
	var events := InputMap.action_get_events(&"interact")
	assert_eq(events.size(), 2)
	assert_true(events[0].is_match(InputActions._key(KEY_F), true))
	InputActions.register_defaults()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


# REGRA: ACE-002
# Preferências são dados, nunca objetos: um arquivo forjado com Object(...) é recusado (PER-004).
func test_settings_file_with_objects_or_wrong_shape_is_refused() -> void:
	var path := "user://test_settings_%s.json" % InstanceId.generate()
	for text: String in [
		'[input]\nmove_left=Object(RefCounted,"script":null)\n',
		'["não", "é", "dicionário"]',
		'{"input": 3}',
	]:
		var file := FileAccess.open(path, FileAccess.WRITE)
		file.store_string(text)
		file.close()
		var settings := PlayerSettings.new(path)
		assert_ne(settings.load_from_disk(), OK, text)
		assert_eq(settings.get_value("input", "move_left", "padrão"), "padrão", text)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


# REGRA: ACE-008
# Remapear para um botão que já tem outro papel no mesmo contexto é recusado, sem mudar nada.
func test_rebind_refuses_a_button_already_used_in_the_same_context() -> void:
	InputActions.register_defaults()
	var interact_key := InputActions._key(KEY_E)
	assert_eq(Settings.rebind(&"inventory_toggle", [interact_key] as Array[InputEvent]), ERR_ALREADY_IN_USE)
	assert_false(InputMap.action_has_event(&"inventory_toggle", interact_key))
	InputActions.register_defaults()
