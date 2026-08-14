extends Node
## SpriteFactory: builds SpriteFrames resources at runtime from PNG frame files.
## Animation dictionaries look like:
##   { "idle": {"frames": ["res://a_0.png", "res://a_1.png"], "fps": 6, "loop": true} }
## Autoloaded singleton.

const DEFAULT_FPS := 10


func make_sprite_frames(animations: Dictionary) -> SpriteFrames:
	var sf := SpriteFrames.new()
	for anim_name in animations:
		var anim: Dictionary = animations[anim_name]
		sf.add_animation(str(anim_name))
		var fps: float = float(anim.get("fps", DEFAULT_FPS))
		var loop: bool = bool(anim.get("loop", true))
		sf.set_animation_speed(str(anim_name), fps)
		sf.set_animation_loop(str(anim_name), loop)
		var frames: Array = anim.get("frames", [])
		for path in frames:
			if ResourceLoader.exists(path):
				sf.add_frame(str(anim_name), load(path))
			else:
				push_warning("Missing sprite frame: " + str(path))
	return sf


## Convenience: one file per animation (static or 1-frame).
func simple_frames(paths: Dictionary) -> SpriteFrames:
	var anims := {}
	for k in paths:
		anims[k] = {"frames": [paths[k]], "fps": 1, "loop": false}
	return make_sprite_frames(anims)


## Builds a shared frames resource keyed by name and caches it.
var _cache := {}

func cached(animations: Dictionary, key: String) -> SpriteFrames:
	if _cache.has(key):
		return _cache[key]
	var sf := make_sprite_frames(animations)
	_cache[key] = sf
	return sf
