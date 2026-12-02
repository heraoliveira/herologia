extends GutTest
## Testes de WorldClock.

var clock: WorldClock


func before_each() -> void:
	var settings := ClockSettings.new()
	settings.day_length_seconds = 100.0
	settings.ticks_per_second = 4.0
	settings.start_time_of_day = 0.0
	settings.dawn = 0.25
	settings.dusk = 0.75
	clock = WorldClock.new(settings)


# REGRA: TMP-002
func test_ticks_are_fixed_and_accumulate_remainder() -> void:
	assert_eq(clock.advance(0.1), 0)
	assert_eq(clock.advance(0.2), 1)
	assert_eq(clock.advance(1.0), 4)
	assert_almost_eq(clock.elapsed_seconds, 1.3, 0.0001)


# REGRA: TMP-002
func test_tick_signal_carries_interval() -> void:
	watch_signals(clock)
	clock.advance(0.5)
	assert_signal_emit_count(clock, "ticked", 2)
	assert_signal_emitted_with_parameters(clock, "ticked", [0.25])


# REGRA: TMP-001
func test_paused_clock_does_not_advance() -> void:
	clock.paused = true
	assert_eq(clock.advance(10.0), 0)
	assert_eq(clock.elapsed_seconds, 0.0)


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


func test_tick_burst_is_capped_but_time_is_kept() -> void:
	clock.settings.max_ticks_per_frame = 8
	assert_eq(clock.advance(100.0), 8)
	assert_almost_eq(clock.elapsed_seconds, 100.0, 0.0001)


# REGRA: TMP-001
func test_skip_hours_advances_time_of_day_and_day_without_ticks() -> void:
	var ticks: Array[float] = []
	var skips: Array[float] = []
	clock.ticked.connect(func(step: float) -> void: ticks.append(step))
	clock.skipped.connect(func(seconds: float) -> void: skips.append(seconds))
	var day := clock.get_day()
	var time_of_day := clock.get_time_of_day()
	clock.skip_hours(30.0)
	assert_eq(clock.get_day(), day + 1 + (1 if time_of_day + 0.25 >= 1.0 else 0))
	assert_almost_eq(clock.get_time_of_day(), fposmod(time_of_day + 0.25, 1.0), 0.0001)
	assert_eq(ticks.size(), 0)
	assert_eq(skips.size(), 1)
	assert_almost_eq(skips[0], 30.0 / 24.0 * clock.settings.day_length_seconds, 0.0001)
	assert_eq(clock.skip_hours(0.0), 0.0)


# REGRA: PER-001
func test_save_round_trip() -> void:
	clock.advance(42.5)
	var data := clock.to_save_data()
	var other := WorldClock.new(clock.settings)
	assert_eq(other.load_save_data(JSON.parse_string(JSON.stringify(data))), OK)
	assert_almost_eq(other.elapsed_seconds, 42.5, 0.0001)


func test_invalid_save_data_is_rejected_without_change() -> void:
	clock.advance(10.0)
	assert_eq(clock.load_save_data({"elapsed_seconds": "dez"}), ERR_INVALID_DATA)
	assert_eq(clock.load_save_data({"elapsed_seconds": -1.0}), ERR_INVALID_DATA)
	assert_almost_eq(clock.elapsed_seconds, 10.0, 0.0001)
