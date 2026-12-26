extends GutTest
## Testes de WorldClock: hora do dia, entrega do tempo aos consumidores e save (TMP-001 a TMP-005).

var clock: WorldClock


func before_each() -> void:
	var settings := ClockSettings.new()
	settings.day_length_seconds = 100.0
	settings.ticks_per_second = 4.0
	settings.start_time_of_day = 0.0
	settings.dawn = 0.25
	settings.dusk = 0.75
	settings.max_ticks_per_frame = 8
	settings.max_segment_seconds = 10.0
	clock = WorldClock.new(settings)


## Consumidor de teste: soma os intervalos recebidos e confere que eles se encadeiam.
class Recorder:
	extends RefCounted
	var total: float = 0.0
	var calls: int = 0
	var last_to: float = 0.0
	var gaps_or_overlaps: int = 0
	var lengths: Array[float] = []

	func advance_time(from_seconds: float, to_seconds: float) -> void:
		if calls > 0 and not is_equal_approx(from_seconds, last_to):
			gaps_or_overlaps += 1
		total += to_seconds - from_seconds
		lengths.append(to_seconds - from_seconds)
		last_to = to_seconds
		calls += 1


## Consumidor com instantes de mudança: registra se algum passo atravessou um deles.
class Boundaries:
	extends RefCounted
	var marks: Array[float] = [3.3, 17.1, 40.0]
	var crossed: int = 0
	var reached: Array[float] = []

	func advance_time(from_seconds: float, to_seconds: float) -> void:
		for mark: float in marks:
			if from_seconds < mark - WorldClock.EPSILON and to_seconds > mark + WorldClock.EPSILON:
				crossed += 1
			if is_equal_approx(to_seconds, mark):
				reached.append(mark)

	func next_time_boundary(after: float) -> float:
		for mark: float in marks:
			if mark > after + WorldClock.EPSILON:
				return mark
		return INF


# REGRA: TMP-002
func test_small_interval_delivers_fixed_ticks() -> void:
	var recorder := Recorder.new()
	clock.add_consumer(recorder)
	assert_eq(clock.advance(0.1), 0)
	assert_eq(clock.advance(0.2), 1)
	assert_eq(clock.advance(1.0), 4)
	assert_almost_eq(clock.elapsed_seconds, 1.3, 0.0001)
	assert_almost_eq(recorder.total, 1.25, 0.0001)
	for length: float in recorder.lengths:
		assert_almost_eq(length, 0.25, 0.0001)


# REGRA: TMP-005
func test_large_interval_is_never_dropped() -> void:
	var recorder := Recorder.new()
	clock.add_consumer(recorder)
	var steps := clock.advance(25.0)
	assert_eq(steps, 8, "o orçamento por quadro continua valendo")
	assert_almost_eq(recorder.total + clock.get_backlog(), 25.0, 0.0001)
	var frames := 0
	while clock.get_backlog() >= clock.get_tick_interval() and frames < 100:
		clock.advance(0.0001)
		frames += 1
	assert_almost_eq(recorder.total + clock.get_backlog(), clock.elapsed_seconds, 0.0001)
	assert_lt(clock.get_backlog(), clock.get_tick_interval())
	assert_eq(recorder.gaps_or_overlaps, 0)


# REGRA: TMP-005
func test_interval_beyond_tick_budget_is_processed_in_full_over_frames() -> void:
	var recorder := Recorder.new()
	clock.add_consumer(recorder)
	clock.advance(100.0)
	var frames := 1
	while clock.get_backlog() >= clock.get_tick_interval() and frames < 1000:
		clock.advance(0.000001)
		frames += 1
	assert_almost_eq(clock.processed_seconds + clock.get_backlog(), clock.elapsed_seconds, 0.0001)
	assert_gt(recorder.total, 99.75)
	assert_eq(recorder.gaps_or_overlaps, 0)
	for length: float in recorder.lengths:
		assert_true(length <= clock.settings.max_segment_seconds + 0.0001, "passo maior que o segmento máximo")


# REGRA: TMP-005
func test_many_small_and_one_large_interval_give_the_same_total() -> void:
	var small := Recorder.new()
	var large := Recorder.new()
	var other := WorldClock.new(clock.settings)
	clock.add_consumer(small)
	other.add_consumer(large)
	for frame: int in 400:
		clock.advance(0.05)
	other.advance(20.0)
	clock.catch_up()
	other.catch_up()
	assert_almost_eq(small.total, 20.0, 0.0001)
	assert_almost_eq(large.total, 20.0, 0.0001)
	assert_almost_eq(clock.elapsed_seconds, other.elapsed_seconds, 0.0001)


# REGRA: TMP-005
func test_skip_hours_processes_the_whole_period_once() -> void:
	var recorder := Recorder.new()
	clock.add_consumer(recorder)
	clock.advance(1.1)
	var before := recorder.total
	var seconds := clock.skip_hours(30.0)
	assert_almost_eq(seconds, 30.0 / 24.0 * 100.0, 0.0001)
	assert_almost_eq(recorder.total - before, seconds + 0.1, 0.0001, "o salto entrega o período e o atraso que havia")
	assert_almost_eq(clock.get_backlog(), 0.0, 0.0001)
	assert_eq(recorder.gaps_or_overlaps, 0)
	assert_eq(clock.skip_hours(0.0), 0.0)


# REGRA: TMP-005
func test_steps_stop_at_consumer_boundaries() -> void:
	var boundaries := Boundaries.new()
	clock.add_consumer(boundaries)
	clock.skip_hours(24.0)
	assert_eq(boundaries.crossed, 0)
	assert_eq(boundaries.reached, [3.3, 17.1, 40.0] as Array[float])


# REGRA: TMP-001
func test_paused_clock_does_not_advance_or_deliver() -> void:
	var recorder := Recorder.new()
	clock.add_consumer(recorder)
	clock.paused = true
	assert_eq(clock.advance(10.0), 0)
	assert_eq(clock.elapsed_seconds, 0.0)
	assert_eq(recorder.calls, 0)


# REGRA: TMP-005
func test_budget_never_loses_or_duplicates_time() -> void:
	var recorder := Recorder.new()
	clock.add_consumer(recorder)
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	for frame: int in 300:
		clock.advance(rng.randf_range(0.0, 3.0))
	assert_almost_eq(recorder.total + clock.get_backlog(), clock.elapsed_seconds, 0.0001)
	clock.catch_up()
	assert_almost_eq(recorder.total, clock.elapsed_seconds, 0.0001)
	assert_eq(recorder.gaps_or_overlaps, 0)


# REGRA: TMP-001
func test_time_of_day_and_day_count_wrap() -> void:
	clock.advance(30.0)
	assert_almost_eq(clock.get_time_of_day(), 0.3, 0.0001)
	assert_eq(clock.get_day(), 1)
	clock.advance(100.0)
	assert_almost_eq(clock.get_time_of_day(), 0.3, 0.0001)
	assert_eq(clock.get_day(), 2)


# REGRA: TMP-001
func test_night_is_outside_dawn_to_dusk() -> void:
	assert_true(clock.is_night())
	clock.advance(50.0)
	assert_false(clock.is_night())
	clock.advance(30.0)
	assert_true(clock.is_night())


# REGRA: PER-001
func test_save_round_trip_keeps_backlog() -> void:
	clock.advance(42.5)
	var data := clock.to_save_data()
	var other := WorldClock.new(clock.settings)
	assert_eq(other.load_save_data(JSON.parse_string(JSON.stringify(data))), OK)
	assert_almost_eq(other.elapsed_seconds, 42.5, 0.0001)
	assert_almost_eq(other.processed_seconds, clock.processed_seconds, 0.0001)


# REGRA: PER-004
func test_invalid_save_data_is_rejected_without_change() -> void:
	clock.advance(10.0)
	for data: Dictionary in [
		{"elapsed_seconds": "dez", "processed_seconds": 1.0},
		{"elapsed_seconds": -1.0, "processed_seconds": 0.0},
		{"elapsed_seconds": 5.0, "processed_seconds": 9.0},
		{"elapsed_seconds": 5.0},
	]:
		assert_eq(clock.load_save_data(data), ERR_INVALID_DATA, str(data))
	assert_almost_eq(clock.elapsed_seconds, 10.0, 0.0001)
