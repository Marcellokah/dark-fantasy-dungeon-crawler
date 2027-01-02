class_name MenuSurfaces
extends RefCounted
## Paints every surface of the menu once, and hands out builders that share these textures.

enum Surface { GROUND, ROCK, FAR_STONE, WOOD, STEEL, CLOTH, LEATHER, GOLD, GRASS, MOUNTAIN }

const FAR_SIZE: int = 256
## Random numbers of an older, small far stone picture, counted with the seed, wear, growth and wall sizes of campfire.tres. Without them every picture from WOOD on would change.
const OLDER_FAR_STONE_DRAWS: int = 81033

static var _latest: WeakRef

var _textures: Dictionary[Surface, ImageTexture] = {}
var _look_id: int


## The surfaces of a look, painted only if nobody holds them yet.
static func shared(look: MenuLook) -> MenuSurfaces:
	var surfaces: MenuSurfaces = _latest.get_ref() if _latest != null else null
	if surfaces == null or surfaces._look_id != look.get_instance_id():
		surfaces = MenuSurfaces.new(look)
		_latest = weakref(surfaces)
	return surfaces


## The look must have no problems().
func _init(look: MenuLook) -> void:
	_look_id = look.get_instance_id()
	var painter: SurfacePainter = SurfacePainter.new(look)
	# No drips on the ground: they would darken the given colors.
	_textures[Surface.GROUND] = painter.masonry(look.floor_tones, Vector2i(14, 20), Vector2i(14, 30), 26, 0)
	_textures[Surface.ROCK] = painter.masonry(look.wall, look.wall_rows, look.wall_widths, 46, 26)
	painter.skip(OLDER_FAR_STONE_DRAWS)
	_textures[Surface.WOOD] = painter.blotches(look.wood)
	_textures[Surface.STEEL] = painter.blotches(look.steel)
	_textures[Surface.CLOTH] = painter.blotches(look.cloth)
	_textures[Surface.LEATHER] = painter.blotches(look.leather)
	_textures[Surface.GOLD] = painter.blotches(look.gold)
	_textures[Surface.GRASS] = painter.blotches(look.growth)
	# Seen from 100 m and more: only large stones are left of the picture there.
	_textures[Surface.FAR_STONE] = painter.masonry(look.far_stone, Vector2i(18, 34), Vector2i(26, 60), 70, 60, FAR_SIZE)
	_textures[Surface.MOUNTAIN] = painter.masonry(look.wall, Vector2i(20, 58), Vector2i(50, 130), 90, 70, FAR_SIZE)


func picture(surface: Surface) -> Image:
	return _textures[surface].get_image()


func texture(surface: Surface) -> Texture2D:
	return _textures[surface]


func world_blocks(surface: Surface) -> PaintedMeshBuilder:
	return PaintedMeshBuilder.new(_textures[surface], PaintedMeshBuilder.WORLD_DENSITY)


func character_blocks(surface: Surface) -> PaintedMeshBuilder:
	return PaintedMeshBuilder.new(_textures[surface], PaintedMeshBuilder.CHARACTER_DENSITY)
