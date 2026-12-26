extends Node
## Autoload `EventBus`: só sinais de interesse amplo. Não guarda estado nem tem lógica.
## Cada sinal diz quem emite e para quê (ADR 0003).

## Emitido pela `GameSession` depois de salvar uma partida com sucesso.
signal game_saved(slot: String)

## Emitido pela `GameSession` depois de carregar uma partida com sucesso.
## `from_backup` indica que o save principal não serviu e um backup foi usado (PER-004).
signal game_loaded(slot: String, from_backup: bool)

## Emitido pela `GameSession` quando salvar ou carregar falha. `message_key` é chave de tradução.
signal persistence_failed(slot: String, message_key: String)

# --- Acontecimentos de jogo (MUN-004): as missões escutam; ninguém chama as missões ------------

## Emitidos pela `GameSession`, que liga os sinais dos serviços de domínio a estes.
signal gathered(item_id: StringName, count: int)
signal structure_completed(building_id: StringName)
signal crafted(recipe_id: StringName)
signal creature_defeated(species_id: StringName)
signal creature_bound(species_id: StringName)
