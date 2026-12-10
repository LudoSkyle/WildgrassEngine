## The player's picture from behind in a Studio battle (feature 33, step 9),
## read as the battle starts, as the reference's: actor 1's battler
## (`Data/Actors.rxdata`), else the player's appearance set (the base a
## script's `set_appearance_set` gave, kept in the story), else the
## battle's own, else `dp_back_03`; each `graphics/battlers/<name>.png`.
## The Studio layer's `battle_player_picture` hook.
extends RefCounted

const _Reader := preload("res://addons/wildgrass/studio/marshal_reader.gd")

## The story value keeping the player's appearance set.
const APPEARANCE_SET := &"studio_appearance_set"
## The reference's picture when none other is found.
const FALLBACK := "dp_back_03"
const FOLDER := "battlers/%s.png"

var _paths: WgPathsService
var _story: WeakRef


func _init(paths: WgPathsService, story: WgStoryService) -> void:
	_paths = paths
	_story = weakref(story)


## The hook: `value`, the battle config's, comes after actor 1's battler
## and the appearance set, before the reference's last.
func picture(value: Texture2D, _battle: WgBattle) -> Texture2D:
	for picture_name: String in [actor_battler(), appearance_set()]:
		var found := _read(picture_name)
		if found != null:
			return found
	return value if value != null else _read(FALLBACK)


## Actor 1's battler in `Data/Actors.rxdata`; "" if none.
func actor_battler() -> String:
	var actors: Variant = _Reader.new().read_file(_paths.resolve(&"data", "Actors.rxdata"))
	if not actors is Array or (actors as Array).size() < 2 or not actors[1] is Dictionary:
		return ""
	return str((actors[1] as Dictionary).get("battler_name", ""))


## The player's appearance set kept in the story; "" if none.
func appearance_set() -> String:
	var story: WgStoryService = _story.get_ref()
	if story == null or not story.has_value(APPEARANCE_SET):
		return ""
	return str(story.value(APPEARANCE_SET))


## The picture `picture_name` of `graphics/battlers/`; null if none.
func _read(picture_name: String) -> Texture2D:
	return _paths.texture(_paths.resolve(&"graphics", FOLDER % picture_name))
