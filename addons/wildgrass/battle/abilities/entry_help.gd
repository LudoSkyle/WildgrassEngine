## Hospitality, Curious Medicine and Costar: what its holder does for, or
## takes from, its allies as it comes in; nothing with none.
## - Hospitality: an ally drawn among those that can be healed: its banner,
##   then 1/4 of that one's max HP back;
## - Curious Medicine: its banner, then each ally next to it with a stage
##   changed loses them all, "{pokemon}'s stat changes were removed!" (19:195);
## - Costar: an ally drawn among those with a stage changed or a Focus
##   Energy: its banner, "{pokemon} copied {target}'s stat changes!"
##   (19:1053), its stages and that Focus Energy taken.
extends WgAbilityEffect

const _BattleHealth := preload("res://addons/wildgrass/battle/battle_health.gd")
const _BattleStatuses := preload("res://addons/wildgrass/battle/battle_statuses.gd")
const _BattleTargets := preload("res://addons/wildgrass/battle/battle_targets.gd")
const _FocusEnergy := preload("res://addons/wildgrass/battle/effects/focus_energy.gd")


func on_switch_event(battle: WgBattle, _who: WgBattler, with: WgBattler) -> void:
	if with != holder:
		return
	match name:
		&"hospitality":
			_welcome(battle)
		&"curious_medicine":
			_cleanse(battle)
		&"costar":
			_copy(battle)


func _welcome(battle: WgBattle) -> void:
	var ally := _drawn(
		battle, func(each: WgBattler) -> bool: return _BattleHealth.can_heal(battle, each)
	)
	if ally == null:
		return
	show_banner(battle)
	@warning_ignore("integer_division")
	_BattleHealth.heal(battle, ally, ally.max_hp / 4)


func _cleanse(battle: WgBattle) -> void:
	var staged := _BattleTargets.near(holder, battle.allies_of(holder)).filter(_is_staged)
	if staged.is_empty():
		return
	show_banner(battle)
	for ally: WgBattler in staged:
		ally.reset_stages()
		battle.say("wg.battle.stats_reset", {"pokemon": ally.name()}, ally)


func _copy(battle: WgBattle) -> void:
	var ally := _drawn(
		battle,
		func(each: WgBattler) -> bool:
			return _is_staged(each) or each.effect(&"focus_energy") != null
	)
	if ally == null:
		return
	show_banner(battle)
	for stat in WgBattler.STAGED:
		_BattleStatuses.set_stage(battle, holder, stat, ally.stages[stat])
	if ally.effect(&"focus_energy") != null and holder.effect(&"focus_energy") == null:
		holder.add_effect(_FocusEnergy.new(battle, holder))
	battle.say("wg.battle.stages_copied", {"pokemon": holder.name(), "target": ally.name()}, holder)


## One of the holder's allies on the field that `fits`, drawn; null with none.
func _drawn(battle: WgBattle, fits: Callable) -> WgBattler:
	var found := battle.allies_of(holder).filter(fits)
	if found.is_empty():
		return null
	return found[battle.random.randi_range(0, found.size() - 1)]


static func _is_staged(battler: WgBattler) -> bool:
	return battler.stages.values().any(func(stage: int) -> bool: return stage != 0)
