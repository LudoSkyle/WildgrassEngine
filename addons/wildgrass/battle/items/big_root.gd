## Big Root (feature 33, step 6fc), as the reference's: a drain by one of
## the holder's moves gives back × 1.3 (`on_pre_drain`). A seed's drain to
## the holder too (Leech Seed), as the main games: the seed passes its
## move, where the reference's passes none.
extends WgItemEffect

## The drain, times this.
const FACTOR := 1.3


func on_pre_drain(_battle: WgBattle, user: WgBattler, _target: WgBattler, move: WgMove) -> float:
	return FACTOR if user == holder and move != null else 1.0
