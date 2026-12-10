## The `trainer` config: the badges a player can win, in the order a
## trainer card shows them, and the pause menu's trainer card entry.
class_name WgTrainerConfig
extends WgConfig

## The badges' ids, in order. By default the main games' eight.
@export var badges: Array[String] = [
	"badge_1", "badge_2", "badge_3", "badge_4", "badge_5", "badge_6", "badge_7", "badge_8"
]
## The menu's trainer card entry shows while this story condition holds;
## empty: always.
@export var card_condition := ""


func _validate() -> PackedStringArray:
	var problems := PackedStringArray()
	var kept: Array[String] = []
	for id: String in badges:
		if id.strip_edges().is_empty():
			problems.append("badges: an empty id; left out")
		elif id in kept:
			problems.append("badges: '%s' twice; kept once" % id)
		else:
			kept.append(id)
	badges = kept
	return problems
