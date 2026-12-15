## Leftovers (feature 33, step 6), as the reference's: at each end of turn,
## a holder not at full HP gets back 1/16 of its max HP (at least 1),
## "{pokemon} restored its health using its {item}!". No banner, never
## used up. Under Heal Block, nothing, as the reference's.
extends WgItemEffect

const _BattleHealth := preload("res://addons/wildgrass/battle/battle_health.gd")
const _Items := preload("res://addons/wildgrass/battle/battle_items.gd")


func on_end_turn_event(battle: WgBattle) -> void:
	var battler := holder
	if battler == null or not battler.on_field() or not battler.is_alive():
		return
	if not _BattleHealth.can_heal(battle, battler):
		return
	@warning_ignore("integer_division")
	if _BattleHealth.heal(battle, battler, battler.max_hp / 16, "") > 0:
		battle.say(
			"wg.battle.restored_with_item",
			{"pokemon": battler.name(), "item": _Items.item_name(battle, name)},
			battler
		)
