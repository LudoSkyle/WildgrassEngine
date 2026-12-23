## Inner Focus, Own Tempo, Leaf Guard and Sweet Veil (feature 33, step 6c),
## as the reference's: a status kept off the holder (Sweet Veil: off its
## side), its banner, then its words:
## - Inner Focus: no flinching, no words; a launcher needed;
## - Own Tempo: no confusion, "{pokemon} doesn't become confused!"
##   (19:357);
## - Leaf Guard: in the sun felt, no major status, "{pokemon} cannot be
##   burned!"… Rest too; with no launcher (Toxic Spikes), kept too: the
##   reference lets it through;
## - Sweet Veil: no sleep, "{pokemon} surrounded itself with a veil of
##   sweetness!" (19:1186); a launcher needed; it reaches allies
##   (`reaches_allies()`);
## - Water Veil (step 6d, `water_veil.gd`): no burn, "{pokemon} cannot be
##   burned!" (19:270); with no launcher too (the reference needs one).
## Unless the launcher breaks the mold. Intimidate's banner on Inner Focus
## and Own Tempo is `intimidate.gd`'s.
extends WgAbilityEffect

const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")

## Leaf Guard's words, by status.
const LEAF_GUARD: Dictionary[StringName, String] = {
	&"poison": "wg.battle.cannot.poison",
	&"toxic": "wg.battle.cannot.poison",
	&"sleep": "wg.battle.stays_awake",
	&"freeze": "wg.battle.cannot.freeze",
	&"paralysis": "wg.battle.cannot.paralysis",
	&"burn": "wg.battle.cannot.burn",
}


func on_status_prevention(
	battle: WgBattle, target: WgBattler, status: StringName, launcher: WgBattler, _move: WgMove
) -> StringName:
	var words := _words(target, status, launcher)
	if words == "-" or _BattleAbilities.breaks_the_mold(battle, launcher, holder):
		return &""
	show_banner(battle)
	if not words.is_empty():
		battle.say(words, {"pokemon": target.name()}, target)
	return PREVENT


## The words it keeps `status` off `target` with; "-" if it doesn't.
func _words(target: WgBattler, status: StringName, launcher: WgBattler) -> String:
	match name:
		&"inner_focus":
			if target == holder and status == &"flinch" and launcher != null:
				return ""
		&"own_tempo":
			if target == holder and status == &"confusion":
				return "wg.battle.cannot_be_confused"
		&"leaf_guard":
			if (
				target == holder
				and LEAF_GUARD.has(status)
				and _BattleAbilities.weather_of(self) == &"sunny"
			):
				return LEAF_GUARD[status]
		&"sweet_veil":
			if target.side == holder.side and status == &"sleep" and launcher != null:
				return "wg.battle.sweet_veil"
		&"water_veil":
			if target == holder and status == &"burn":
				return "wg.battle.cannot.burn"
	return "-"


func reaches_allies() -> bool:
	return name == &"sweet_veil"
