class_name TechPrototype
extends Node2D
## Cena do protótipo técnico 2.5D (F1, ROADMAP). Liga terreno, atores, construção,
## navegação, luz e save para validar a integração. Não é conteúdo do jogo.

const NAVIGATION_AGENT_RADIUS := 4.0

var region: RegionDefinition
var terrain: TerrainMap
var inventory_panel: InventoryPanel
var crafting_panel: CraftingPanel
var creatures: CreatureDirector
var player_combat: PlayerCombat
var tiles: TerrainTileSet
var _views: Dictionary[String, BuildingView] = {}
var _lamps: Array[Node] = []
var _prop_cells: Array[Vector2i] = []
var _resource_views: Dictionary[StringName, ResourceNodeView] = {}
var _pile_views: Dictionary[String, GroundPileView] = {}
var _navigation_dirty: bool = false

@onready var ground: Polygon2D = $Ground
@onready var plateau_layer: TileMapLayer = $World/Plateau
@onready var world_root: Node2D = $World
@onready var player: PlayerCharacter = $World/Player
@onready var cliffs: StaticBody2D = $Cliffs
@onready var navigation_region: NavigationRegion2D = $Navigation
@onready var build_controller: BuildController = $BuildController
@onready var hud: PrototypeHud = $Hud


## A partida começa antes de os filhos ficarem prontos: eles leem o registro e os serviços dela.
func _enter_tree() -> void:
	GameSession.start_new_game()


func _ready() -> void:
	region = GameSession.get_region_definition()
	terrain = GameSession.terrain
	_setup_tiles()
	_setup_cliffs()
	GameSession.base.building_added.connect(_on_building_added)
	GameSession.base.building_removed.connect(_on_building_removed)
	GameSession.base.buildings_reset.connect(_on_buildings_reset)
	GameSession.base.building_changed.connect(_on_building_changed)
	GameSession.region.resource_changed.connect(_on_resource_changed)
	GameSession.world_items.pile_changed.connect(_on_pile_changed)
	GameSession.world_items.pile_removed.connect(_on_pile_removed)
	_spawn_props()
	_spawn_resources()
	_on_buildings_reset()
	player.terrain = terrain
	player.region_id = region.id
	player.position = IsoMath.cell_to_screen(region.player_start)
	player_combat = PlayerCombat.new()
	player_combat.name = "Combat"
	player_combat.player = player
	player.combat = player_combat
	creatures = CreatureDirector.new()
	creatures.name = "Creatures"
	creatures.world_root = world_root
	creatures.terrain = terrain
	creatures.leader = player
	add_child(creatures)
	player_combat.director = creatures
	player.add_child(player_combat)
	player_combat.message.connect(hud.show_message)
	build_controller.world = self
	hud.world = self
	inventory_panel = InventoryPanel.create(GameSession.inventory, GameSession.equipment, GameSession.character, _drop_from_inventory, _use_from_inventory)
	inventory_panel.quest_items_source = GameSession.quests.get_quest_items
	inventory_panel.message.connect(hud.show_message)
	hud.add_child(inventory_panel)
	crafting_panel = CraftingPanel.create()
	crafting_panel.message.connect(hud.show_message)
	hud.add_child(crafting_panel)
	GameSession.quests.quest_completed.connect(func(quest_id: StringName, _overflow: Array[ItemStack]) -> void:
		hud.show_message(tr("quest.completed") % tr(GameSession.quests.get_definition(quest_id).name_key)))
	GameSession.quests.quest_started.connect(func(quest_id: StringName) -> void:
		hud.show_message(tr("quest.started") % tr(GameSession.quests.get_definition(quest_id).name_key)))
	InputRouter.action_pressed.connect(_on_action)
	_rebuild_navigation()
	_attach_debug_tools()


## Célula sob um ponto da tela, considerando a elevação: testa do nível mais alto para o mais baixo.
func pick_cell(screen_point: Vector2) -> Vector2i:
	for level: int in range(terrain.get_max_level(), -1, -1):
		var cell := IsoMath.screen_to_cell(screen_point - IsoMath.elevation_offset(level))
		if terrain.has_cell(cell) and terrain.get_level(cell) == level and not terrain.is_ramp(cell):
			return cell
	return IsoMath.screen_to_cell(screen_point)


## Ponto de chão correspondente a um ponto da tela.
func ground_point_of(screen_point: Vector2) -> Vector2:
	var cell := pick_cell(screen_point)
	return screen_point - IsoMath.elevation_offset(terrain.get_level(cell) if terrain.has_cell(cell) else 0)


## Ações do mundo (o roteador só entrega as do contexto ativo, ACE-008).
func _on_action(action: StringName) -> void:
	match action:
		&"creature_command":
			var companion := creatures.first_companion()
			if companion != null:
				companion.command_to(ground_point_of(player.aim_screen_point))
		&"interact":
			_interact()
		&"inventory_toggle":
			if not inventory_panel.visible:
				inventory_panel.open()
		&"debug_quick_save":
			GameSession.save_game()
		&"debug_quick_load":
			GameSession.load_game()
		&"debug_time_skip":
			hud.open_time_skip()
		&"debug_grant_points":
			# Ferramenta de desenvolvimento: os pontos de verdade vêm dos níveis (PRG-011, F8).
			GameSession.character.grant_points(GameSession.character.settings.points_per_level)
			hud.show_message(tr("debug.points_granted") % GameSession.character.unspent_points)


## O que estiver ao alcance, nesta ordem: monte no chão, baú, recurso (COL-007, INV-009).
func _interact() -> void:
	var cell := IsoMath.screen_to_cell(player.position)
	var reach := GameSession.character.settings.interaction_reach_cells
	var target := Interaction.find_target(region, GameSession.region, GameSession.world_items, GameSession.base, terrain, cell, reach)
	if target.building_id != "":
		_interact_with_building(GameSession.base.get_building(target.building_id))
	elif target.pile_id != "":
		var moved := GameSession.world_items.pick_up(target.pile_id, GameSession.inventory)
		hud.show_message(tr("pickup.done") % moved if moved > 0 else tr("pickup.error.full"))
	elif target.placement_id != &"":
		var result := GameSession.gathering.act(target.placement_id)
		hud.show_gather_result(result)


## Obra: entrega materiais ou mostra o andamento. Pronta: usa a função da estrutura.
func _interact_with_building(building: BuildingInstance) -> void:
	var definition := GameSession.base.get_definition(building.definition_id)
	match building.state:
		BuildingInstance.State.PLANNED:
			var status := GameSession.base.deliver(building.id, GameSession.material_provider())
			hud.show_message(_delivery_message(building, definition, status))
		BuildingInstance.State.BUILDING:
			var left := ceili(building.complete_at - GameSession.clock.processed_seconds)
			hud.show_message(tr("construction.in_progress") % [tr(definition.name_key), maxi(left, 0)])
		BuildingInstance.State.COMPLETE:
			if building.storage != null:
				inventory_panel.open(building.storage)
			elif definition.crafting_station:
				crafting_panel.open()
			elif definition.rest_point and GameSession.base.set_rest_point(building.id):
				hud.show_message(tr("rest.set"))


func _delivery_message(building: BuildingInstance, definition: BuildingDefinition, status: BaseState.DeliveryStatus) -> String:
	match status:
		BaseState.DeliveryStatus.BLOCKED:
			return tr("construction.blocked")
		BaseState.DeliveryStatus.NOT_PLANNED:
			return ""
	if building.state != BuildingInstance.State.PLANNED:
		return tr("construction.started") % tr(definition.name_key)
	var parts := PackedStringArray()
	var missing := building.missing(definition)
	for item_id: StringName in missing:
		parts.append("%d %s" % [missing[item_id], tr(GameSession.inventory.get_definition(item_id).name_key)])
	var key := "construction.delivered" if status == BaseState.DeliveryStatus.DELIVERED else "construction.no_materials"
	return tr(key) % ", ".join(parts)


## Larga no chão, na célula do jogador, a pilha de um espaço do inventário (INV-007, COL-005).
func _drop_from_inventory(index: int) -> bool:
	return ItemTransfer.drop_from_inventory(GameSession.inventory, index, GameSession.world_items, region.id, IsoMath.screen_to_cell(player.position))


## Usa o consumível de um espaço do inventário (INV-008) e devolve a mensagem para o jogador.
func _use_from_inventory(index: int) -> String:
	var stack := GameSession.inventory.get_slot(index)
	var item_name := tr(GameSession.inventory.get_definition(stack.item_id).name_key) if stack != null else ""
	var status := ItemUse.use(GameSession.inventory, index, GameSession.character)
	var key: String = ItemUse.MESSAGE_KEYS[status]
	return tr(key) % item_name if status == ItemUse.Status.USED else tr(key)


func _process(_delta: float) -> void:
	if not GameSession.active:
		return
	var darkness := DayNightModulate.darkness(GameSession.clock.get_time_of_day(), GameSession.clock.settings)
	for lamp: Node in _lamps:
		PropFactory.update_lamp(lamp, darkness)
	for view: Node in get_tree().get_nodes_in_group(BuildingView.LIGHT_GROUP):
		(view as BuildingView).update_light(darkness)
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
	for prop: RegionProp in region.props:
		var cell := prop.cell
		if prop.kind == &"lamp":
			var lamp := PropFactory.create_lamp(IsoMath.cell_to_screen(cell), terrain.get_level(cell))
			world_root.add_child(lamp)
			_lamps.append(lamp)
		else:
			world_root.add_child(PropFactory.create_tree(IsoMath.cell_to_screen(cell), terrain.get_level(cell), String(prop.kind), prop.variant))
		_prop_cells.append(cell)
	for cell: Vector2i in RegionBuilder.bush_cells(region, terrain):
		var jitter := Vector2(float((cell.x * 7) % 9 - 4), float((cell.y * 5) % 5 - 2))
		world_root.add_child(PropFactory.create_bush(IsoMath.cell_to_screen(cell) + jitter, terrain.get_level(cell), cell.x + cell.y))


func _spawn_resources() -> void:
	for placement: RegionResource in region.resources:
		var definition := GameSession.registry.get_definition(placement.resource_id) as ResourceDefinition
		var view := ResourceNodeView.create(placement, definition, terrain.get_level(placement.cell))
		world_root.add_child(view)
		_resource_views[placement.placement_id] = view
		_prop_cells.append(placement.cell)
		view.set_available(GameSession.region.is_available(placement.placement_id))


func _on_resource_changed(placement_id: StringName) -> void:
	if _resource_views.has(placement_id):
		_resource_views[placement_id].set_available(GameSession.region.is_available(placement_id))


func _on_pile_changed(pile_id: String) -> void:
	var items := GameSession.world_items
	if not items.get_pile_ids(region.id).has(pile_id):
		return
	if not _pile_views.has(pile_id):
		var cell := items.get_cell(pile_id)
		var view := GroundPileView.create(IsoMath.cell_to_screen(cell), terrain.get_level(cell))
		world_root.add_child(view)
		_pile_views[pile_id] = view


func _on_pile_removed(pile_id: String) -> void:
	if _pile_views.has(pile_id):
		_pile_views[pile_id].queue_free()
		_pile_views.erase(pile_id)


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


## A obra mudou de estado: a vista é refeita (translúcida, sem colisão, ou pronta).
func _on_building_changed(instance: BuildingInstance) -> void:
	var view: BuildingView = _views.get(instance.id)
	if view != null and view.solid != instance.is_complete():
		_on_building_removed(instance.id)
		_on_building_added(instance)


func _on_buildings_reset() -> void:
	for view: BuildingView in _views.values():
		view.queue_free()
	_views.clear()
	for instance: BuildingInstance in GameSession.base.get_buildings():
		_on_building_added(instance)


func _rebuild_navigation() -> void:
	var obstacles: Array[PackedVector2Array] = []
	for view: BuildingView in _views.values():
		if not view.solid:
			continue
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
