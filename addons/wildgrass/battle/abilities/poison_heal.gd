## Poison Heal (design 41, batch 39), as the reference's: poisoned, badly
## too, its holder loses no HP at the end of a turn; it gets back an eighth
## of its HP (the config's `poison_fraction`), its banner shown, unless it
## can't heal (full HP, Heal Block), unsaid. Asked by the poison's effects
## (`soothes()`), after Magic Guard; a bad poison's count still grows.
extends WgAbilityEffect

const _BattleHealth := preload("res://addons/wildgrass/battle/battle_health.gd")
const _BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")


## True if `battler`'s Poison Heal takes the place of its poison's
## damage, the HP given back.
static func soothes(battle: WgBattle, battler: WgBattler) -> bool:
	if battler.ability != &"poison_heal":
		return false
	if not _BattleHealth.can_heal(battle, battler):
		return true
	var effect := _BattleField.ability_of(battle, battler)
	if effect != null:
		effect.show_banner(battle)
	@warning_ignore("integer_division")
	_BattleHealth.heal(battle, battler, battler.max_hp / battle.config.poison_fraction)
	return true
