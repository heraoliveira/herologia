class_name LifeBar
extends Node2D
## Barrinha de Vida sobre um ator. Só aparece depois do primeiro dano. O comprimento da parte
## cheia mostra o valor (não só a cor, ACE-005).

const WIDTH := 18.0
const BACK := Color(0.08, 0.06, 0.1, 0.85)

var fraction: float = 1.0:
	set(value):
		fraction = clampf(value, 0.0, 1.0)
		visible = fraction < 0.999
		queue_redraw()
var fill_color := Color(0.85, 0.3, 0.28)


func _ready() -> void:
	visible = false
	z_index = 5


func _draw() -> void:
	draw_rect(Rect2(-WIDTH * 0.5 - 1.0, -1.0, WIDTH + 2.0, 4.0), BACK)
	draw_rect(Rect2(-WIDTH * 0.5, 0.0, WIDTH * fraction, 2.0), fill_color)
