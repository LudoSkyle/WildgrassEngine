## Wonder Room (design 41, batch 25), as the reference's: on the field for
## `TURNS` turns, counted at the end of each. As it comes, "It created a
## bizarre area in which Defense and Sp. Def stats are swapped!" (18:184),
## and the Defense and Sp. Defense of the battlers given swap
## (`set_basis()`); one coming in later keeps its own. As it ends, or once
## used again, "Wonder Room wore off, and Defense and Sp. Def stats
## returned to normal!" (18:185), and those it swapped swap back, but one
## that left the field in between: its stats came back as it left.
## Why: Better than the reference: it swaps back whoever it swapped and is
## on the field, so one that left and came back would be swapped anew.
extends WgBattleEffect

## Its turns.
const TURNS := 5

var _swapped: Array[WgBattler] = []


func _init(battlers: Array[WgBattler]) -> void:
	name = &"wonder_room"
	counter = TURNS
	_swapped.assign(battlers)


## Said as it comes: the battlers given swap.
func swap_all(battle: WgBattle) -> void:
	battle.say("wg.battle.wonder_room")
	for battler in _swapped:
		swap(battler)


## `who` leaves the field (not as it Mega Evolves: `who` is `with`).
func on_switch_event(_battle: WgBattle, who: WgBattler, with: WgBattler) -> void:
	if who != with:
		_swapped.erase(who)


func on_delete(battle: WgBattle) -> void:
	battle.say("wg.battle.wonder_room.ended")
	for battler in _swapped:
		swap(battler)


## `battler`'s Defense and Sp. Defense swapped.
static func swap(battler: WgBattler) -> void:
	var defense := battler.basis(&"defense")
	battler.set_basis(&"defense", battler.basis(&"special_defense"))
	battler.set_basis(&"special_defense", defense)
