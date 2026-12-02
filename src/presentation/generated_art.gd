class_name GeneratedArt
extends RefCounted
## Acesso à arte gerada por tools/art (ADR 0014): folhas de sprites com variações lado a lado,
## folha de sombras com o mesmo recorte e um .json com o tamanho do quadro e a âncora no chão.

const ROOT := "res://assets/generated"

static var _meta_cache: Dictionary[String, Dictionary] = {}


## Um quadro de uma folha.
class Frame:
	var texture: AtlasTexture
	var shadow: AtlasTexture
	var anchor: Vector2


static func frame_count(group: String, sheet: String) -> int:
	return int(_meta(group, sheet).get("frames", 0))


static func sheet_frame(group: String, sheet: String, variant: int) -> Frame:
	var meta := _meta(group, sheet)
	var size := SaveCodec.data_to_vector2(meta["frame_size"] as Array)
	var index := posmod(variant, int(meta["frames"]))
	var region := Rect2(Vector2(index * size.x, 0), size)
	var frame := Frame.new()
	frame.texture = AtlasTexture.new()
	frame.texture.atlas = load("%s/%s/%s.png" % [ROOT, group, sheet]) as Texture2D
	frame.texture.region = region
	frame.shadow = AtlasTexture.new()
	frame.shadow.atlas = load("%s/%s/%s_shadow.png" % [ROOT, group, sheet]) as Texture2D
	frame.shadow.region = region
	frame.anchor = SaveCodec.data_to_vector2(meta["anchor"] as Array)
	return frame


static func _meta(group: String, sheet: String) -> Dictionary:
	var key := "%s/%s" % [group, sheet]
	if not _meta_cache.has(key):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("%s/%s.json" % [ROOT, key]))
		assert(parsed is Dictionary, "metadados ausentes: %s" % key)
		_meta_cache[key] = parsed as Dictionary
	return _meta_cache[key]
