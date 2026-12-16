class_name GeneratedArt
extends RefCounted
## Acesso à arte gerada por tools/art (ADR 0014), com os metadados de cada .json em cache:
## - folhas de vegetação: variações lado a lado, folha de sombras com o mesmo recorte,
##   tamanho do quadro e âncora no chão;
## - construções: uma imagem por rotação (r0 a r3), com a origem no chão e o retângulo desenhado.

const ROOT := "res://assets/generated"

static var _meta_cache: Dictionary[String, Dictionary] = {}


## Um quadro de uma folha.
class Frame:
	var texture: AtlasTexture
	var shadow: AtlasTexture
	var anchor: Vector2


## Arte de uma construção numa rotação.
class BuildingArt:
	var texture: Texture2D
	## Centro da área ocupada no chão, em pixels da imagem.
	var origin: Vector2
	## Parte desenhada da imagem (sem a margem transparente).
	var bounds: Rect2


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


## Folha de um ator (personagem, criatura): uma linha por direção (Direction8) e os quadros de
## caminhada. Monta as animações e devolve o deslocamento que põe a âncora (pés) no ponto de chão.
class ActorArt:
	var frames: SpriteFrames
	## Deslocamento do sprite (não centralizado): a âncora do quadro fica na origem do nó.
	var offset: Vector2
	var frame_size: Vector2


static func actor(name: String) -> ActorArt:
	var meta := _meta("characters", name)
	var texture := load("%s/characters/%s.png" % [ROOT, name]) as Texture2D
	if meta.is_empty() or texture == null:
		push_error("GeneratedArt: ator '%s' sem arte" % name)
		return null
	var art := ActorArt.new()
	art.frame_size = SaveCodec.data_to_vector2(meta["frame_size"] as Array)
	art.frames = SpriteSheetFrames.build(texture, Vector2i(art.frame_size), int(meta["walk_frames"]), float(meta["walk_fps"]))
	art.offset = -SaveCodec.data_to_vector2(meta["anchor"] as Array)
	return art


## Devolve `null` (com erro no log) se a arte ou os metadados estiverem ausentes ou inválidos.
static func building(art_name: String, rotation: int) -> BuildingArt:
	var variant := "r%d" % posmod(rotation, 4)
	var texture_path := "%s/buildings/%s_%s.png" % [ROOT, art_name, variant]
	var entry: Variant = _meta("buildings", art_name).get(variant)
	if not ResourceLoader.exists(texture_path) or not entry is Dictionary:
		push_error("GeneratedArt: arte '%s' (%s) ausente" % [art_name, variant])
		return null
	var origin: Variant = (entry as Dictionary).get("origin")
	var bounds: Variant = (entry as Dictionary).get("bounds")
	if not SaveCodec.is_vector2(origin) or not (bounds is Array and (bounds as Array).size() == 4):
		push_error("GeneratedArt: metadados de '%s' (%s) inválidos" % [art_name, variant])
		return null
	var rect := bounds as Array
	var art := BuildingArt.new()
	art.texture = load(texture_path) as Texture2D
	art.origin = SaveCodec.data_to_vector2(origin as Array)
	art.bounds = Rect2(float(rect[0]), float(rect[1]), float(rect[2]), float(rect[3]))
	return art


## Ícone de item (assets/generated/items/icons/<nome>.png), ou `null` se faltar.
static func item_icon(icon_name: String) -> Texture2D:
	var path := "%s/items/icons/%s.png" % [ROOT, icon_name]
	return load(path) as Texture2D if ResourceLoader.exists(path) else null


static func _meta(group: String, sheet: String) -> Dictionary:
	var key := "%s/%s" % [group, sheet]
	if not _meta_cache.has(key):
		var path := "%s/%s.json" % [ROOT, key]
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
		if not parsed is Dictionary:
			push_error("GeneratedArt: metadados ausentes ou inválidos: %s" % path)
			return {}
		_meta_cache[key] = parsed as Dictionary
	return _meta_cache[key]
