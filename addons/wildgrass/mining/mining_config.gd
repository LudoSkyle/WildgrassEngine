## The `mining` config (the mining game): the wall's size, the items buried
## in it and the irons in their way, as the reference registers them, the
## tools, and how many points of the wall's give make it fall.
##
## An item or an iron: `chance`, its weight in the draw; `layout`, its rows,
## `x` a cell of it, `o` none; `turns`, the most quarter turns it may be
## buried with (0 to 3); an item's `repeats`, true if the same wall may hold
## two (the reference's Heart Scale). An item's key is its id in the bag.
class_name WgMiningConfig
extends WgConfig

## The reference's items, in its order: the draw goes through them so.
const ITEMS: Dictionary[String, Dictionary] = {
	"blue_shard": {"chance": 20, "layout": ["xxx", "xxx", "xxo"], "turns": 3},
	"green_shard": {"chance": 20, "layout": ["xxxx", "xxxx", "xxox"], "turns": 3},
	"red_shard": {"chance": 20, "layout": ["xxx", "xxo", "xxx"], "turns": 3},
	"yellow_shard": {"chance": 20, "layout": ["xoxo", "xxxo", "xxxx"], "turns": 3},
	"everstone": {"chance": 1, "layout": ["xxxx", "xxxx"], "turns": 3},
	"dawn_stone": {"chance": 1, "layout": ["xxx", "xxx", "xxx"], "turns": 3},
	"dusk_stone": {"chance": 1, "layout": ["xxx", "xxx", "xxx"], "turns": 3},
	"fire_stone": {"chance": 1, "layout": ["xxx", "xxx", "xxx"], "turns": 3},
	"ice_stone": {"chance": 1, "layout": ["xxx", "xxx", "xxx"], "turns": 3},
	"leaf_stone": {"chance": 1, "layout": ["oxo", "xxx", "xxx", "xxx"], "turns": 1},
	"moon_stone": {"chance": 1, "layout": ["oxxx", "xxxo"], "turns": 1},
	"shiny_stone": {"chance": 1, "layout": ["xxx", "xxx", "xxx"], "turns": 3},
	"sun_stone": {"chance": 1, "layout": ["oxo", "xxx", "xxx"], "turns": 3},
	"thunder_stone": {"chance": 1, "layout": ["oxx", "xxx", "xxo"], "turns": 3},
	"water_stone": {"chance": 1, "layout": ["xxx", "xxx", "xxo"], "turns": 3},
	"damp_rock": {"chance": 5, "layout": ["xxx", "xxx", "xox"], "turns": 3},
	"hard_stone": {"chance": 5, "layout": ["xx", "xx"], "turns": 0},
	"heart_scale": {"chance": 20, "layout": ["xo", "xx"], "turns": 3, "repeats": true},
	"heat_rock": {"chance": 5, "layout": ["xoxo", "xxxx", "xxxx"], "turns": 3},
	"icy_rock": {"chance": 5, "layout": ["oxxo", "xxxx", "xxxx", "xoox"], "turns": 3},
	"iron_ball": {"chance": 5, "layout": ["xxx", "xxx", "xxx"], "turns": 0},
	"light_clay": {"chance": 5, "layout": ["xoxo", "xxxo", "xxxx", "oxox"], "turns": 3},
	"max_revive": {"chance": 1, "layout": ["xxx", "xxx", "xxx"], "turns": 3},
	"odd_keystone": {"chance": 1, "layout": ["xxxx", "xxxx", "xxxx", "xxxx"], "turns": 3},
	"rare_bone": {"chance": 1, "layout": ["xoooox", "xxxxxx", "xoooox"], "turns": 1},
	"revive": {"chance": 5, "layout": ["oxo", "xxx", "oxo"], "turns": 1},
	"smooth_rock": {"chance": 5, "layout": ["ooxo", "xxxo", "oxxx", "oxoo"], "turns": 3},
	"star_piece": {"chance": 5, "layout": ["oxo", "xxx", "oxo"], "turns": 0},
	"draco_plate": {"chance": 1, "layout": ["xxxx", "xxxx", "xxxx"], "turns": 1},
	"dread_plate": {"chance": 1, "layout": ["xxxx", "xxxx", "xxxx"], "turns": 1},
	"earth_plate": {"chance": 1, "layout": ["xxxx", "xxxx", "xxxx"], "turns": 1},
	"fist_plate": {"chance": 1, "layout": ["xxxx", "xxxx", "xxxx"], "turns": 1},
	"flame_plate": {"chance": 1, "layout": ["xxxx", "xxxx", "xxxx"], "turns": 1},
	"icicle_plate": {"chance": 1, "layout": ["xxxx", "xxxx", "xxxx"], "turns": 1},
	"insect_plate": {"chance": 1, "layout": ["xxxx", "xxxx", "xxxx"], "turns": 1},
	"iron_plate": {"chance": 1, "layout": ["xxxx", "xxxx", "xxxx"], "turns": 1},
	"meadow_plate": {"chance": 1, "layout": ["xxxx", "xxxx", "xxxx"], "turns": 1},
	"mind_plate": {"chance": 1, "layout": ["xxxx", "xxxx", "xxxx"], "turns": 1},
	"pixie_plate": {"chance": 1, "layout": ["xxxx", "xxxx", "xxxx"], "turns": 1},
	"sky_plate": {"chance": 1, "layout": ["xxxx", "xxxx", "xxxx"], "turns": 1},
	"splash_plate": {"chance": 1, "layout": ["xxxx", "xxxx", "xxxx"], "turns": 1},
	"spooky_plate": {"chance": 1, "layout": ["xxxx", "xxxx", "xxxx"], "turns": 1},
	"stone_plate": {"chance": 1, "layout": ["xxxx", "xxxx", "xxxx"], "turns": 1},
	"toxic_plate": {"chance": 1, "layout": ["xxxx", "xxxx", "xxxx"], "turns": 1},
	"zap_plate": {"chance": 1, "layout": ["xxxx", "xxxx", "xxxx"], "turns": 1},
	"armor_fossil": {"chance": 5, "layout": ["oxxxo", "oxxxo", "xxxxx", "oxxxo"], "turns": 3},
	"claw_fossil": {"chance": 5, "layout": ["ooxx", "oxxx", "oxxx", "xxxo", "xxoo"], "turns": 3},
	"dome_fossil": {"chance": 5, "layout": ["xxxxx", "xxxxx", "xxxxx", "oxxxo"], "turns": 3},
	"helix_fossil": {"chance": 5, "layout": ["oxxx", "xxxx", "xxxx", "xxxo"], "turns": 3},
	"old_amber": {"chance": 5, "layout": ["oxxx", "xxxx", "xxxx", "xxxo"], "turns": 1},
	"root_fossil":
	{"chance": 5, "layout": ["xxxxo", "xxxxx", "xxoxx", "oooxx", "ooxxo"], "turns": 3},
	"skull_fossil": {"chance": 5, "layout": ["xxxx", "xxxx", "xxxx", "oxxo"], "turns": 3},
}
## The reference's irons.
const IRONS: Dictionary[String, Dictionary] = {
	"anti_stair": {"chance": 20, "layout": ["xo", "xx", "ox"], "turns": 1},
	"big_square": {"chance": 20, "layout": ["xxx", "xxx", "xxx"], "turns": 0},
	"line": {"chance": 20, "layout": ["xxxx"], "turns": 1},
	"rectangle": {"chance": 20, "layout": ["xxxx", "xxxx"], "turns": 1},
	"square": {"chance": 20, "layout": ["xx", "xx"], "turns": 0},
	"stair": {"chance": 20, "layout": ["ox", "xx", "xo"], "turns": 1},
	"t_tetrimino": {"chance": 20, "layout": ["oxo", "xxx"], "turns": 3},
}
## Each tool: `cost`, the points of give a blow takes from the wall;
## `center`, the layers it takes off the cell hit; `side`, off the four next
## to it; `locked`, held only once `WgMiningService.dynamite_unlocked` is
## set. The reference's.
const TOOLS: Dictionary[String, Dictionary] = {
	"pickaxe": {"cost": 1, "center": 2, "side": 1},
	"mace": {"cost": 2, "center": 2, "side": 2},
	"dynamite": {"cost": 8, "center": 6, "side": 4, "locked": true},
}

## The wall's cells across and down.
@export var width := 16
@export var height := 13
## The items buried, by id; see the class.
@export var items: Dictionary[String, Dictionary] = ITEMS.duplicate(true)
## The irons, by name.
@export var irons: Dictionary[String, Dictionary] = IRONS.duplicate(true)
## How many items a wall holds when a script does not say: drawn between
## these; a number a script gives is held between them too.
@export var least_items := 2
@export var most_items := 5
## How many irons a wall holds: drawn between these.
@export var least_irons := 4
@export var most_irons := 7
## The layers of earth laid in patches, a patch of each in turn, over and
## over: a cell's layers, the blows it takes (the reference's 6, 4, 2).
@export var layers: Array[int] = [6, 4, 2]
## The same in the hard mode (the reference's 4, 3, 6).
@export var hard_layers: Array[int] = [4, 3, 6]
## The points of give: the wall falls once the blows' costs reach them.
@export var wall := 61
## The tools, in the order the view key turns them; see `TOOLS`.
@export var tools: Dictionary[String, Dictionary] = TOOLS.duplicate(true)


func _validate() -> PackedStringArray:
	var problems := PackedStringArray()
	if width < 1 or height < 1:
		problems.append("width and height need a cell; using 16 by 13")
		width = 16
		height = 13
	most_items = maxi(most_items, maxi(least_items, 0))
	least_items = clampi(least_items, 0, most_items)
	most_irons = maxi(most_irons, maxi(least_irons, 0))
	least_irons = clampi(least_irons, 0, most_irons)
	if not _all_laid(layers):
		problems.append("layers needs layers of 1 at least; using 6, 4, 2")
		layers = [6, 4, 2]
	if not _all_laid(hard_layers):
		problems.append("hard_layers needs layers of 1 at least; using 4, 3, 6")
		hard_layers = [4, 3, 6]
	if tools.is_empty():
		problems.append("tools needs a tool; using the reference's")
		tools = TOOLS.duplicate(true)
	return problems


static func _all_laid(list: Array[int]) -> bool:
	return not list.is_empty() and list.all(func(layer: int) -> bool: return layer >= 1)
