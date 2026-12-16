## Fairy Lock (feature 33) on the field until the end of the next turn, as
## the main games: no Pokémon can run away nor switch out, "{pokemon}
## can't escape!"; a Ghost can (`held()` of `battle_choosing.gd`).
extends WgBattleEffect


func _init() -> void:
	name = &"fairy_lock"
	counter = 2


func escape_refusal(battle: WgBattle, battler: WgBattler, _running: bool) -> bool:
	battle.say("wg.battle.cant_escape", {"pokemon": battler.name()}, battler)
	return true
