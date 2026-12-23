## Strong Jaw, Tinted Lens (feature 33, step 6e''a), Mega Launcher,
## Neuroforce, Filter, Solid Rock and Prism Armor (design 41, batch 35),
## as the reference's, the damage's last modifier (`mod3_multiplier`), no
## banner:
## - Strong Jaw: the holder's biting moves × 1.5 (the main games: their
##   power);
## - Tinted Lens: the holder's moves that are not very effective × 2;
## - Mega Launcher: the holder's pulse moves × 1.5 (the main games: their
##   power);
## - Neuroforce: the holder's super effective moves × 1.25;
## - Filter, Solid Rock and Prism Armor: super effective moves on the
##   holder × 0.75, unless the move's user breaks the mold (Prism Armor
##   too, as the reference's).
extends WgAbilityEffect

const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")

## Those that soften a super effective blow on the holder.
const SOFTENING: Array[StringName] = [&"filter", &"solid_rock", &"prism_armor"]


func mod3_multiplier(
	user: WgBattler, target: WgBattler, move: WgMove, effectiveness: float
) -> float:
	if name in SOFTENING:
		var softened := (
			target == holder
			and effectiveness >= 2.0
			and not _BattleAbilities.breaks_the_mold(current_battle, user, holder)
		)
		return 0.75 if softened else 1.0
	if user != holder:
		return 1.0
	var factor := 1.0
	match name:
		&"strong_jaw":
			factor = 1.5 if move.has_flag(&"bite") else 1.0
		&"tinted_lens":
			factor = 2.0 if effectiveness > 0.0 and effectiveness < 1.0 else 1.0
		&"mega_launcher":
			factor = 1.5 if move.has_flag(&"pulse") else 1.0
		&"neuroforce":
			factor = 1.25 if effectiveness >= 2.0 else 1.0
	return factor
