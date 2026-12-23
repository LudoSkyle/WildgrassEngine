## Immunity, Insomnia and Vital Spirit (feature 33, step 6e), as the
## reference's: the holder can't have their statuses (Immunity: poison;
## Insomnia, Vital Spirit: sleep): its banner, then "{pokemon} cannot be
## poisoned!" (19:252) or "{pokemon} stays awake!" (19:318), unless the
## launcher breaks the mold. One it has anyway (given by a mold breaker)
## is cured on entering and after each action: its banner, then its cure's
## words. With no launcher (Toxic Spikes), kept off too: the reference
## lets it through, then cures it as the holder enters. Water Bubble
## (`water_bubble.gd`, step 6e''a) keeps burns off the same way. Limber
## (paralysis: "{pokemon} cannot be paralyzed!", 19:285) and Magma Armor
## (freeze: "{pokemon} cannot be frozen solid!", 19:300) are its rows (design 41,
## batch 39).
extends WgAbilityEffect

const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")

## Each one's statuses, and the words keeping one off.
const KEPT: Dictionary[StringName, Array] = {
	&"immunity": [[&"poison", &"toxic"], "wg.battle.cannot.poison"],
	&"pastel_veil": [[&"poison", &"toxic"], "wg.battle.cannot.poison"],
	&"insomnia": [[&"sleep"], "wg.battle.stays_awake"],
	&"vital_spirit": [[&"sleep"], "wg.battle.stays_awake"],
	&"water_bubble": [[&"burn"], "wg.battle.cannot.burn"],
	&"thermal_exchange": [[&"burn"], "wg.battle.cannot.burn"],
	&"limber": [[&"paralysis"], "wg.battle.cannot.paralysis"],
	&"magma_armor": [[&"freeze"], "wg.battle.cannot.freeze"],
}


func on_status_prevention(
	battle: WgBattle, target: WgBattler, status: StringName, launcher: WgBattler, _move: WgMove
) -> StringName:
	if target != holder or status not in _statuses():
		return &""
	if _BattleAbilities.breaks_the_mold(battle, launcher, holder):
		return &""
	show_banner(battle)
	battle.say(KEPT[name][1], {"pokemon": holder.name()}, holder)
	return PREVENT


func on_switch_event(battle: WgBattle, _who: WgBattler, with: WgBattler) -> void:
	if with == holder:
		_cure(battle)


func on_post_action_event(battle: WgBattle) -> void:
	_cure(battle)


func _statuses() -> Array:
	return KEPT[name][0] if KEPT.has(name) else []


func _cure(battle: WgBattle) -> void:
	if not holder.is_alive() or holder.status not in _statuses():
		return
	show_banner(battle)
	battle.cure(holder, true)
