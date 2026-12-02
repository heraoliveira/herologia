class_name InputBindingCodec
extends RefCounted
## Converte eventos de entrada em dicionários simples para as preferências (ACE-002).
## Não serializa objetos: só tipos e números, validados na leitura.


static func encode(event: InputEvent) -> Dictionary:
	if event is InputEventKey:
		return {"type": "key", "code": (event as InputEventKey).physical_keycode}
	if event is InputEventMouseButton:
		return {"type": "mouse", "code": (event as InputEventMouseButton).button_index}
	if event is InputEventJoypadButton:
		return {"type": "joy_button", "code": (event as InputEventJoypadButton).button_index}
	if event is InputEventJoypadMotion:
		var motion := event as InputEventJoypadMotion
		return {"type": "joy_axis", "code": motion.axis, "value": signf(motion.axis_value)}
	return {}


## Devolve o evento, ou `null` se os dados forem inválidos.
static func decode(data: Variant) -> InputEvent:
	if not data is Dictionary:
		return null
	var entry := data as Dictionary
	if not SaveCodec.is_integer(entry.get("code")):
		return null
	var code := int(entry["code"])
	match entry.get("type"):
		"key":
			var key := InputEventKey.new()
			key.physical_keycode = code as Key
			return key
		"mouse":
			var mouse := InputEventMouseButton.new()
			mouse.button_index = code as MouseButton
			return mouse
		"joy_button":
			var button := InputEventJoypadButton.new()
			button.button_index = code as JoyButton
			return button
		"joy_axis":
			if not SaveCodec.is_number(entry.get("value")):
				return null
			var motion := InputEventJoypadMotion.new()
			motion.axis = code as JoyAxis
			motion.axis_value = signf(float(entry["value"]))
			return motion
	return null
