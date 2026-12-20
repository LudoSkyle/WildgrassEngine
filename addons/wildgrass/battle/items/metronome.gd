## The item Metronome (feature 33), as the reference's: its holder's move
## × 1.1 more for each success of that same move in a row before it
## (`mod2_multiplier`, after the critical hit), × 2 at most, from the 10th.
## The row counts its holder's successes only (`history`): a miss or a
## failure between two uses neither breaks nor lengthens it, another
## move's success breaks it.
##
## Why: the row grows by use, every blow and target of one use alike; the
## reference adds 1 to it at each blow's damage (Bullet Seed's blows × 1.1,
## × 1.2, × 1.3… on its second use), a slip.
extends WgItemEffect

## Each success in a row adds this to the factor.
const STEP := 0.1
## The factor at most.
const MOST := 2.0


func mod2_multiplier(user: WgBattler, _target: WgBattler, move: WgMove) -> float:
	if user != holder:
		return 1.0
	return minf(1.0 + STEP * _row(move.id), MOST)


## Its holder's successes of `id` in a row before this use.
func _row(id: StringName) -> int:
	var row := 0
	for index in range(holder.history.size() - 1, -1, -1):
		var used := holder.history[index]
		if not used["success"]:
			continue
		if (used["move"] as WgMove).id != id:
			break
		row += 1
	return row
