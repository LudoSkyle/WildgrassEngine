## The `mystery_gifts` config: the gifts of the game's own files, and the
## address of a list to read more from. None by default: a game that sets
## nothing gives nothing and connects nowhere.
class_name WgMysteryGiftsConfig
extends WgConfig

const _OnlineList := preload("res://addons/wildgrass/mystery_gift/online_list.gd")

## The game's gifts, each `{giftId, title, items, creatures, eggs, code}`:
## one that is wrong is logged and left out, the others kept. `code` is the
## fingerprint `make_code.gd` gives, never the code itself.
@export var gifts: Array = []
## The address of a list of gifts in the same format, a plain JSON file, read
## when the player asks for it: `https://…`. Empty: the game never connects.
@export var url := ""
## How many seconds it waits for the list, 1 to 60.
@export var timeout := 10.0


func _validate() -> PackedStringArray:
	var problems := PackedStringArray()
	var problem := _OnlineList.address_problem(url) if not url.is_empty() else ""
	if not problem.is_empty():
		problems.append("url %s; the game stays offline" % problem)
		url = ""
	if timeout < 1.0 or timeout > 60.0:
		problems.append("timeout must be 1 to 60 seconds, got %s; using 10" % timeout)
		timeout = 10.0
	return problems
