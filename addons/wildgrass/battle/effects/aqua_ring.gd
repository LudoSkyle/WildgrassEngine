## Aqua Ring (design 39): at each end of turn, its holder gets back 1/16 of
## its max HP (at least 1: `heal()`, × 1.3 with a Big Root it can use), "Aqua Ring
## restored {pokemon}'s HP!"; nothing at full HP, Heal Block's words under
## it, as the reference's. Passed by Baton Pass; gone when its holder
## leaves.
extends WgBattleEffect

const _BattleHealth := preload("res://addons/wildgrass/battle/battle_health.gd")

## The part of its holder's max HP given back each turn.
const PART := 16
## A Big Root's increase, in hundredths.
const BIG_ROOT_PERCENT := 30

## Its words as it gives HP back (Ingrain has its own).
var said := "wg.battle.aqua_ring.restored"


func _init() -> void:
	name = &"aqua_ring"


## Passed by Baton Pass, as the reference's.
func on_baton_pass(_battle: WgBattle, _to: WgBattler) -> WgBattleEffect:
	return (get_script() as GDScript).new() as WgBattleEffect


func on_end_turn_event(battle: WgBattle) -> void:
	if not holder.is_alive() or holder.hp == holder.max_hp:
		return
	@warning_ignore("integer_division")
	var amount := holder.max_hp / PART
	if holder.active_item(battle) == &"big_root":
		@warning_ignore("integer_division")
		amount += amount * BIG_ROOT_PERCENT / 100
	_BattleHealth.heal(battle, holder, amount, said)
