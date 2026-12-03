class_name ClockSettings
extends GameDefinition
## Parâmetros do relógio do mundo (TMP-001, TMP-002). Valores provisórios (PD-05).

## Duração de um dia de jogo, em segundos reais.
@export_range(60.0, 7200.0, 1.0) var day_length_seconds: float = 1440.0
## Ticks de simulação por segundo de jogo.
@export_range(1.0, 60.0, 1.0) var ticks_per_second: float = 4.0
## Hora do dia (0 a 1) em que o dia começa e em que a noite começa.
@export_range(0.0, 1.0, 0.001) var dawn: float = 0.25
@export_range(0.0, 1.0, 0.001) var dusk: float = 0.9167
## Hora do dia (0 a 1) de uma partida nova.
@export_range(0.0, 1.0, 0.001) var start_time_of_day: float = 0.35
## Limite de ticks processados num único quadro, para o jogo não travar depois de uma pausa longa do sistema.
@export_range(1, 1000, 1) var max_ticks_per_frame: int = 32
## Maior passo entregue aos consumidores de uma vez, em segundos de jogo (recuperação de atraso,
## saltos e saves). Consumidores fazem conta por intervalo, então passos maiores só reduzem custo.
@export_range(0.25, 3600.0, 0.25) var max_segment_seconds: float = 60.0


func get_category() -> String:
	return "config"


func _validate_fields() -> PackedStringArray:
	var problems := PackedStringArray()
	if dawn >= dusk:
		problems.append("dawn deve ser menor que dusk")
	if max_segment_seconds < 1.0 / ticks_per_second:
		problems.append("max_segment_seconds menor que um tick")
	return problems
