## Pastel Veil: Immunity (`status_immunity.gd`) for its holder and its
## allies (it reaches them): no poison given to them, "{pokemon} cannot be
## poisoned!" (19:252) naming the one aimed at, unless the launcher breaks
## the mold. As its holder comes in, each poisoned ally is cured, its banner
## then the cure's words.
extends "res://addons/wildgrass/battle/abilities/status_immunity.gd"


func on_status_prevention(
	battle: WgBattle, target: WgBattler, status: StringName, launcher: WgBattler, _move: WgMove
) -> StringName:
	if status not in _statuses():
		return &""
	if _BattleAbilities.breaks_the_mold(battle, launcher, holder):
		return &""
	show_banner(battle)
	battle.say(KEPT[name][1], {"pokemon": target.name()}, target)
	return PREVENT


func on_switch_event(battle: WgBattle, who: WgBattler, with: WgBattler) -> void:
	super(battle, who, with)
	if with != holder:
		return
	for ally in battle.allies_of(holder):
		if ally.status in _statuses():
			show_banner(battle)
			battle.cure(ally, true)


func reaches_allies() -> bool:
	return true
