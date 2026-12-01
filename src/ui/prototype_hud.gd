class_name PrototypeHud
extends CanvasLayer
## Interface mínima do protótipo técnico: hora, modo, nível, FPS e ajuda conforme o dispositivo.
## Todo texto vem de chaves de tradução (GER-006).

const MESSAGE_SECONDS := 2.5

var world: TechPrototype

var _status := Label.new()
var _help := Label.new()
var _message := Label.new()
var _message_timer: float = 0.0


func _ready() -> void:
	for label: Label in [_status, _help, _message]:
		label.add_theme_font_size_override(&"font_size", 8)
		label.add_theme_color_override(&"font_outline_color", Color(0, 0, 0, 0.85))
		label.add_theme_constant_override(&"outline_size", 3)
		add_child(label)
	_status.position = Vector2(6, 4)
	_help.position = Vector2(6, 340)
	_message.position = Vector2(260, 20)
	EventBus.game_saved.connect(func(_slot: String) -> void: _show_message(tr("save.saved")))
	EventBus.game_loaded.connect(func(_slot: String) -> void: _show_message(tr("save.loaded")))
	EventBus.persistence_failed.connect(func(_slot: String, key: String) -> void: _show_message(tr(key)))


func _show_message(text: String) -> void:
	_message.text = text
	_message_timer = MESSAGE_SECONDS


func _process(delta: float) -> void:
	_message_timer -= delta
	_message.visible = _message_timer > 0.0
	if world == null or not GameSession.active:
		return
	var clock := GameSession.clock
	var minutes := int(clock.get_time_of_day() * 24.0 * 60.0)
	var lines := PackedStringArray()
	var time_line := "%s  %s" % [tr("hud.day") % clock.get_day(), tr("hud.time") % [floori(minutes / 60.0), minutes % 60]]
	if clock.is_night():
		time_line += "  " + tr("hud.night")
	lines.append(time_line)
	lines.append(tr("hud.elevation") % world.player.elevation)
	var build := world.build_controller
	if build.active:
		lines.append(tr("hud.mode.build") % tr(build.get_selected_name_key()))
		lines.append(tr(build.reason_key))
	else:
		lines.append(tr("hud.mode.explore"))
	lines.append(tr("hud.fps") % Engine.get_frames_per_second())
	_status.text = "\n".join(lines)
	var pad := Settings.using_gamepad
	if build.active:
		_help.text = tr("hud.help.build_pad" if pad else "hud.help.build")
	else:
		_help.text = tr("hud.help.explore_pad" if pad else "hud.help.explore")
