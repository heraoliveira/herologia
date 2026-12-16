class_name MaterialProvider
extends RefCounted
## Fonte de materiais para obras e receitas (CON-008, PRD-004): uma lista ordenada de
## inventários (o pessoal primeiro, depois os baús da base). Quem constrói ou fabrica pede
## materiais por aqui, sem conhecer os inventários (GER-004). Só materiais sem estado próprio
## entram em custos, então tirar é sempre por quantidade.

var _sources: Array[Inventory] = []


func _init(sources: Array[Inventory]) -> void:
	_sources = sources


func count_of(item_id: StringName) -> int:
	var total := 0
	for source: Inventory in _sources:
		total += source.count_of(item_id)
	return total


## Se há todas as quantidades pedidas ({item_id: quantidade}).
func has_all(amounts: Dictionary) -> bool:
	for item_id: StringName in amounts:
		if count_of(item_id) < int(amounts[item_id]):
			return false
	return true


## Tira até `amount` unidades, das fontes em ordem, e devolve quanto tirou.
func take(item_id: StringName, amount: int) -> int:
	var taken := 0
	for source: Inventory in _sources:
		var here := mini(source.count_of(item_id), amount - taken)
		if here > 0 and source.remove_item(item_id, here):
			taken += here
		if taken == amount:
			break
	return taken
