class_name RendererBenchmark
extends Node
## Medição para comparar renderizadores (PD-09, protocolo em docs/TESTES.md, seção 12).
## Ativada com `-- --benchmark=ARQUIVO.json`. Acrescenta luzes com sombra e criaturas,
## mede o tempo de quadro e grava o resultado em JSON. Encerra o jogo ao terminar.

const WARMUP_SECONDS := 3.0
const SAMPLE_SECONDS := 12.0
const LIGHT_STEPS: Array[int] = [1, 8, 24]
const EXTRA_CREATURES := 30

var world: TechPrototype
var output_path: String = ""

var _results: Array = []


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var player := world.player
	player.input_enabled = false
	player.aim_locked = true
	_set_night()
	_spawn_creatures()
	for count: int in LIGHT_STEPS:
		_set_light_count(count)
		await get_tree().create_timer(WARMUP_SECONDS).timeout
		_results.append(await _measure(count))
	var report := {
		"rendering_method": RenderingServer.get_current_rendering_method(),
		"rendering_driver": RenderingServer.get_current_rendering_driver_name(),
		"adapter": RenderingServer.get_video_adapter_name(),
		"adapter_vendor": RenderingServer.get_video_adapter_vendor(),
		"window_size": [DisplayServer.window_get_size().x, DisplayServer.window_get_size().y],
		"godot": Engine.get_version_info()["string"],
		"steps": _results,
	}
	var file := FileAccess.open(output_path, FileAccess.WRITE)
	file.store_string(JSON.stringify(report, "\t"))
	file.close()
	print("BENCHMARK: ", JSON.stringify(report))
	get_tree().quit()


func _measure(light_count: int) -> Dictionary:
	var samples := PackedFloat64Array()
	var started := Time.get_ticks_usec()
	var last := started
	while Time.get_ticks_usec() - started < int(SAMPLE_SECONDS * 1_000_000.0):
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		samples.append((now - last) / 1000.0)
		last = now
	samples.sort()
	var total := 0.0
	for value: float in samples:
		total += value
	return {
		"lights": light_count,
		"creatures": EXTRA_CREATURES + 1,
		"frames": samples.size(),
		"avg_ms": total / samples.size(),
		"p95_ms": samples[int(samples.size() * 0.95)],
		"max_ms": samples[samples.size() - 1],
		"draw_calls": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		"video_mem_mb": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0,
	}


func _set_night() -> void:
	var clock := GameSession.clock
	clock.set_time(0.02 * clock.settings.day_length_seconds)
	clock.paused = true


## Criaturas extras andando pela navegação (custo de atores), fora do save e do combate.
func _spawn_creatures() -> void:
	var scene := load("res://src/creatures/wild_creature.tscn") as PackedScene
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var species := GameSession.registry.get_definition(&"species.moss_hare") as SpeciesDefinition
	for index: int in EXTRA_CREATURES:
		var spawn := RegionSpawn.new()
		spawn.spawn_id = StringName("bench_%d" % index)
		spawn.species_id = species.id
		spawn.cell = Vector2i(rng.randi_range(2, 22), rng.randi_range(12, 23))
		var creature := scene.instantiate() as WildCreature
		creature.setup(spawn, species, world.terrain)
		world.world_root.add_child(creature)


func _set_light_count(count: int) -> void:
	for light: Node in get_tree().get_nodes_in_group(&"benchmark_light"):
		light.queue_free()
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for index: int in count - 1:
		var light := PointLight2D.new()
		light.add_to_group(&"benchmark_light")
		light.texture = RadialLightTexture.get_texture()
		light.texture_scale = 0.6
		light.color = Color.from_hsv(rng.randf(), 0.4, 1.0)
		light.energy = 1.0
		light.shadow_enabled = true
		light.shadow_filter = Light2D.SHADOW_FILTER_PCF5
		light.position = IsoMath.cell_to_screen(Vector2i(rng.randi_range(2, 23), rng.randi_range(2, 23))) + Vector2(0, -20)
		world.world_root.add_child(light)
