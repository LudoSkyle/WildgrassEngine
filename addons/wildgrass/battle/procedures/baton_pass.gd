## `baton_pass` (Baton Pass, design 39), as the reference's: its user
## leaves, even held (Mean Look, Wrap), and the one coming in takes its
## stages, its confusion and the effects that pass (`on_baton_pass()`):
## the player chooses who comes, a trainer's draws one, right after the
## move. "But it failed!" with no one to come (a wild Pokémon's).
extends WgMoveProcedure

const _BattleTrainer := preload("res://addons/wildgrass/battle/battle_trainer.gd")
const _BatonPass := preload("res://addons/wildgrass/battle/effects/baton_pass.gd")


func proceed(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	if _BattleTrainer.bench(battle, user).is_empty():
		battle.say("wg.battle.failed")
		return false
	return super(battle, user, move, targets)


func deal_effect(
	battle: WgBattle, user: WgBattler, _move: WgMove, _targets: Array[WgBattler]
) -> bool:
	user.add_effect(_BatonPass.new())
	if not battle.switch_requests.any(func(asked: Dictionary) -> bool: return asked["who"] == user):
		battle.switch_requests.append({"who": user})
	return true
