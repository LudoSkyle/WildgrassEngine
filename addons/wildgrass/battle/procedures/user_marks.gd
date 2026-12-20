## Moves putting a mark on their user after their stages (design 41,
## batch 24), as the reference's: Charge (`effects/charge.gd`, "{pokemon}
## began charging power!", 19:664, none if it has one), Focus Energy
## (`effects/focus_energy.gd`, "{pokemon} is getting pumped!", 19:1047;
## "But it failed!" if every target has it), Minimize (`effects/minimize.gd`),
## Autotomize (100 kg lighter, at least 0.1 kg, "{pokemon} became nimble!",
## 19:1108, only if its Speed rose).
extends WgMoveProcedure

const _Charge := preload("res://addons/wildgrass/battle/effects/charge.gd")
const _FocusEnergy := preload("res://addons/wildgrass/battle/effects/focus_energy.gd")
const _Minimize := preload("res://addons/wildgrass/battle/effects/minimize.gd")

## The weight Autotomize takes off, in kg, as the reference's.
const LIGHTENED := 100.0


func proceed(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	if (
		move.effect == &"focus_energy"
		and targets.all(
			func(target: WgBattler) -> bool: return target.effect(&"focus_energy") != null
		)
	):
		battle.say("wg.battle.failed")
		return false
	return super(battle, user, move, targets)


## Autotomize: lighter only if its stages changed, as the reference's
## (its user is its only target).
func deal_stats(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	if move.effect != &"autotomize":
		return super(battle, user, move, targets)
	var before: Array[Dictionary] = []
	for target in targets:
		before.append(target.stages.duplicate())
	super(battle, user, move, targets)
	for index in targets.size():
		if targets[index].stages != before[index]:
			return true
	return false


func deal_effect(
	battle: WgBattle, _user: WgBattler, move: WgMove, targets: Array[WgBattler]
) -> bool:
	for target in targets:
		match move.effect:
			&"charge":
				if target.effect(&"charge") == null:
					target.add_effect(_Charge.new())
					battle.say("wg.battle.charging", {"pokemon": target.name()}, target)
			&"focus_energy":
				if target.effect(&"focus_energy") == null:
					target.add_effect(_FocusEnergy.new(battle, target))
					battle.say("wg.battle.focused", {"pokemon": target.name()}, target)
			&"minimize":
				if target.effect(&"minimize") == null:
					target.add_effect(_Minimize.new())
			&"autotomize":
				target.set_weight(maxf(target.weight() - LIGHTENED, 0.1))
				battle.say("wg.battle.nimble", {"pokemon": target.name()}, target)
	return true
