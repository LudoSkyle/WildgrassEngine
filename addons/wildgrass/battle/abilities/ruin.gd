## Tablets, Sword, Vessel and Beads of Ruin: as its holder comes in, its
## banner and its words (66:1650 to 1662). While one stands on the field, its
## stat of every other Pokémon there, ally or foe, is × 0.75 in a move's
## damage (`factor()`, asked by `battle_formulas.gd`), but of those with the
## same ability; several do not add up. Strength Sap's heal and the damage of
## a confusion are left alone, as the main games.
##
## Why: Better than the reference: a Pokémon coming in after the holder is
## weakened too; the reference weakens those there as the holder comes in.
extends WgAbilityEffect

## The ability weakening each stat.
const BY_STAT: Dictionary[StringName, StringName] = {
	&"attack": &"tablets_of_ruin",
	&"defense": &"sword_of_ruin",
	&"special_attack": &"vessel_of_ruin",
	&"special_defense": &"beads_of_ruin",
}
const FACTOR := 0.75


## What `battler`'s `stat` is multiplied by in a move's damage.
static func factor(battle: WgBattle, battler: WgBattler, stat: StringName) -> float:
	var ability: StringName = BY_STAT.get(stat, &"")
	if ability.is_empty() or battler.ability == ability:
		return 1.0
	for other in battle.fighting():
		if other.ability == ability:
			return FACTOR
	return 1.0


func on_switch_event(battle: WgBattle, _who: WgBattler, with: WgBattler) -> void:
	if with != holder:
		return
	show_banner(battle)
	battle.say("wg.battle." + name, {"pokemon": holder.name()}, holder)
