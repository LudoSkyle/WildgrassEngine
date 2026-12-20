## Shadow Tag (design 41, batch 41): a foe can neither switch out nor run
## away while the holder is on the field and standing, as Arena Trap
## (`arena_trap.gd`): its banner, then, switching, "{pokemon}'s {ability}
## prevents switching!" naming the holder (19:881), as the reference's;
## running, "{pokemon} can't escape!" (19:878), Arena Trap's words. Not a
## foe holding Shadow Tag too, nor a Ghost (`held()` of
## `battle_choosing.gd`), as the reference's. Magnet Pull (design 41,
## batch 36) is its row: only a Steel foe, as the reference's.
extends WgAbilityEffect

const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")


func escape_refusal(battle: WgBattle, battler: WgBattler, running: bool) -> bool:
	if battler.side == holder.side or not holder.on_field() or not holder.is_alive():
		return false
	if not _holds(battler):
		return false
	show_banner(battle)
	if running:
		battle.say("wg.battle.cant_escape", {"pokemon": battler.name()}, battler)
	else:
		var values := {
			"pokemon": holder.name(), "ability": _BattleAbilities.ability_name(battle, name)
		}
		battle.say("wg.battle.shadow_tag", values, holder)
	return true


## True if its kind holds `battler`: a Steel one (Magnet Pull), else one
## not holding Shadow Tag too.
func _holds(battler: WgBattler) -> bool:
	if name == &"magnet_pull":
		return battler.has_type(&"steel")
	return battler.ability != name
