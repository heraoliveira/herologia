class_name WorldClock
extends RefCounted
## Relógio único do mundo (TMP-001) que entrega o tempo aos sistemas sem perder nem repetir
## nenhum intervalo (TMP-002, TMP-005, ADR 0016).
##
## - `elapsed_seconds` é o tempo do mundo (o que a hora do dia mostra).
## - `processed_seconds` é até onde os consumidores já foram avançados. O que falta é o atraso.
## - Consumidores implementam `advance_time(from_seconds, to_seconds)` e, se tiverem instantes
##   em que algo muda (um recurso que volta, uma receita que termina), `next_time_boundary(after)`.
##   Cada instante entre o início da partida e `processed_seconds` é entregue uma única vez.
## - Por quadro, no máximo `max_ticks_per_frame` passos. Em execução normal cada passo é um tick
##   fixo; atrasado (travada, queda de FPS), os passos crescem até `max_segment_seconds` para
##   recuperar o atraso sem descartar tempo. Saltos e saves processam tudo de uma vez.
## - Os passos nunca atravessam um instante de mudança declarado por um consumidor (R3).

## Emitido depois de cada passo entregue aos consumidores.
signal advanced(from_seconds: float, to_seconds: float)

const SAVE_KEY := "clock"
const SAVE_VERSION := 2
## Diferença abaixo da qual dois instantes são o mesmo (erro de ponto flutuante).
const EPSILON := 0.000001

var settings: ClockSettings
var paused: bool = false

## Segundos de jogo decorridos desde o início da partida.
var elapsed_seconds: float = 0.0
## Até onde os consumidores foram avançados (sempre <= elapsed_seconds).
var processed_seconds: float = 0.0

var _consumers: Array[Object] = []


func _init(clock_settings: ClockSettings) -> void:
	assert(clock_settings != null, "WorldClock precisa de ClockSettings")
	settings = clock_settings
	elapsed_seconds = settings.start_time_of_day * settings.day_length_seconds
	processed_seconds = elapsed_seconds


func get_tick_interval() -> float:
	return 1.0 / settings.ticks_per_second


## Tempo do mundo que os consumidores ainda não receberam.
func get_backlog() -> float:
	return maxf(elapsed_seconds - processed_seconds, 0.0)


## Registra um consumidor. A ordem de registro é a ordem em que eles recebem cada passo.
func add_consumer(consumer: Object) -> void:
	assert(consumer.has_method("advance_time"), "consumidor sem advance_time(from, to)")
	if not consumer in _consumers:
		_consumers.append(consumer)


func remove_consumer(consumer: Object) -> void:
	_consumers.erase(consumer)


## Avança o mundo por `real_delta` segundos e entrega o tempo com o orçamento de um quadro.
## Devolve quantos passos foram entregues.
func advance(real_delta: float) -> int:
	if paused or real_delta <= 0.0:
		return 0
	elapsed_seconds += real_delta
	return _process_backlog(settings.max_ticks_per_frame)


## Avança o relógio em horas de jogo de uma vez e entrega todo o período (sem orçamento).
## Devolve os segundos de jogo avançados.
func skip_hours(hours: float) -> float:
	if hours <= 0.0:
		return 0.0
	var game_seconds := hours / 24.0 * settings.day_length_seconds
	elapsed_seconds += game_seconds
	catch_up()
	return game_seconds


## Entrega todo o atraso, inclusive a fração menor que um tick. Usado por saltos e antes de
## salvar, para o save refletir o estado real (TMP-003, R9).
func catch_up() -> int:
	var steps := 0
	while get_backlog() > EPSILON:
		steps += _step(minf(get_backlog(), settings.max_segment_seconds))
	processed_seconds = elapsed_seconds
	return steps


func _process_backlog(budget: int) -> int:
	var interval := get_tick_interval()
	var steps := 0
	while steps < budget:
		var backlog := get_backlog()
		if backlog + EPSILON < interval:
			break # menos de um tick: espera o próximo quadro
		var remaining := budget - steps
		var length := interval
		if backlog > interval * float(remaining):
			# Atrasado: passos maiores (múltiplos do tick), para recuperar sem perder tempo.
			length = minf(ceilf(backlog / float(remaining) / interval) * interval, settings.max_segment_seconds)
			length = maxf(length, interval)
		steps += _step(length)
	return steps


func _step(length: float) -> int:
	var from := processed_seconds
	var to := minf(from + length, elapsed_seconds)
	var boundary := _next_boundary(from)
	if boundary > from + EPSILON and boundary < to:
		to = boundary
	for consumer: Object in _consumers:
		consumer.call("advance_time", from, to)
	processed_seconds = to
	advanced.emit(from, to)
	return 1


func _next_boundary(after: float) -> float:
	var earliest := INF
	for consumer: Object in _consumers:
		if consumer.has_method("next_time_boundary"):
			earliest = minf(earliest, float(consumer.call("next_time_boundary", after)))
	return earliest


## Hora do dia de 0 (meia-noite) a 1.
func get_time_of_day() -> float:
	return fposmod(elapsed_seconds, settings.day_length_seconds) / settings.day_length_seconds


## Dia atual, começando em 1.
func get_day() -> int:
	return int(floorf(elapsed_seconds / settings.day_length_seconds)) + 1


func is_night() -> bool:
	var time := get_time_of_day()
	return time < settings.dawn or time >= settings.dusk


## Coloca o relógio num instante, sem entregar o intervalo a ninguém (ferramentas de captura e
## medição, e carregamento). Não use em gameplay.
func set_time(seconds: float) -> void:
	elapsed_seconds = maxf(seconds, 0.0)
	processed_seconds = elapsed_seconds


func to_save_data() -> Dictionary:
	return {"version": SAVE_VERSION, "elapsed_seconds": elapsed_seconds, "processed_seconds": processed_seconds}


func validate_save_data(data: Dictionary) -> Error:
	if not SaveCodec.is_number(data.get("elapsed_seconds")) or not SaveCodec.is_number(data.get("processed_seconds")):
		return ERR_INVALID_DATA
	var elapsed := float(data["elapsed_seconds"])
	var processed := float(data["processed_seconds"])
	if elapsed < 0.0 or processed < 0.0 or processed > elapsed + EPSILON:
		return ERR_INVALID_DATA
	return OK


func load_save_data(data: Dictionary) -> Error:
	var error := validate_save_data(data)
	if error != OK:
		return error
	elapsed_seconds = float(data["elapsed_seconds"])
	processed_seconds = minf(float(data["processed_seconds"]), elapsed_seconds)
	return OK
