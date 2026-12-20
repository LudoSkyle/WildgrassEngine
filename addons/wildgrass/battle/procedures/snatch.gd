## `snatch` (design 41, batch 20), as the reference's: its user steals the
## next `snatchable` move another Pokémon uses this turn, a foe's or an
## ally's (`snatcher()` of `battle_field.gd`): "{pokemon} waits for a
## target to make a move!" (19:751). "But it failed!" when it waits
## already.
extends WgMoveProcedure

const _Snatch := preload("res://addons/wildgrass/battle/effects/snatch.gd")


func proceed(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	if user.effect(&"snatch") != null:
		battle.say("wg.battle.failed")
		return false
	return super(battle, user, move, targets)


func deal_effect(
	battle: WgBattle, user: WgBattler, _move: WgMove, _targets: Array[WgBattler]
) -> bool:
	user.add_effect(_Snatch.new())
	battle.say("wg.battle.snatch", {"pokemon": user.name()}, user)
	return true
