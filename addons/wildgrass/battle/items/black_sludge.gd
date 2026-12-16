## Black Sludge (design 39, batch 4), as the reference's: at each end of
## turn, a Poison-type holder not at full HP gets back 1/16 of its max HP
## (at least 1): its banner, then "{pokemon} had its HP restored."
## (19:387); under Heal Block, nothing. Any other holder loses 1/8 of its
## max HP (at least 1), "{pokemon} is hurt by its {item}!" (19:1044) before
## it may faint, no banner; not with Magic Guard.
extends WgItemEffect

const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")
const _BattleHealth := preload("res://addons/wildgrass/battle/battle_health.gd")
const _Items := preload("res://addons/wildgrass/battle/battle_items.gd")


func on_end_turn_event(battle: WgBattle) -> void:
	if holder.has_type(&"poison"):
		if _BattleHealth.can_heal(battle, holder):
			show_banner(battle)
			@warning_ignore("integer_division")
			_BattleHealth.heal(battle, holder, holder.max_hp / 16)
		return
	if not _BattleAbilities.hurt_indirectly(holder):
		return
	var said: Array[WgBattleEvent] = [
		WgBattleEvent.message(
			holder.key("wg.battle.hurt_by_item"),
			{"pokemon": holder.name(), "item": _Items.item_name(battle, name)},
			holder
		)
	]
	@warning_ignore("integer_division")
	battle.hurt(holder, maxi(holder.max_hp / 8, 1), &"", said)
