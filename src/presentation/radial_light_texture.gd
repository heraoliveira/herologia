class_name RadialLightTexture
extends RefCounted
## Textura radial para luzes 2D, gerada em código (sem arquivo de imagem).

static var _cache: Dictionary[int, GradientTexture2D] = {}


static func get_texture(size: int = 256) -> GradientTexture2D:
	if _cache.has(size):
		return _cache[size]
	var gradient := Gradient.new()
	gradient.set_color(0, Color(1, 1, 1, 1))
	gradient.set_color(1, Color(1, 1, 1, 0))
	gradient.add_point(0.5, Color(1, 1, 1, 0.45))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = size
	texture.height = size
	_cache[size] = texture
	return texture
