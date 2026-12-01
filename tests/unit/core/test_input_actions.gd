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
	var path := "user://test_settings_%s.cfg" % InstanceId.generate()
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
