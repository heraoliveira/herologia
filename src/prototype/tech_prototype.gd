class_name TechPrototype
extends Node2D
## Cena do protótipo técnico 2.5D (F1, ROADMAP). Liga terreno, atores, construção,
## navegação, luz e save para validar a integração. Não é conteúdo do jogo.

const NAVIGATION_AGENT_RADIUS := 4.0

var terrain: TerrainMap
var tiles: TerrainTileSet
var _views: Dictionary[String, BuildingView] = {}
var _lamps: Array[Node] = []
var _prop_cells: Array[Vector2i] = []
var _navigation_dirty: bool = false

@onready var ground: Polygon2D = $Ground
@onready var plateau_layer: TileMapLayer = $World/Plateau
@onready var world_root: Node2D = $World
@onready var player: PlayerCharacter = $World/Player
@onready var companion: CompanionCreature = $World/Companion
@onready var cliffs: StaticBody2D = $Cliffs
@onready var navigation_region: NavigationRegion2D = $Navigation
@onready var build_controller: BuildController = $BuildController
@onready var hud: PrototypeHud = $Hud


func _ready() -> void:
	terrain = PrototypeRegion.build_terrain()
	_setup_tiles()
	_setup_cliffs()
	GameSession.start_new_game()
	terrain.apply_to_grid(GameSession.base.grid)
	GameSession.base.building_added.connect(_on_building_added)
	GameSession.base.building_removed.connect(_on_building_removed)
	GameSession.base.buildings_reset.connect(_on_buildings_reset)
	_spawn_props()
	for entry: Array in PrototypeRegion.INITIAL_BUILDINGS:
		GameSession.base.place(entry[0], entry[1], entry[2])
	player.terrain = terrain
	player.position = IsoMath.cell_to_screen(PrototypeRegion.PLAYER_START)
	companion.terrain = terrain
	companion.leader = player
	companion.position = IsoMath.cell_to_screen(PrototypeRegion.COMPANION_START)
	build_controller.world = self
	hud.world = self
	_rebuild_navigation()
	_attach_debug_tools()


## Célula sob um ponto da tela, considerando a elevação: testa do nível mais alto para o mais baixo.
func pick_cell(screen_point: Vector2) -> Vector2i:
	for level: int in range(1, -1, -1):
		var cell := IsoMath.screen_to_cell(screen_point - IsoMath.elevation_offset(level))
		if terrain.has_cell(cell) and terrain.get_level(cell) == level and not terrain.is_ramp(cell):
			return cell
	return IsoMath.screen_to_cell(screen_point)


## Ponto de chão correspondente a um ponto da tela.
func ground_point_of(screen_point: Vector2) -> Vector2:
	var cell := pick_cell(screen_point)
	return screen_point - IsoMath.elevation_offset(terrain.get_level(cell) if terrain.has_cell(cell) else 0)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"creature_command") and not build_controller.active:
		companion.command_to(ground_point_of(player.aim_screen_point))
	elif not InputActions.debug_tools_enabled():
		return
	elif event.is_action_pressed(&"debug_quick_save"):
		GameSession.save_game()
	elif event.is_action_pressed(&"debug_quick_load"):
		GameSession.load_game()
	elif event.is_action_pressed(&"debug_time_skip") and not build_controller.active:
		hud.open_time_skip()
	else:
		return
	get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	if not GameSession.active:
		return
	var darkness := DayNightModulate.darkness(GameSession.clock.get_time_of_day(), GameSession.clock.settings)
	for lamp: Node in _lamps:
		PropFactory.update_lamp(lamp, darkness)
	if _navigation_dirty:
		_navigation_dirty = false
		_rebuild_navigation()


func _setup_tiles() -> void:
	tiles = TerrainTileSet.new()
	var cell_map := TerrainSurface.create_cell_map(terrain)
	# Chão plano: um único polígono com o shader procedural, sem grade aparente (ADR 0014).
	ground.polygon = NavigationBuilder.map_outline(terrain)
	ground.material = TerrainSurface.create_material(cell_map, terrain.size, 0.0, false)
	# Terreno elevado: blocos por célula (ordenados por Y); o topo marcado vira chão procedural.
	plateau_layer.tile_set = tiles.tile_set
	plateau_layer.material = TerrainSurface.create_material(cell_map, terrain.size, float(IsoMath.ELEVATION_STEP_PX), true)
	# O TileMapLayer centra a célula (0, 0) em map_to_local(0, 0); a IsoMath, na origem.
	plateau_layer.position = -plateau_layer.map_to_local(Vector2i.ZERO)
	for cell: Vector2i in terrain.get_cells():
		if terrain.is_ramp(cell):
			var ramp := terrain.get_ramp(cell)
			var low := ramp.progress(Vector2(cell) - Vector2(ramp.axis) * 0.49) < 0.25
			plateau_layer.set_cell(cell, tiles.block_source_id, TerrainTileSet.RAMP_LOW_ATLAS if low else TerrainTileSet.RAMP_HIGH_ATLAS)
		elif terrain.get_level(cell) > 0:
			plateau_layer.set_cell(cell, tiles.block_source_id, TerrainTileSet.BLOCK_ATLAS)


func _setup_cliffs() -> void:
	var segments: Array[PackedVector2Array] = terrain.cliff_edges()
	var outline := NavigationBuilder.map_outline(terrain)
	for index: int in outline.size():
		segments.append(PackedVector2Array([outline[index], outline[(index + 1) % outline.size()]]))
	for segment: PackedVector2Array in segments:
		var shape := CollisionShape2D.new()
		var line := SegmentShape2D.new()
		line.a = segment[0]
		line.b = segment[1]
		shape.shape = line
		cliffs.add_child(shape)


func _spawn_props() -> void:
	var variant := 0
	for cell: Vector2i in PrototypeRegion.TREES:
		world_root.add_child(PropFactory.create_tree(IsoMath.cell_to_screen(cell), terrain.get_level(cell), "tree_broadleaf", variant))
		_prop_cells.append(cell)
		variant += 1
	for cell: Vector2i in PrototypeRegion.PINES:
		world_root.add_child(PropFactory.create_tree(IsoMath.cell_to_screen(cell), terrain.get_level(cell), "tree_pine", variant))
		_prop_cells.append(cell)
		variant += 1
	for cell: Vector2i in PrototypeRegion.bush_cells(terrain):
		var jitter := Vector2(float((cell.x * 7) % 9 - 4), float((cell.y * 5) % 5 - 2))
		world_root.add_child(PropFactory.create_bush(IsoMath.cell_to_screen(cell) + jitter, terrain.get_level(cell), cell.x + cell.y))
	for cell: Vector2i in PrototypeRegion.LAMPS:
		var lamp := PropFactory.create_lamp(IsoMath.cell_to_screen(cell), terrain.get_level(cell))
		world_root.add_child(lamp)
		_lamps.append(lamp)
		_prop_cells.append(cell)


func _on_building_added(instance: BuildingInstance) -> void:
	var definition := GameSession.base.get_definition(instance.definition_id)
	var view := BuildingView.create(instance, definition, GameSession.base.grid.get_elevation(instance.origin))
	world_root.add_child(view)
	_views[instance.id] = view
	_navigation_dirty = true


func _on_building_removed(instance_id: String) -> void:
	if _views.has(instance_id):
		_views[instance_id].queue_free()
		_views.erase(instance_id)
	_navigation_dirty = true


func _on_buildings_reset() -> void:
	for view: BuildingView in _views.values():
		view.queue_free()
	_views.clear()
	for instance: BuildingInstance in GameSession.base.get_buildings():
		_on_building_added(instance)


func _rebuild_navigation() -> void:
	var obstacles: Array[PackedVector2Array] = []
	for view: BuildingView in _views.values():
		var polygon := PackedVector2Array()
		for point: Vector2 in view.footprint_polygon:
			polygon.append(point + view.position)
		obstacles.append(polygon)
	for cell: Vector2i in _prop_cells:
		var center := IsoMath.cell_to_screen(cell)
		obstacles.append(PackedVector2Array([center + Vector2(0, -4), center + Vector2(8, 0), center + Vector2(0, 4), center + Vector2(-8, 0)]))
	navigation_region.navigation_polygon = NavigationBuilder.build(terrain, obstacles, NAVIGATION_AGENT_RADIUS)


func _attach_debug_tools() -> void:
	if not InputActions.debug_tools_enabled():
		return
	# Também pela configuração local `override.cfg` (fora do Git), para rodar pelo editor.
	var benchmark_output := str(ProjectSettings.get_setting("herologia/debug/benchmark_output", ""))
	if not benchmark_output.is_empty():
		var from_settings := RendererBenchmark.new()
		from_settings.world = self
		from_settings.output_path = benchmark_output
		add_child(from_settings)
		return
	var capture_output := str(ProjectSettings.get_setting("herologia/debug/capture_output", ""))
	if not capture_output.is_empty():
		var capture := CaptureRunner.new()
		capture.world = self
		capture.output_dir = ProjectSettings.globalize_path(capture_output)
		add_child(capture)
		return
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--capture="):
			var runner := CaptureRunner.new()
			runner.world = self
			runner.output_dir = argument.trim_prefix("--capture=")
			add_child(runner)
		elif argument.begins_with("--benchmark="):
			var benchmark := RendererBenchmark.new()
			benchmark.world = self
			benchmark.output_path = argument.trim_prefix("--benchmark=")
			add_child(benchmark)
