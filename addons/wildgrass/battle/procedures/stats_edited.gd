## Stats averaged or swapped till the Pokémon leaves, stages swapped
## (design 41, batch 23), as the reference's: Power Split and Guard Split
## (their stats averaged, rounded down: `SPLIT`), Speed Swap (the Speeds
## swapped, nothing said), Power Trick (its user's Attack and Defense:
## `effects/power_trick.gd`), Power Swap, Guard Swap and Heart Swap (their
## stages swapped: `SWAPPED`). "But it failed!" when every target is out of
## reach (Fly), which is left out.
extends WgMoveProcedure

const _PowerTrick := preload("res://addons/wildgrass/battle/effects/power_trick.gd")

## The stats each move averages.
const SPLIT: Dictionary[StringName, Array] = {
	&"power_split": [&"attack", &"special_attack"],
	&"guard_split": [&"defense", &"special_defense"],
}
## The stages each move swaps.
const SWAPPED: Dictionary[StringName, Array] = {
	&"power_swap": [&"attack", &"special_attack"],
	&"guard_swap": [&"defense", &"special_defense"],
	&"heart_swap": WgBattler.STAGED,
}
## The words of each move, about its user.
const WORDS: Dictionary[StringName, String] = {
	&"power_split": "wg.battle.power_shared",
	&"guard_split": "wg.battle.guard_shared",
	&"power_trick": "wg.battle.power_tricked",
	&"power_swap": "wg.battle.power_swapped",
	&"guard_swap": "wg.battle.guard_swapped",
	&"heart_swap": "wg.battle.stages_swapped",
}


func proceed(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	if targets.all(_away):
		battle.say("wg.battle.failed")
		return false
	return super(battle, user, move, targets)


func deal_effect(
	battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]
) -> bool:
	for target in targets:
		if _away(target):
			continue
		if move.effect == &"power_trick":
			_trick(target)
		elif move.effect == &"speed_swap":
			var speed := user.basis(&"speed")
			user.set_basis(&"speed", target.basis(&"speed"))
			target.set_basis(&"speed", speed)
		elif SPLIT.has(move.effect):
			for stat: StringName in SPLIT[move.effect]:
				@warning_ignore("integer_division")
				var shared := (user.basis(stat) + target.basis(stat)) / 2
				user.set_basis(stat, shared)
				target.set_basis(stat, shared)
		else:
			for stat: StringName in SWAPPED[move.effect]:
				var theirs: int = target.stages[stat]
				_BattleStatuses.set_stage(battle, target, stat, user.stages[stat])
				_BattleStatuses.set_stage(battle, user, stat, theirs)
		# Power Trick's target is its user.
		if WORDS.has(move.effect):
			battle.say(WORDS[move.effect], {"pokemon": user.name()}, user)
	return true


## Power Trick on `battler`: its Attack and Defense swapped, its mark put
## on; swapped back and the mark gone if it has it.
static func _trick(battler: WgBattler) -> void:
	_PowerTrick.swap(battler)
	var mark := battler.effect(&"power_trick")
	if mark != null:
		mark.kill()
	else:
		battler.add_effect(_PowerTrick.new(battler))


static func _away(target: WgBattler) -> bool:
	return target.effect(&"out_of_reach") != null
