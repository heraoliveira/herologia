class_name SaveMigrations
extends RefCounted
## Migrações de formato do save (PER-002, ADR 0005). Cada uma recebe o documento de uma versão e
## devolve o da seguinte. São determinísticas e não usam cena nem apresentação: só dados.


## Tabela de migrações para o `SaveStore`: versão de origem → Callable(documento) -> documento.
static func build(registry: DefinitionRegistry) -> Dictionary[int, Callable]:
	return {1: v1_to_v2.bind(registry), 2: v2_to_v3.bind(registry)}


## Formato 1 (F1) → formato 2 (F2).
## - clock: ganha `processed_seconds` (igual ao tempo decorrido: na F1 nada ficava para trás).
## - player: ganha `region_id` (a região inicial, a única que existia na F1).
## - Novos módulos com o começo de uma partida nova: character (recursos cheios), inventory
##   (itens iniciais, com IDs derivados do conteúdo), equipment, world_items e region (vazios).
## - Nada do que já existia é trocado: base, companion e as posições continuam iguais.
static func v1_to_v2(document: Dictionary, registry: DefinitionRegistry) -> Dictionary:
	var migrated := document.duplicate(true)
	var modules := migrated["modules"] as Dictionary
	var new_game := registry.get_definition(NewGameState.NEW_GAME_ID) as NewGameSettings
	var now := 0.0
	if modules.get("clock") is Dictionary:
		var clock := modules["clock"] as Dictionary
		if SaveCodec.is_number(clock.get("elapsed_seconds")):
			now = float(clock["elapsed_seconds"])
			clock["processed_seconds"] = clock["elapsed_seconds"]
		clock["version"] = 2
	if modules.get("player") is Dictionary:
		var player := modules["player"] as Dictionary
		player["region_id"] = String(new_game.region_id)
		player["version"] = 2
	var counter := [0]
	var derived_id := func() -> String:
		counter[0] += 1
		return ("herologia-migracao-v1-v2-%d" % counter[0]).md5_text()
	var initial := NewGameState.modules(registry, now, derived_id)
	# Só os módulos que o formato 2 tinha; os do 3 vêm na migração seguinte.
	for key: String in [CharacterStats.SAVE_KEY, Inventory.SAVE_KEY, Equipment.SAVE_KEY, WorldItems.SAVE_KEY, RegionState.SAVE_KEY]:
		if not modules.has(key):
			modules[key] = initial[key]
	return migrated


## Formato 2 (F2) → formato 3 (F3).
## - companion: a criatura da cena vira uma criatura vinculada de verdade (CRI-001). O módulo de
##   posição sai; entram `creatures` (a criatura inicial, com ID derivado do conteúdo), `fauna`
##   (selvagens nos seus pontos) e `quests` (missões iniciais), como numa partida nova.
## - base: estruturas sem estado de obra estão prontas (CON-010); nada muda nelas.
static func v2_to_v3(document: Dictionary, registry: DefinitionRegistry) -> Dictionary:
	var migrated := document.duplicate(true)
	var modules := migrated["modules"] as Dictionary
	modules.erase("companion")
	var now := 0.0
	if modules.get("clock") is Dictionary and SaveCodec.is_number((modules["clock"] as Dictionary).get("processed_seconds")):
		now = float(modules["clock"]["processed_seconds"])
	var counter := [0]
	var derived_id := func() -> String:
		counter[0] += 1
		return ("herologia-migracao-v2-v3-%d" % counter[0]).md5_text()
	var initial := NewGameState.modules(registry, now, derived_id)
	for key: String in [CreatureRoster.SAVE_KEY, FaunaState.SAVE_KEY, QuestLog.SAVE_KEY]:
		if not modules.has(key):
			modules[key] = initial[key]
	return migrated
