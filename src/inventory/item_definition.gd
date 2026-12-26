class_name ItemDefinition
extends GameDefinition
## Definição de um item (§2.4, INV-001 a INV-005). Itens de missão (INV-006) entram na F3.

enum Kind { MATERIAL, CONSUMABLE, EQUIPMENT, TOOL }
enum EquipSlot { NONE, MAIN_HAND, OFF_HAND, HEAD, BODY, LEGS, ACCESSORY }

## Chave de tradução do nome (GER-006).
@export var name_key: String = ""
@export var kind: Kind = Kind.MATERIAL
## Ícone gerado em assets/generated/items/ (ADR 0014).
@export var icon_name: String = ""
## Peso só informativo: nunca afeta movimento nem capacidade (INV-002).
@export_range(0.0, 100.0, 0.1) var weight: float = 0.1
## Durabilidade máxima de ferramentas e equipamentos (INV-005). Zero para os demais.
@export_range(0, 10000, 1) var max_durability: int = 0
## Ferramenta: tipo (ex.: pickaxe) e nível (COL-002).
@export var tool_type: StringName = &""
@export_range(0, 10, 1) var tool_tier: int = 0
## Equipamento: espaço onde entra e modificadores que dá (INV-004, PRG-010).
@export var equip_slot: EquipSlot = EquipSlot.NONE
@export var modifiers: Array[StatModifier] = []


func get_category() -> String:
	return "item"


## Item com estado próprio (durabilidade): cada unidade é uma instância e não empilha (INV-001).
func has_state() -> bool:
	return max_durability > 0


func _validate_fields() -> PackedStringArray:
	var problems := PackedStringArray()
	if name_key.is_empty():
		problems.append("name_key vazio (GER-006)")
	if icon_name.is_empty():
		problems.append("icon_name vazio")
	var durable := kind == Kind.TOOL or kind == Kind.EQUIPMENT
	if durable and max_durability <= 0:
		problems.append("ferramentas e equipamentos precisam de max_durability > 0 (INV-005)")
	if not durable and max_durability > 0:
		problems.append("só ferramentas e equipamentos têm durabilidade")
	if kind == Kind.TOOL and (tool_type == &"" or tool_tier < 1):
		problems.append("ferramenta precisa de tool_type e tool_tier >= 1 (COL-002)")
	if kind != Kind.TOOL and (tool_type != &"" or tool_tier != 0):
		problems.append("só ferramentas têm tool_type e tool_tier")
	if kind == Kind.EQUIPMENT and equip_slot == EquipSlot.NONE:
		problems.append("equipamento precisa de equip_slot (INV-004)")
	if kind != Kind.EQUIPMENT and (equip_slot != EquipSlot.NONE or not modifiers.is_empty()):
		problems.append("só equipamentos têm equip_slot e modificadores")
	for index: int in modifiers.size():
		var modifier := modifiers[index]
		if modifier == null or not CharacterStats.is_stat(modifier.stat):
			problems.append("modifiers[%d]: estatística inexistente" % index)
	return problems
