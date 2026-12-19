## `spectral_thief` (design 41, batch 11): Spectral Thief. Before its blow,
## each target standing with a stage above 0 gives each such stage to its
## user, which takes it as its own whatever it had (as the reference's),
## the target's back to 0: "{pokemon} stole the target's boosted stats!"
## (59:1934); then `basic`'s blow.
##
## Why: Better than the reference: it steals the stages before its blow,
## as Poképédia and the Pokémon fandom wiki say (the reference: after it).
extends "res://addons/wildgrass/battle/procedures/basic.gd"


func deal_damage(
	battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]
) -> bool:
	for target in targets:
		if target.is_alive() and boosted(target):
			for stat: StringName in target.stages:
				if target.stages[stat] > 0:
					user.stages[stat] = target.stages[stat]
					target.stages[stat] = 0
			battle.say("wg.battle.stole_boosts", {"pokemon": user.name()}, user)
	return super(battle, user, move, targets)


## True if one of `battler`'s stages is above 0.
static func boosted(battler: WgBattler) -> bool:
	return battler.stages.values().any(func(stage: int) -> bool: return stage > 0)
