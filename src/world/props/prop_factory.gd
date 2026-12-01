class_name PropFactory
extends RefCounted
## Cria objetos fixos do cenário do protótipo (árvore, poste de luz) com colisão no chão,
## oclusor de luz e oclusão visual. Arte provisória (assets/prototype).

const COLLISION_LAYER := 1


static func create_tree(ground_point: Vector2, level: int) -> StaticBody2D:
	var body := _body("Tree", ground_point, 4.0)
	var sprite := Sprite2D.new()
	sprite.texture = load("res://assets/prototype/tree.png") as Texture2D
	sprite.centered = false
	sprite.offset = Vector2(-16, -46) + IsoMath.elevation_offset(level)
	body.add_child(sprite)
	body.add_child(_occluder(PackedVector2Array([Vector2(-3, -1), Vector2(3, -1), Vector2(3, 1), Vector2(-3, 1)])))
	var fader := OcclusionFader.new()
	body.add_child(fader)
	body.ready.connect(func() -> void:
		fader.visual_rect = Rect2(body.global_position + sprite.offset, Vector2(32, 40))
	)
	return body


static func create_lamp(ground_point: Vector2, level: int) -> StaticBody2D:
	var body := _body("Lamp", ground_point, 2.5)
	var sprite := Sprite2D.new()
	sprite.texture = load("res://assets/prototype/lamp.png") as Texture2D
	sprite.centered = false
	sprite.offset = Vector2(-6, -39) + IsoMath.elevation_offset(level)
	body.add_child(sprite)
	var light := PointLight2D.new()
	light.name = "Light"
	light.texture = RadialLightTexture.get_texture()
	light.texture_scale = 0.75
	light.color = Color(1.0, 0.82, 0.55)
	light.position = Vector2(0, -33) + IsoMath.elevation_offset(level)
	light.shadow_enabled = true
	light.shadow_filter = Light2D.SHADOW_FILTER_PCF5
	light.shadow_filter_smooth = 1.5
	body.add_child(light)
	var particles := GPUParticles2D.new()
	particles.name = "Fireflies"
	particles.amount = 24
	particles.lifetime = 3.0
	particles.position = light.position + Vector2(0, 16)
	var material := ParticleProcessMaterial.new()
	material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	material.emission_box_extents = Vector3(40, 20, 0)
	material.gravity = Vector3.ZERO
	material.initial_velocity_min = 2.0
	material.initial_velocity_max = 6.0
	material.direction = Vector3(0, -1, 0)
	material.spread = 180.0
	material.scale_min = 1.0
	material.scale_max = 2.0
	material.color = Color(1.0, 0.95, 0.55)
	particles.process_material = material
	body.add_child(particles)
	return body


## Liga a luz e os vagalumes conforme a escuridão (0 = dia, 1 = noite).
static func update_lamp(lamp: Node, darkness: float) -> void:
	var light := lamp.get_node("Light") as PointLight2D
	light.energy = lerpf(0.0, 1.4, darkness)
	light.visible = darkness > 0.01
	(lamp.get_node("Fireflies") as GPUParticles2D).emitting = darkness > 0.5


static func _body(prefix: String, ground_point: Vector2, radius: float) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.name = "%s_%d_%d" % [prefix, int(ground_point.x), int(ground_point.y)]
	body.position = ground_point
	body.collision_layer = COLLISION_LAYER
	body.collision_mask = 0
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = radius
	shape.shape = circle
	body.add_child(shape)
	return body


static func _occluder(polygon: PackedVector2Array) -> LightOccluder2D:
	var occluder := LightOccluder2D.new()
	var shape := OccluderPolygon2D.new()
	shape.polygon = polygon
	occluder.occluder = shape
	return occluder
