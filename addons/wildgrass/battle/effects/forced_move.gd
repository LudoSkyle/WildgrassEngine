## A move its holder must use again next turn, chosen by no one, without
## its PP (feature 33, step 5): a two-turn move's second turn, Outrage's
## rampage. It aims at the side and position aimed at first.
## With `pauses`, its turns wait while its holder is asleep, frozen or
## flinched, as the reference's (Rollout, Uproar, Bide).
extends WgBattleEffect

var move: WgMove
var target_side := 1
var target_position := 0
## True if its turns wait while its holder is asleep, frozen or flinched.
var pauses := false


func _init(forced: WgMove, aimed: WgBattler, turns: int) -> void:
	name = &"forced_move"
	move = forced
	if aimed != null:
		target_side = aimed.side
		target_position = aimed.position
	counter = turns


## One turn less, unless it `pauses` and its holder is asleep, frozen or
## flinched this turn (a flinch counted already too).
func count_down() -> void:
	if pauses and held_up(holder):
		return
	super()


## True if `battler` can't act this turn: asleep, frozen or flinched.
static func held_up(battler: WgBattler) -> bool:
	return (
		battler.status in [&"sleep", &"freeze"]
		or battler.effects.any(func(found: WgBattleEffect) -> bool: return found.name == &"flinch")
	)


func forced_choice(_battle: WgBattle) -> WgBattleChoice:
	return WgBattleChoice.force(move, target_side, target_position)
