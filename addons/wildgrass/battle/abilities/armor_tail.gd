## Armor Tail, Queenly Majesty and Dazzling, as the reference's Armor Tail:
## a foe's move of priority 1 or more (as its user's effects make it) aimed
## at its holder or at an ally of it does nothing at all, unless its user
## breaks the mold: its banner, then "{pokemon} cannot use {move}!"
## (19:911). A move Protect would not stop (Spikes) goes on, but Perish Song.
extends WgAbilityEffect

const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")
const _BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")


func on_move_prevention_foe(
	battle: WgBattle, user: WgBattler, targets: Array[WgBattler], move: WgMove
) -> StringName:
	if not move.has_flag(&"protectable") and move.id != &"perish_song":
		return &""
	if not targets.any(func(target: WgBattler) -> bool: return target.side == holder.side):
		return &""
	if _BattleField.priority_of(battle, user, move) < 1:
		return &""
	if _BattleAbilities.breaks_the_mold(battle, user, holder):
		return &""
	show_banner(battle)
	battle.say("wg.battle.cannot_use", {"pokemon": user.name(), "move": move.name}, user)
	return PREVENT
