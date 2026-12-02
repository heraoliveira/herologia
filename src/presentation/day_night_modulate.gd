class_name DayNightModulate
extends CanvasModulate
## Cor ambiente pelo relógio do mundo (§1.1, ciclo de dia e noite). Só apresentação.

const NIGHT := Color(0.24, 0.28, 0.46)
const TWILIGHT := Color(0.92, 0.7, 0.58)
const DAY := Color(1, 1, 1)

var _gradient := Gradient.new()


func _ready() -> void:
	GameSession.session_started.connect(_rebuild)
	if GameSession.active:
		_rebuild()


func _rebuild() -> void:
	var settings := GameSession.clock.settings
	_gradient = Gradient.new()
	_gradient.set_offset(0, 0.0)
	_gradient.set_color(0, NIGHT)
	_gradient.set_offset(1, 1.0)
	_gradient.set_color(1, NIGHT)
	for point: Array in [
		[settings.dawn - 0.04, NIGHT], [settings.dawn, TWILIGHT], [settings.dawn + 0.06, DAY],
		[settings.dusk - 0.06, DAY], [settings.dusk, TWILIGHT], [settings.dusk + 0.04, NIGHT],
	]:
		_gradient.add_point(clampf(point[0], 0.0, 1.0), point[1])


func _process(_delta: float) -> void:
	if GameSession.active:
		color = _gradient.sample(GameSession.clock.get_time_of_day())


## Quanto a cena está escura, de 0 (dia) a 1 (noite fechada). Usado para acender luzes.
static func darkness(time_of_day: float, settings: ClockSettings) -> float:
	var to_dawn := absf(time_of_day - settings.dawn)
	var to_dusk := absf(time_of_day - settings.dusk)
	if time_of_day > settings.dawn + 0.06 and time_of_day < settings.dusk - 0.06:
		return 0.0
	var edge := minf(to_dawn, to_dusk)
	if time_of_day < settings.dawn or time_of_day > settings.dusk:
		return clampf(0.5 + edge / 0.08, 0.5, 1.0)
	return clampf(0.5 - edge / 0.12, 0.0, 0.5)
