class_name WorldClock
extends RefCounted
## Relógio único do mundo (TMP-001) com ticks fixos de simulação (TMP-002).
##
## O tempo só avança por `advance()`, chamado pela sessão fora de pausa.
## Testes avançam o relógio à mão.

## Um tick de simulação de `step_seconds` segundos de jogo.
signal ticked(step_seconds: float)
## Um salto de tempo (ferramenta de desenvolvimento): o relógio avança de uma vez, sem ticks.
## Quem simula por tempo recupera o intervalo inteiro de uma vez, por segmento (TMP-003).
signal skipped(game_seconds: float)

const SAVE_KEY := "clock"
const SAVE_VERSION := 1

var settings: ClockSettings
var paused: bool = false
## Multiplicador de velocidade (1 = tempo normal). Usado por ferramentas de desenvolvimento.
var time_scale: float = 1.0

## Segundos de jogo decorridos desde o início da partida.
var elapsed_seconds: float = 0.0
var _accumulator: float = 0.0


func _init(clock_settings: ClockSettings) -> void:
	assert(clock_settings != null, "WorldClock precisa de ClockSettings")
	settings = clock_settings
	elapsed_seconds = settings.start_time_of_day * settings.day_length_seconds


func get_tick_interval() -> float:
	return 1.0 / settings.ticks_per_second


## Avança o relógio por `real_delta` segundos reais e devolve quantos ticks foram emitidos.
func advance(real_delta: float) -> int:
	if paused or real_delta <= 0.0:
		return 0
	var delta := real_delta * time_scale
	elapsed_seconds += delta
	_accumulator += delta
	var interval := get_tick_interval()
	var emitted := 0
	while _accumulator >= interval and emitted < settings.max_ticks_per_frame:
		_accumulator -= interval
		emitted += 1
		ticked.emit(interval)
	if emitted == settings.max_ticks_per_frame:
		# O excedente é descartado do acumulador, nunca do tempo decorrido.
		_accumulator = minf(_accumulator, interval)
	return emitted


## Avança o relógio em horas de jogo de uma vez. Devolve os segundos de jogo avançados.
func skip_hours(hours: float) -> float:
	if hours <= 0.0:
		return 0.0
	var game_seconds := hours / 24.0 * settings.day_length_seconds
	elapsed_seconds += game_seconds
	skipped.emit(game_seconds)
	return game_seconds


## Hora do dia de 0 (meia-noite) a 1.
func get_time_of_day() -> float:
	return fposmod(elapsed_seconds, settings.day_length_seconds) / settings.day_length_seconds


## Dia atual, começando em 1.
func get_day() -> int:
	return int(floorf(elapsed_seconds / settings.day_length_seconds)) + 1


func is_night() -> bool:
	var time := get_time_of_day()
	return time < settings.dawn or time >= settings.dusk


func to_save_data() -> Dictionary:
	return {"version": SAVE_VERSION, "elapsed_seconds": elapsed_seconds}


func validate_save_data(data: Dictionary) -> Error:
	if not SaveCodec.is_number(data.get("elapsed_seconds")) or float(data["elapsed_seconds"]) < 0.0:
		return ERR_INVALID_DATA
	return OK


func load_save_data(data: Dictionary) -> Error:
	var error := validate_save_data(data)
	if error != OK:
		return error
	elapsed_seconds = float(data["elapsed_seconds"])
	_accumulator = 0.0
	return OK
