## Power of Alchemy, Receiver (design 41, batch 22), as the reference's:
## an ally fainting on the field gives the holder its ability, if it can
## (`can_change()` of `battle_abilities.gd`) and the battle goes on: "{pokemon}'s
## {ability} was taken over!" (59:1902), the holder named, the ally's
## ability said. Asked as its allies faint (`_faint()` of `WgBattle`),
## before their effects go.
extends WgAbilityEffect

const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")


func on_battler_fainted(battle: WgBattle, fainted: WgBattler) -> void:
	# Itself: its ability is not to be taken (`UNRECEIVABLE`).
	if fainted.side != holder.side:
		return
	if not _BattleAbilities.can_change(holder, fainted) or not battle.goes_on():
		return
	var ability := fainted.ability
	_BattleAbilities.give_ability(
		battle,
		holder,
		ability,
		"wg.battle.taken_over",
		{"pokemon": holder.name(), "ability": _BattleAbilities.ability_name(battle, ability)}
	)
