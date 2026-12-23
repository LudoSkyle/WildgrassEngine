## Flower Veil (design 41, batch 32), as the reference's: it reaches
## allies (`reaches_allies()`), and keeps another's doing off its side's
## Grass Pokémon, unless the launcher breaks the mold:
## - a stat lowered, its own move's too (Leaf Storm): its banner, then
##   "{pokemon}'s stats were not lowered!" (19:198);
## - a status (confusion and flinching too) given by another: its banner,
##   then "{pokemon} surrounded itself with a veil of petals!" (19:1180).
## Both name the holder, as the reference's. A launcher is needed.
extends WgAbilityEffect

const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")


func on_stat_decrease_prevention(
	battle: WgBattle,
	target: WgBattler,
	_stat: StringName,
	_stages: int,
	launcher: WgBattler,
	_move: WgMove
) -> StringName:
	if not _guards(battle, target, launcher):
		return &""
	show_banner(battle)
	battle.say("wg.battle.stats_not_lowered", {"pokemon": holder.name()}, holder)
	return PREVENT


func on_status_prevention(
	battle: WgBattle, target: WgBattler, _status: StringName, launcher: WgBattler, _move: WgMove
) -> StringName:
	if not _guards(battle, target, launcher) or launcher == target:
		return &""
	show_banner(battle)
	battle.say("wg.battle.flower_veil", {"pokemon": holder.name()}, holder)
	return PREVENT


## True if it keeps `launcher`'s doing off `target`, its holder or an
## ally: it is asked only of the target's effects and its allies'.
func _guards(battle: WgBattle, target: WgBattler, launcher: WgBattler) -> bool:
	if launcher == null or not target.has_type(&"grass"):
		return false
	return not _BattleAbilities.breaks_the_mold(battle, launcher, holder)


func reaches_allies() -> bool:
	return true
