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
