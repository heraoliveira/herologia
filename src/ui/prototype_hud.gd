class_name PrototypeHud
extends CanvasLayer
## Interface mínima do protótipo técnico: hora, modo, nível, FPS e ajuda conforme o dispositivo.
## Todo texto vem de chaves de tradução (GER-006).

const MESSAGE_SECONDS := 2.5

var world: TechPrototype

var _status := Label.new()
var _help := Label.new()
var _message := Label.new()
var _quests := Label.new()
var _message_timer: float = 0.0
var _time_skip := TimeSkipPanel.new()


func _ready() -> void:
	for label: Label in [_status, _help, _message, _quests]:
		label.add_theme_font_size_override(&"font_size", 8)
		label.add_theme_color_override(&"font_outline_color", Color(0, 0, 0, 0.85))
		label.add_theme_constant_override(&"outline_size", 3)
		add_child(label)
	_status.position = Vector2(6, 4)
	_help.position = Vector2(6, 340)
	_message.position = Vector2(260, 20)
	_quests.position = Vector2(470, 4)
	add_child(_time_skip)
	_time_skip.skipped.connect(func(hours: int) -> void: show_message(tr("time_skip.done") % hours))
	EventBus.game_saved.connect(func(_slot: String) -> void: show_message(tr("save.saved")))
	EventBus.game_loaded.connect(func(_slot: String, from_backup: bool) -> void: show_message(tr("save.loaded_backup" if from_backup else "save.loaded")))
	EventBus.persistence_failed.connect(func(_slot: String, key: String) -> void: show_message(tr(key)))


## Abre o painel de passar o tempo (ferramenta de desenvolvimento).
func open_time_skip() -> void:
	_time_skip.open()


## Mostra o resultado de uma ação de coleta (COL-001, COL-004).
func show_gather_result(result: GatheringService.Result) -> void:
	match result.status:
		GatheringService.Status.COMPLETED:
			if result.dropped_count > 0:
				show_message(tr("gather.dropped") % result.dropped_count)
			else:
				show_message(tr("gather.completed") % result.added_to_inventory)
		GatheringService.Status.NEEDS_TOOL, GatheringService.Status.UNAVAILABLE, GatheringService.Status.DELIVERY_FAILED:
			show_message(tr(GatheringService.MESSAGE_KEYS[result.status]))


func show_message(text: String) -> void:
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
	var stats := GameSession.character
	lines.append(tr("hud.resources") % [
		stats.get_resource(CharacterStats.Pool.LIFE), stats.get_stat(&"life_max"),
		stats.get_resource(CharacterStats.Pool.VIGOR), stats.get_stat(&"vigor_max"),
		stats.get_resource(CharacterStats.Pool.ENERGY), stats.get_stat(&"energy_max")])
	if world.player_combat != null and world.player_combat.ability_cooldown_left() > 0.0:
		lines.append(tr("hud.cooldown") % ceili(world.player_combat.ability_cooldown_left()))
	var team := PackedStringArray()
	for creature: CreatureInstance in GameSession.creatures.get_team():
		var label := "%s %d/%d" % [tr(creature.species.name_key), roundi(creature.pools.get_value(ResourcePools.Pool.LIFE)), roundi(creature.pools.get_max(ResourcePools.Pool.LIFE))]
		team.append(tr("hud.team.resting") % label if creature.resting else label)
	if not team.is_empty():
		lines.append(tr("hud.team") % ", ".join(team))
	var build := world.build_controller
	if build.active:
		if build.remove_mode:
			lines.append(tr("hud.mode.remove"))
		else:
			lines.append(tr("hud.mode.build") % tr(build.get_selected_name_key()))
			lines.append(tr("hud.cost") % _cost_text(build.get_selected_id()))
		lines.append(tr(build.reason_key))
	else:
		lines.append(tr("hud.mode.explore"))
	lines.append(tr("hud.fps") % Engine.get_frames_per_second())
	_status.text = "\n".join(lines)
	_quests.text = _quest_text()
	var pad := Settings.using_gamepad
	if build.active:
		_help.text = tr("hud.help.build_pad" if pad else "hud.help.build")
	else:
		_help.text = tr("hud.help.explore_pad" if pad else "hud.help.explore")
		if not pad and InputActions.debug_tools_enabled():
			_help.text += " · " + tr("hud.help.debug")


func _cost_text(definition_id: StringName) -> String:
	var parts := PackedStringArray()
	var definition := GameSession.base.get_definition(definition_id)
	for amount: ItemAmount in definition.cost:
		parts.append("%d %s" % [amount.count, tr(GameSession.inventory.get_definition(amount.item_id).name_key)])
	return ", ".join(parts) if not parts.is_empty() else "—"


## Missões ativas com o progresso de cada objetivo; o número mostra o andamento (ACE-005).
func _quest_text() -> String:
	var lines := PackedStringArray()
	for quest_id: StringName in GameSession.quests.get_active():
		var quest := GameSession.quests.get_definition(quest_id)
		lines.append(tr(quest.name_key))
		for index: int in quest.objectives.size():
			var objective := quest.objectives[index]
			lines.append(tr("hud.quest.objective") % [tr(objective.text_key), GameSession.quests.get_progress(quest_id, index), objective.count])
	if lines.is_empty():
		return ""
	return tr("hud.quests") + "\n" + "\n".join(lines)
