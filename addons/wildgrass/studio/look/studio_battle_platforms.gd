## The platforms under a battle's Pokémon in Studio's look: `ground_<name>`
## under the foe's, `ground_<name>_back` under the player's, named after the
## background `back_<name>` shown (`studio_battle_background.gd`), each first
## in the same forms. Pictures of their own over the background, under all
## the rest: they stay as the Pokémon come and go, and slide in with the
## opening's pictures. A side whose picture the game has not has none. Shown
## with the `look` config's `battle_platforms`.
extends Node2D

const _Look := preload("res://addons/wildgrass/studio/look/studio_look.gd")
const _Background := preload("res://addons/wildgrass/studio/look/studio_battle_background.gd")
const _Places := preload("res://addons/wildgrass/battle/battle_screen_places.gd")

const BACKGROUND_START := "back_"
const START := "ground_"
## The end of each side's picture's name.
const ENDS: Array[String] = ["_back", ""]
## From where the Pokémon stand to the player's platform's top, and to the
## middle of the foe's.
const PLAYER_TOP := -28.0
const FOE_MIDDLE := -7.0

## Each side's, the player's first; null for none.
var sides: Array[Sprite2D] = [null, null]
## Where each stands.
var _places: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]


## The platforms of `screen`, under all but its background, `found` its
## background (`find()`); null if the look shows none or no background shows.
static func of(screen: WgStudioBattleScreen, found: Dictionary) -> Node2D:
	var name := str(found["name"])
	if not screen.look.battle_platforms or found["picture"] == null or name.is_empty():
		return null
	var made := new()
	made.name = &"Platforms"
	var folder := _Background.folder_of(screen.look)
	for side in 2:
		var texture := _picture(screen.look, folder, found, ENDS[side])
		if texture == null:
			continue
		var sprite := Sprite2D.new()
		sprite.centered = false
		sprite.texture = texture
		made.add_child(sprite)
		made.sides[side] = sprite
		made._places[side] = place(screen, side, texture.get_size())
	screen.add_child(made)
	var background := screen.get_node_or_null(screen.background)
	screen.move_child(made, background.get_index() + 1 if background != null else 0)
	made.slide(0.0)
	return made


## The top left of `side`'s platform of `size`: in the middle of the places
## its Pokémon stand at, moved by the look's shift.
static func place(screen: WgStudioBattleScreen, side: int, size: Vector2) -> Vector2:
	var middle := Vector2.ZERO
	var count := _Places.drawn(screen)
	for position in count:
		middle += screen._anchor(side + 2 * position) / count
	var top := PLAYER_TOP if side == 0 else FOE_MIDDLE - size.y / 2.0
	var shift := screen.look.player_platform_shift if side == 0 else screen.look.foe_platform_shift
	return (middle + Vector2(-size.x / 2.0, top) + shift).round()


## Each platform `shift` from its place, the foe's to the left, the
## player's to the right.
func slide(shift: float) -> void:
	for side in 2:
		if sides[side] != null:
			sides[side].position = _places[side] + Vector2(shift if side == 0 else -shift, 0.0)


static func _picture(
	look: WgStudioLookConfig, folder: String, found: Dictionary, end: String
) -> Texture2D:
	var bases: Array[String] = [str(found["name"]).trim_prefix(BACKGROUND_START)]
	for name: String in _Background.names(bases, found["forms"], found["trainers"]):
		var file := START + name + end
		if _Background.has_file(folder.path_join(file + ".png")):
			return _Look.picture(look, folder, file)
	return null
