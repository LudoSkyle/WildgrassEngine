## Lucky Chant (design 41, batch 26): on a side for `TURNS` turns, no
## critical hit on a Pokémon on it, as the reference's. As it ends, "Your
## team's Lucky Chant wore off!" (18:152, 153 for the foe's).
extends WgBattleEffect

## Its turns, the end of the turn it came included.
const TURNS := 5

## Its side: 0 the player's, 1 the foe's.
var side := 0


func _init(on_side: int) -> void:
	name = &"lucky_chant"
	side = on_side
	counter = TURNS


## Court Change took it across.
func on_side_swap(to: int) -> void:
	side = to


func prevents_critical_hit(_user: WgBattler, target: WgBattler, _move: WgMove) -> bool:
	return target.side == side


func on_delete(battle: WgBattle) -> void:
	battle.say("wg.battle.lucky_chant.ended" + ("" if side == 0 else ".foe"))
