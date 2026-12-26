class_name ItemAmount
extends Resource
## Uma quantidade de um item, usada em dados: o que um recurso entrega, o que uma partida nova
## recebe. Não é instância: vira `ItemStack` quando entra no jogo.

@export var item_id: StringName = &""
@export_range(1, 999, 1) var count: int = 1
