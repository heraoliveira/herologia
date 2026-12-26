class_name QuestObjective
extends Resource
## Um objetivo de missão (MUN-004, MUN-010). Avança só por eventos do jogo; nenhum sistema chama
## as missões diretamente.

enum Kind {
	## Coletar itens de recursos (evento "gathered", alvo = item).
	GATHER,
	## Terminar uma obra (evento "structure_completed", alvo = estrutura).
	BUILD,
	## Fabricar (evento "crafted", alvo = receita).
	CRAFT,
	## Derrotar criaturas selvagens (evento "creature_defeated", alvo = espécie ou vazio).
	DEFEAT,
	## Vincular criaturas (evento "creature_bound", alvo = espécie ou vazio).
	BIND,
	## Entregar itens de missão ao concluir (conta os itens de missão guardados, alvo = item).
	DELIVER,
}

const EVENTS: Dictionary = {
	Kind.GATHER: &"gathered", Kind.BUILD: &"structure_completed", Kind.CRAFT: &"crafted",
	Kind.DEFEAT: &"creature_defeated", Kind.BIND: &"creature_bound",
}

@export var kind: Kind = Kind.GATHER
## Alvo do objetivo; vazio em DEFEAT e BIND aceita qualquer espécie.
@export var target_id: StringName = &""
@export_range(1, 999, 1) var count: int = 1
@export var text_key: String = ""
## Item de missão ganho a cada avanço deste objetivo (ex.: tufo de cada criatura derrotada).
@export var grants_quest_item: StringName = &""


func accepts(event: StringName, target: StringName) -> bool:
	return EVENTS.get(kind, &"") == event and (target_id == &"" or target_id == target)
