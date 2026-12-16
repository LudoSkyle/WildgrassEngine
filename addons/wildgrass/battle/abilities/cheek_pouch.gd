## Cheek Pouch (design 39, batch 4): once its holder has eaten a berry
## (`eat()` of `battle_items.gd`: held, or through Pluck; not the bag's),
## its banner, then 1/3 of its max HP back, "{pokemon} had its HP
## restored." (19:387); at full HP, "{pokemon}'s HP is full!" (19:896).
## Under Heal Block, nothing, as the reference's. After the berry's own
## effect and once through Pluck, as the main games; the reference's
## heals before Persim Berry's cure, and twice through Pluck.
extends WgAbilityEffect

const _BattleHealth := preload("res://addons/wildgrass/battle/battle_health.gd")


func on_berry_eaten(battle: WgBattle, _eater: WgBattler, _berry: WgItem) -> void:
	if _BattleHealth.blocked(holder):
		return
	show_banner(battle)
	if not _BattleHealth.can_heal(battle, holder):
		battle.say("wg.battle.hp_full", {"pokemon": holder.name()}, holder)
	else:
		@warning_ignore("integer_division")
		_BattleHealth.heal(battle, holder, holder.max_hp / 3)
