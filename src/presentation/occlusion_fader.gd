class_name OcclusionFader
extends Node
## Deixa o objeto-pai translúcido quando um ator do grupo `occlusion_subject` está atrás dele
## e coberto pelo desenho (VIS-004). Só apresentação: não muda colisão nem regras.

const SUBJECT_GROUP := &"occlusion_subject"
const CHECK_INTERVAL := 0.05

@export_range(0.0, 1.0, 0.05) var hidden_alpha: float = 0.45
@export_range(0.1, 20.0, 0.1) var fade_speed: float = 8.0

## Retângulo do desenho no espaço global; o pai atualiza quando muda.
var visual_rect := Rect2()

var _target_alpha: float = 1.0
var _timer: float = 0.0


func _process(delta: float) -> void:
	var owner_item := get_parent() as CanvasItem
	if owner_item == null:
		return
	_timer -= delta
	if _timer <= 0.0:
		_timer = CHECK_INTERVAL
		_target_alpha = hidden_alpha if _is_covering_a_subject() else 1.0
	owner_item.modulate.a = move_toward(owner_item.modulate.a, _target_alpha, fade_speed * delta)


func _is_covering_a_subject() -> bool:
	var owner_node := get_parent() as Node2D
	for subject: Node in get_tree().get_nodes_in_group(SUBJECT_GROUP):
		var actor := subject as Node2D
		if actor == null or actor.global_position.y >= owner_node.global_position.y:
			continue
		var head: Vector2 = actor.call("get_visual_center") if actor.has_method("get_visual_center") else actor.global_position
		if visual_rect.has_point(head):
			return true
	return false
