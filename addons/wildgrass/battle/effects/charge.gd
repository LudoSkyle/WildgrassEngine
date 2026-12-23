## Charge (design 41, batch 24), as the reference's: its holder's
## Electric moves at twice their power till the end of the next turn, the
## first one not ending it. From Electromorphosis or Wind Power
## (`abilities/charged_up.gd`), with no end till its holder has used an
## Electric move, whatever it did, as the main games.
extends WgBattleEffect

## The turns it lasts, the end of the turn it came included.
const TURNS := 2

## The moves its holder had used as it came; -1: it lasts `TURNS` turns.
var _used := -1


## `charged`: its holder, when it lasts till the next Electric move used.
func _init(charged: WgBattler = null) -> void:
	name = &"charge"
	if charged == null:
		counter = TURNS
	else:
		_used = charged.history.size()


func base_power_multiplier(user: WgBattler, _target: WgBattler, move: WgMove, _power: int) -> float:
	return 2.0 if user == holder and move.type == &"electric" else 1.0


func on_post_action_event(_battle: WgBattle) -> void:
	if _used < 0:
		return
	for used: Dictionary in holder.history.slice(_used):
		if (used["move"] as WgMove).type == &"electric":
			kill()
			return
	_used = holder.history.size()
