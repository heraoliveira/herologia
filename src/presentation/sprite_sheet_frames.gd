class_name SpriteSheetFrames
extends RefCounted
## Monta SpriteFrames de uma folha com uma linha por direção (Direction8) e quadros de caminhada.


static func build(sheet: Texture2D, frame_size: Vector2i, walk_frames: int, walk_fps: float) -> SpriteFrames:
	var frames := SpriteFrames.new()
	frames.remove_animation(&"default")
	for direction: int in Direction8.COUNT:
		var idle := StringName("idle_%d" % direction)
		var walk := StringName("walk_%d" % direction)
		frames.add_animation(idle)
		frames.add_animation(walk)
		frames.set_animation_speed(walk, walk_fps)
		for frame: int in walk_frames:
			var atlas := AtlasTexture.new()
			atlas.atlas = sheet
			atlas.region = Rect2(Vector2(frame * frame_size.x, direction * frame_size.y), Vector2(frame_size))
			frames.add_frame(walk, atlas)
			if frame == 0:
				frames.add_frame(idle, atlas)
	return frames
