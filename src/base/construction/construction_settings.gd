class_name ConstructionSettings
extends GameDefinition
## Parâmetros das obras (CON-006). Números provisórios (PD-05).

## Parte do custo devolvida ao demolir uma estrutura pronta (arredondada para baixo, por item).
@export_range(0.0, 1.0, 0.05) var demolish_refund: float = 0.5


func get_category() -> String:
	return "config"
