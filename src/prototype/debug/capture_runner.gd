class_name CaptureRunner
extends Node
## Ferramenta de desenvolvimento: percorre cenários do protótipo, salva capturas de tela
## e confere save/load. Ativada com `-- --capture=PASTA`. Encerra o jogo ao terminar.

var world: TechPrototype
var output_dir: String = ""
var report := PackedStringArray()


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(output_dir)
	_run.call_deferred()


func _run() -> void:
	await _wait(1.0)
	var player := world.player
	player.input_enabled = false
	player.aim_locked = true

	await _shot("01_dia_visao_geral", GameSession.get_region_definition().player_start, 0.5)
	await _shot("02_atras_da_cabana", Vector2i(4, 7), 0.5, 0.6)
	await _shot("03_na_frente_da_cabana", Vector2i(6, 12), 0.5)
	await _shot("04_no_plato", Vector2i(18, 8), 0.5)
	await _shot("05_na_rampa", Vector2i(14, 8), 0.5)
	await _shot("06_atras_do_penhasco", Vector2i(18, 4), 0.5)
	await _shot("07_atras_da_arvore", Vector2i(7, 3), 0.5, 0.6)
	await _shot("08_noite_poste", Vector2i(9, 11), 0.02, 0.5)
	await _shot("09_entardecer", Vector2i(10, 12), 0.92)

	# Construção: prévia válida e recusada.
	_place_player(Vector2i(10, 14))
	world.build_controller.set_active(true)
	player.aim_screen_point = IsoMath.cell_to_screen(Vector2i(11, 18))
	await _shot_here("10_construcao_valida", 0.5)
	player.aim_screen_point = IsoMath.cell_to_screen(Vector2i(6, 9))
	await _shot_here("11_construcao_recusada", 0.5)
	report.append("prévia recusada sobre a cabana: %s" % world.build_controller.reason_key)
	world.build_controller.set_active(false)

	# Navegação: a criatura sobe ao platô pela rampa.
	_set_time(0.5)
	_place_player(Vector2i(12, 12))
	var companion := world.creatures.first_companion()
	companion.position = IsoMath.cell_to_screen(Vector2i(11, 13))
	companion.command_to(IsoMath.cell_to_screen(Vector2i(18, 10)))
	await _wait(2.5)
	await _shot_here("12_criatura_a_caminho", 0.0)
	await _wait(6.0)
	var arrived := IsoMath.screen_to_cell(companion.position)
	report.append("criatura chegou em %s (nível %d, modo %s), alvo (18, 10)" % [arrived, companion.elevation, CompanionCreature.Mode.keys()[companion.mode]])
	await _shot_here("13_criatura_no_plato", 0.0)

	# Save e load.
	GameSession.save_store.root_dir = "user://capture_saves"
	_place_player(Vector2i(4, 4))
	var before := player.position
	var hut_count := GameSession.base.get_buildings().size()
	report.append("save: %s" % error_string(GameSession.save_game("capture")))
	_place_player(Vector2i(20, 20))
	GameSession.base.place(&"building.wooden_crate", Vector2i(2, 22), 0)
	report.append("load: %s" % error_string(GameSession.load_game("capture")))
	report.append("posição restaurada: %s; estruturas antes %d, depois %d" % [player.position.is_equal_approx(before), hut_count, GameSession.base.get_buildings().size()])

	# Coleta, monte no chão e inventário (F2).
	_set_time(0.45)
	_place_player(Vector2i(12, 11))
	for action: int in 3:
		world._interact()
		await _wait(0.7)
	report.append("coleta: madeira %d, fibra %d" % [GameSession.inventory.count_of(&"item.wood"), GameSession.inventory.count_of(&"item.fiber")])
	GameSession.world_items.drop(world.region.id, Vector2i(11, 12), [ItemStack.new(&"item.stone", 6)] as Array[ItemStack])
	await _shot_here("14_coleta_e_monte", 0.4)
	world.inventory_panel.open()
	await _shot_here("15_inventario", 0.3)
	report.append("inventário aberto, contexto modal: %s" % InputRouter.contexts.is_modal())
	world.inventory_panel.close()

	# Baú, consumíveis e ficha do personagem (F2).
	_place_player(Vector2i(3, 9))
	await _shot_here("16_frutinhas_e_ervas", 0.3)
	var chest := _build_now(&"building.chest", Vector2i(13, 12))
	report.append("baú pronto: %s" % (chest != null and chest.is_complete()))
	chest.storage.add(ItemStack.new(&"item.berry", 5))
	chest.storage.add(ItemStack.new(&"item.mint_leaf", 2))
	_place_player(Vector2i(12, 11))
	await _shot_here("17_bau", 0.3)
	# O monte no chão vem antes do baú na interação (INV-009): o primeiro toque recolhe o monte.
	for attempt: int in 3:
		if world.inventory_panel.visible:
			break
		world._interact()
		await _wait(0.2)
	await _shot_here("18_inventario_com_bau", 0.3)
	report.append("baú aberto: %s" % world.inventory_panel.visible)
	world.inventory_panel.close()
	GameSession.character.grant_points(3)
	world.inventory_panel.open()
	world.inventory_panel.page_buttons[InventoryPanel.Page.CHARACTER].pressed.emit()
	await _shot_here("19_ficha_do_personagem", 0.3)
	world.inventory_panel.close()

	# F3: obra, estruturas novas, bancada, combate, vínculo e missões.
	_place_player(Vector2i(9, 15))
	var site := GameSession.base.place(&"building.small_hut", Vector2i(2, 19), 0).instance
	_build_now(&"building.campfire", Vector2i(8, 17))
	_build_now(&"building.bed", Vector2i(11, 17))
	var bench := _build_now(&"building.workbench", Vector2i(6, 14))
	_build_now(&"building.fence", Vector2i(12, 14))
	report.append("obra planejada: %s" % (site != null and site.state == BuildingInstance.State.PLANNED))
	_set_time(0.97)
	await _shot_here("20_obra_e_estruturas", 0.4)
	_set_time(0.45)
	for item: StringName in [&"item.fiber", &"item.wood", &"item.stone"]:
		GameSession.inventory.add(ItemStack.new(item, 10))
	world.crafting_panel.open()
	await _shot_here("21_bancada", 0.3)
	report.append("bancada aberta: %s" % world.crafting_panel.visible)
	world.crafting_panel.close()
	var bristle: WildCreature = world.creatures.wilds.get(&"bristle_a")
	_place_player(bristle.spawn.cell + Vector2i(-2, 0))
	world.player.aim_screen_point = bristle.position
	await _wait(4.0)
	world.player_combat._on_action(&"attack_primary")
	await _shot_here("22_combate", 0.25)
	report.append("eriçado atacou: %s" % (GameSession.character.get_resource(CharacterStats.Pool.LIFE) < GameSession.character.get_stat(&"life_max")))
	for strike: int in 12:
		if bristle == null or not is_instance_valid(bristle) or bristle.combatant.is_defeated():
			break
		world.player.aim_screen_point = bristle.position
		world.player_combat._on_action(&"attack_primary")
		await _wait(0.6)
	report.append("eriçado derrotado: %s" % (not GameSession.fauna.is_present(&"bristle_a")))
	report.append("missões: %s" % [GameSession.quests.get_active()])
	await _shot_here("23_depois_do_combate", 0.3)

	var file := FileAccess.open(output_dir.path_join("relatorio.txt"), FileAccess.WRITE)
	file.store_string("\n".join(report) + "\n")
	file.close()
	print("CAPTURA: ", "; ".join(report))
	get_tree().quit()


## Estrutura pronta pelo caminho normal: materiais entregues e tempo de obra pelo relógio.
func _build_now(definition_id: StringName, origin: Vector2i) -> BuildingInstance:
	var instance := GameSession.base.place(definition_id, origin, 0).instance
	if instance == null:
		return null
	for amount: ItemAmount in GameSession.base.get_definition(definition_id).cost:
		GameSession.inventory.add(ItemStack.new(amount.item_id, amount.count))
	GameSession.base.deliver(instance.id, GameSession.material_provider())
	GameSession.clock.skip_hours(0.5)
	return instance


func _shot(file_name: String, cell: Vector2i, time_of_day: float, settle: float = 0.25) -> void:
	_set_time(time_of_day)
	_place_player(cell)
	await _shot_here(file_name, settle)


func _shot_here(file_name: String, settle: float) -> void:
	await _wait(maxf(settle, 0.1))
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	image.save_png(output_dir.path_join(file_name + ".png"))


func _place_player(cell: Vector2i) -> void:
	world.player.position = IsoMath.cell_to_screen(cell)
	world.player.update_elevation()
	var camera := world.player.get_node("Visual/Camera") as Camera2D
	camera.reset_smoothing()


func _set_time(time_of_day: float) -> void:
	var clock := GameSession.clock
	clock.set_time((clock.get_day() - 1) * clock.settings.day_length_seconds + time_of_day * clock.settings.day_length_seconds)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
