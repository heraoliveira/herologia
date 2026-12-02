extends Node
## Autoload `GameSession`: raiz de composição de uma partida (ARQUITETURA, seção 9).
##
## Cria os serviços de domínio, liga os contratos, avança o relógio e coordena o save.
## Serviços de domínio não são autoloads: pertencem à sessão e são recriados a cada partida.

signal session_started()

const CLOCK_SETTINGS_ID := &"config.world_clock"
const QUICK_SLOT := "quick"

var clock: WorldClock
var base: BaseState
var save_store := SaveStore.new()
var active: bool = false

## Chave → objeto com `to_save_data()`, `validate_save_data(data)` e `load_save_data(data)`.
var _saveables: Dictionary[String, Object] = {}


## Começa uma partida nova, descartando a anterior.
func start_new_game(registry: DefinitionRegistry = null) -> void:
	var source: DefinitionRegistry = registry if registry != null else _default_registry()
	var clock_settings := source.get_definition(CLOCK_SETTINGS_ID) as ClockSettings
	if clock_settings == null:
		push_error("GameSession: definição '%s' ausente; usando valores padrão" % CLOCK_SETTINGS_ID)
		clock_settings = ClockSettings.new()
	clock = WorldClock.new(clock_settings)
	base = BaseState.new(source)
	# Participantes de cena (jogador, criatura) continuam registrados: eles entram e saem
	# do save pelo próprio ciclo de vida. Só os serviços de domínio são trocados.
	register_saveable(WorldClock.SAVE_KEY, clock)
	register_saveable(BaseState.SAVE_KEY, base)
	active = true
	session_started.emit()


func end_game() -> void:
	active = false
	unregister_saveable(WorldClock.SAVE_KEY)
	unregister_saveable(BaseState.SAVE_KEY)
	clock = null
	base = null


## Registra um participante do save. Cenas (ex.: o jogador) se registram ao entrar.
func register_saveable(key: String, saveable: Object) -> void:
	assert(saveable.has_method("to_save_data") and saveable.has_method("validate_save_data") and saveable.has_method("load_save_data"),
		"saveable '%s' não implementa o contrato de save" % key)
	_saveables[key] = saveable


func unregister_saveable(key: String) -> void:
	_saveables.erase(key)


func collect_save_data() -> Dictionary:
	var modules := {}
	var keys: Array[String] = _saveables.keys()
	keys.sort()
	for key: String in keys:
		modules[key] = _saveables[key].call("to_save_data")
	return modules


## Aplica um save inteiro ou nada: tudo é validado antes de qualquer módulo mudar (PER-004).
func apply_save_data(modules: Dictionary) -> Error:
	for key: String in _saveables:
		if not modules.get(key) is Dictionary:
			return ERR_INVALID_DATA
		var error: Error = _saveables[key].call("validate_save_data", modules[key])
		if error != OK:
			return error
	for key: String in _saveables:
		var error: Error = _saveables[key].call("load_save_data", modules[key])
		if error != OK:
			push_error("GameSession: '%s' falhou depois de validado" % key)
			return error
	return OK


func save_game(slot: String = QUICK_SLOT) -> Error:
	if not active:
		return ERR_UNCONFIGURED
	var error := save_store.write(slot, collect_save_data(), str(ProjectSettings.get_setting("application/config/version")))
	if error == OK:
		EventBus.game_saved.emit(slot)
	else:
		EventBus.persistence_failed.emit(slot, "save.error.write_failed")
	return error


## Carrega o save principal do espaço. Se ele estiver ausente, ilegível ou não passar na validação
## dos módulos, usa o backup mais recente que passar, e avisa (PER-004). Nada muda se nenhum servir.
func load_game(slot: String = QUICK_SLOT) -> Error:
	if not active:
		return ERR_UNCONFIGURED
	if not SaveStore.is_valid_slot(slot):
		EventBus.persistence_failed.emit(slot, "save.error.invalid_slot")
		return ERR_INVALID_PARAMETER
	var first_error := OK
	var first_message := ""
	var paths := save_store.candidate_paths(slot)
	for index: int in paths.size():
		var result := save_store.read_file(paths[index])
		var error := result.error
		var message := result.message
		if error == OK:
			error = apply_save_data(result.modules)
			message = "save.error.invalid_structure"
		if error == OK:
			EventBus.game_loaded.emit(slot, index > 0)
			return OK
		if index == 0:
			first_error = error
			first_message = message
			if SaveStore.is_newer_version(result):
				break
	EventBus.persistence_failed.emit(slot, first_message)
	return first_error


func _process(delta: float) -> void:
	if active and clock != null and not get_tree().paused:
		clock.advance(delta)


func _default_registry() -> DefinitionRegistry:
	return DataRegistry.registry
