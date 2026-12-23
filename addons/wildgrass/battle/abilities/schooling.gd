## The forms by HP (feature 33, step 6d''; design 41, batch 40), as the
## reference's Zen Mode and its rows: coming onto the field and at each end
## of turn, the holder takes the form its HP gives (`form_wanted()`). A
## change shows its banner, the new form, then the words of `TEXTS` for an
## odd form (shown) or an even one (back), none when empty. Leaving the
## field, it takes its resting form (`rest_form()`), silently. A form its
## species doesn't have is form 0, as the reference's. Its Pokémon keeps
## its own form (`WgBattler.change_form()`).
## - Schooling: from level 20 with a quarter of its HP or more, form 1 (a
##   school), else 0: "{pokemon} formed a school!" or "{pokemon} stopped
##   schooling!" (59:1864, 59:1868; the reference points at lines file 18
##   doesn't have).
## - Zen Mode: at half its HP or less, its odd form (Zen), else its even
##   one: "Zen Mode triggered!" or "Zen Mode ended!" (18:191, 18:192),
##   naming no Pokémon.
## - Shields Down: at half its HP or less, its odd form (Core), else form 0
##   (Meteor), unsaid (the reference points at lines file 18 doesn't have).
##   In form 0, it keeps every status off (`on_status_prevention`), its
##   banner shown, unless a mold breaker gives it; nothing given by none.
extends WgAbilityEffect

const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")
const _BattleForms := preload("res://addons/wildgrass/battle/battle_forms.gd")

## The lowest level Schooling forms a school at.
const LEVEL := 20
## The words of each, for an odd form, then an even one.
const TEXTS: Dictionary[StringName, Array] = {
	&"schooling": ["wg.battle.schooling", "wg.battle.schooling.ended"],
	&"zen_mode": ["wg.battle.zen_mode", "wg.battle.zen_mode.ended"],
	&"shields_down": ["", ""],
}


func on_switch_event(battle: WgBattle, who: WgBattler, with: WgBattler) -> void:
	if who == holder and who != with:
		var resting := _existing(rest_form())
		if holder.form != resting:
			_BattleForms.change(battle, holder, resting)
	elif with == holder:
		_calibrate(battle)


func on_end_turn_event(battle: WgBattle) -> void:
	if holder.is_alive():
		_calibrate(battle)


func on_status_prevention(
	battle: WgBattle, target: WgBattler, _status: StringName, launcher: WgBattler, _move: WgMove
) -> StringName:
	if name != &"shields_down" or target != holder or holder.look_form() != 0:
		return &""
	if launcher == null or _BattleAbilities.breaks_the_mold(battle, launcher, holder):
		return &""
	show_banner(battle)
	return PREVENT


## The form it should be in now.
func form_wanted() -> int:
	var half := holder.hp * 2 <= holder.max_hp
	match name:
		&"zen_mode":
			return holder.look_form() | 1 if half else holder.look_form() & ~1
		&"shields_down":
			return holder.look_form() | 1 if half else 0
	return 1 if holder.level >= LEVEL and holder.hp * 4 >= holder.max_hp else 0


## The form it takes leaving the field.
func rest_form() -> int:
	return holder.form & ~1 if name == &"zen_mode" else 0


func _calibrate(battle: WgBattle) -> void:
	var wanted := _existing(form_wanted())
	if wanted == holder.look_form():
		return
	var said: String = TEXTS.get(name, ["", ""])[0 if wanted % 2 == 1 else 1]
	# Zen Mode's words name no Pokémon.
	var about := name != &"zen_mode"
	_BattleForms.change(battle, holder, wanted, said if about else "", self)
	if not about:
		battle.say(said)


## `form` if its species (as it looks, transformed) has it, else 0.
func _existing(form: int) -> int:
	var like := holder.shown_like() if holder.is_transformed() else holder.pokemon
	for found in like.species_data().forms:
		if found.form == form:
			return form
	return 0
