## The wild encounters as the reference's scripts call them (`$wild_battle`,
## feature 31): a rod's bite, whether a rod, Rock Smash or Headbutt brings
## a Pokémon out of the cell the player faces, and that Pokémon kept for
## the event's wild battle.
extends RefCounted

## The reference's rods and hidden Pokémon, as the engine's tools.
const TOOLS: Dictionary[StringName, StringName] = {
	&"normal": &"old_rod",
	&"super": &"good_rod",
	&"mega": &"super_rod",
	&"rock": &"rock_smash",
	&"headbutt": &"headbutt",
}
## The terrains a rod fishes in: Studio's ponds and sea.
const WATERS: Array[StringName] = [&"pond", &"ocean"]

var _encounters: WgEncountersService
var _player: WgWalker


func _init(encounters: WgEncountersService, player: WgWalker) -> void:
	_encounters = encounters
	_player = player


## True if a fish bites the rod `type` (`:normal`, `:super`, `:mega`).
func check_fishing_chances(type: Variant) -> bool:
	return (
		_ready()
		and bool(_encounters.fishing_bite(_player, TOOLS.get(StringName(str(type)), &"old_rod")))
	)


## True if the rod `rod` brings a Pokémon out of the water faced, a pond or
## the sea, as the reference's; `start`: drawn and kept for the wild
## battle, null returned.
func any_fish(rod: Variant = &"normal", start := false) -> Variant:
	if not _ready() or _encounters.faced(_player)[0] not in WATERS:
		return false
	return _any(rod, start)


## The same for Rock Smash (`:rock`) and Headbutt (`:headbutt`).
func any_hidden_pokemon(rod: Variant = &"rock", start := false) -> Variant:
	return _any(rod, start)


func _any(rod: Variant, start: bool) -> Variant:
	var tool: StringName = TOOLS.get(StringName(str(rod)), &"")
	if not _ready() or tool.is_empty() or not bool(_encounters.can_draw_facing(_player, tool)):
		return false
	if not start:
		return true
	_encounters.draw_facing(_player, tool)
	return null


func _ready() -> bool:
	return _encounters != null and _player != null
