class_name ItemDefinition
extends GameDefinition
## Definição de um item (§2.4, INV-001 a INV-006, INV-008, CRI-012).

## DEVICE: dispositivo de vínculo (CRI-002), gasto a cada tentativa. QUEST: item de missão, fora
## dos espaços (INV-006).
enum Kind { MATERIAL, CONSUMABLE, EQUIPMENT, TOOL, DEVICE, QUEST }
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
## Consumível (INV-008): quanto restaura de cada recurso ao ser usado e um efeito temporário
## opcional (modificadores por `effect_seconds` segundos de jogo, PRG-010).
@export_range(0.0, 1000.0, 1.0) var restore_life: float = 0.0
@export_range(0.0, 1000.0, 1.0) var restore_vigor: float = 0.0
@export_range(0.0, 1000.0, 1.0) var restore_energy: float = 0.0
@export var effect_modifiers: Array[StatModifier] = []
@export_range(0.0, 3600.0, 1.0) var effect_seconds: float = 0.0
## Arma (arma principal): o ataque que ela dá ao personagem (CMB-001). Vazio: ataque desarmado.
@export var attack_id: StringName = &""
## Dispositivo de vínculo: bônus somado à chance (CRI-002).
@export_range(0.0, 1.0, 0.01) var bind_bonus: float = 0.0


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
	if attack_id != &"" and not (kind == Kind.EQUIPMENT and equip_slot == EquipSlot.MAIN_HAND):
		problems.append("só armas (equipamento de arma principal) têm attack_id")
	if bind_bonus > 0.0 and kind != Kind.DEVICE:
		problems.append("só dispositivos de vínculo têm bind_bonus")
	for index: int in modifiers.size():
		var modifier := modifiers[index]
		if modifier == null or not CharacterStats.is_stat(modifier.stat):
			problems.append("modifiers[%d]: estatística inexistente" % index)
	problems.append_array(_validate_consumable())
	return problems


## Quanto o item restaura de cada recurso, na ordem de CharacterStats.Pool.
func restores() -> Array[float]:
	return [restore_life, restore_vigor, restore_energy]


func _validate_consumable() -> PackedStringArray:
	var problems := PackedStringArray()
	var restores_something := restores().any(func(amount: float) -> bool: return amount > 0.0)
	var has_effect := not effect_modifiers.is_empty()
	if kind != Kind.CONSUMABLE:
		if restores_something or has_effect or effect_seconds > 0.0:
			problems.append("só consumíveis restauram recursos ou dão efeito (INV-008)")
		return problems
	if not restores_something and not has_effect:
		problems.append("consumível sem efeito: precisa restaurar algo ou dar um efeito (INV-008)")
	if has_effect != (effect_seconds > 0.0):
		problems.append("effect_modifiers e effect_seconds andam juntos (INV-008)")
	for index: int in effect_modifiers.size():
		var modifier := effect_modifiers[index]
		if modifier == null or not CharacterStats.is_stat(modifier.stat):
			problems.append("effect_modifiers[%d]: estatística inexistente" % index)
	return problems


## Etapa 2: o ataque da arma existe (GER-007).
func validate_references(registry: DefinitionRegistry) -> PackedStringArray:
	var problems := PackedStringArray()
	if attack_id != &"":
		var problem := check_reference(registry, attack_id, "attack", "attack_id")
		if not problem.is_empty():
			problems.append(problem)
	return problems
