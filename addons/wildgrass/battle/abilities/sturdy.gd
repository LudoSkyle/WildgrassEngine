## Sturdy (feature 33, step 6d): one-hit KO moves don't affect the holder,
## its banner; at full HP, another's move that would knock it out leaves it
## 1 HP, its banner and "{pokemon} endured the hit!" (19:514) after the
## HP. Unless the move's user breaks the mold, as the main games (the
## reference tests it for the second only).
extends WgAbilityEffect

const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")


func on_move_ability_immunity(
	battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove
) -> bool:
	if target != holder or move.effect != &"ohko":
		return false
	if _BattleAbilities.breaks_the_mold(battle, user, holder):
		return false
	show_banner(battle)
	return true


func damage_from_move(
	battle: WgBattle,
	target: WgBattler,
	amount: int,
	user: WgBattler,
	move: WgMove,
	said: Array[WgBattleEvent]
) -> int:
	if (
		target != holder
		or user == holder
		or move == null
		or target.hp < target.max_hp
		or amount < target.hp
	):
		return amount
	if _BattleAbilities.breaks_the_mold(battle, user, holder):
		return amount
	var banner := WgBattleEvent.of(&"ability", holder)
	banner.what = name
	said.append(banner)
	said.append(
		WgBattleEvent.message(target.key("wg.battle.endured"), {"pokemon": target.name()}, target)
	)
	return target.hp - 1
