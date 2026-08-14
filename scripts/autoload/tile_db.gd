extends Node
## TileDB: builds TileSet resources at runtime from per-theme atlas textures.
## Atlas layout (each tile 32x32, atlas 256x256 = 8x8 grid):
##   row 0: ground tiles      (0,0 fill, 1,0 top, 2,0 top-left, 3,0 top-right,
##                             4,0 side-left, 5,0 side-right)
##   row 1: one-way platforms (0,1 mid, 1,1 left edge, 2,1 right edge)
##   row 2: solid props       (0,2 brick, 1,2 pillar, 2,2 wall)
##   rows 3+: decorative (no collision)
## Autoloaded singleton.

const ATLASES := {
	"grassland": "res://assets/sprites/tiles/tiles_grassland.png",
	"cave": "res://assets/sprites/tiles/tiles_cave.png",
	"foundry": "res://assets/sprites/tiles/tiles_foundry.png",
	"fortress": "res://assets/sprites/tiles/tiles_fortress.png",
}
const TILE_SIZE := 32

const GROUND_FILL := Vector2i(0, 0)
const GROUND_TOP := Vector2i(1, 0)
const GROUND_TOP_LEFT := Vector2i(2, 0)
const GROUND_TOP_RIGHT := Vector2i(3, 0)
const GROUND_SIDE_LEFT := Vector2i(4, 0)
const GROUND_SIDE_RIGHT := Vector2i(5, 0)
const PLATFORM_MID := Vector2i(0, 1)
const PLATFORM_LEFT := Vector2i(1, 1)
const PLATFORM_RIGHT := Vector2i(2, 1)
const BRICK := Vector2i(0, 2)
const PILLAR := Vector2i(1, 2)
const WALL := Vector2i(2, 2)

const SOLID_COORDS := [
	GROUND_FILL, GROUND_TOP, GROUND_TOP_LEFT, GROUND_TOP_RIGHT,
	GROUND_SIDE_LEFT, GROUND_SIDE_RIGHT, BRICK, PILLAR, WALL,
]
const PLATFORM_COORDS := [PLATFORM_MID, PLATFORM_LEFT, PLATFORM_RIGHT]

## Physics layers: 1 world, 2 player, 4 enemy, 8 projectile, 32 hazard, 64 boss
const TILE_COLLISION_MASK := 2 | 4 | 8 | 64

var _tilesets := {}


func get_tileset(theme: String) -> TileSet:
	if _tilesets.has(theme):
		return _tilesets[theme]
	if not ATLASES.has(theme):
		push_warning("Unknown tile theme: " + theme)
		return null
	var ts := _build(ATLASES[theme])
	if ts == null:
		push_warning("Could not build tileset for theme: " + theme)
		return null
	_tilesets[theme] = ts
	return ts


func _build(atlas_path: String) -> TileSet:
	if not ResourceLoader.exists(atlas_path):
		push_warning("Missing tile atlas: " + atlas_path)
		return null
	var tex: Texture2D = load(atlas_path)
	var ts := TileSet.new()
	ts.tile_size = Vector2i(TILE_SIZE, TILE_SIZE)

	var src := TileSetAtlasSource.new()
	src.texture = tex
	src.texture_region_size = Vector2i(TILE_SIZE, TILE_SIZE)
	var grid := Vector2i(tex.get_width() / TILE_SIZE, tex.get_height() / TILE_SIZE)
	if grid.x < 8 or grid.y < 3:
		push_warning("Tile atlas too small: " + atlas_path)
	for x in grid.x:
		for y in grid.y:
			src.create_tile(Vector2i(x, y))

	ts.add_physics_layer()
	ts.set_physics_layer_collision_layer(0, 1)
	ts.set_physics_layer_collision_mask(0, TILE_COLLISION_MASK)
	# The source must be part of the tileset before per-tile physics exist.
	ts.add_source(src, 0)

	for c in SOLID_COORDS:
		_add_physics(src, c, false)
	for c in PLATFORM_COORDS:
		_add_physics(src, c, true)

	return ts


func _add_physics(src: TileSetAtlasSource, coords: Vector2i, one_way: bool) -> void:
	var td := src.get_tile_data(coords, 0)
	if td == null:
		return
	td.add_collision_polygon(0)
	# Tile collision polygons use center-origin local coordinates.
	var half := float(TILE_SIZE) * 0.5
	td.set_collision_polygon_points(0, 0, PackedVector2Array([
		Vector2(-half, -half), Vector2(half, -half), Vector2(half, half), Vector2(-half, half),
	]))
	if one_way:
		td.set_collision_polygon_one_way(0, 0, true)
		td.set_collision_polygon_one_way_margin(0, 0, 4.0)
