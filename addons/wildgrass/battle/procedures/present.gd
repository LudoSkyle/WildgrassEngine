## `present` (design 41, batch 7): its power drawn once a use
## (`power_for()`: 40 at 40 %, 80 at 30 %, 120 at 10 %), else each target
## gets back a quarter of its max HP: "{pokemon}'s HP is full!" at full HP,
## Heal Block's words under it, as the reference's. The AI reads a draw of
## its own, as the reference's.
extends "res://addons/wildgrass/battle/procedures/basic.gd"

const _BattleHealth := preload("res://addons/wildgrass/battle/battle_health.gd")
## The meta a drawn copy of the move carries.
const DRAWN := &"wg_drawn"


func played_move(battle: WgBattle, _user: WgBattler, move: WgMove) -> WgMove:
	var played := move.duplicate() as WgMove
	played.power = power_for(battle.random.randi_range(1, 100))
	played.set_meta(DRAWN, true)
	return played


func power_of(battle: WgBattle, _user: WgBattler, _target: WgBattler, move: WgMove) -> int:
	return move.power if move.has_meta(DRAWN) else power_for(battle.random.randi_range(1, 100))


func deal_damage(
	battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]
) -> bool:
	if move.power == 0:
		return true
	super(battle, user, move, targets)
	return false


func deal_effect(
	battle: WgBattle, _user: WgBattler, _move: WgMove, targets: Array[WgBattler]
) -> bool:
	for target in targets:
		if not _BattleHealth.blocked(target) and not _BattleHealth.can_heal(battle, target):
			battle.say("wg.battle.hp_full", {"pokemon": target.name()}, target)
		else:
			@warning_ignore("integer_division")
			_BattleHealth.heal(battle, target, target.max_hp / 4)
	return true


## Its power on a draw `roll` of 1 to 100: 0 heals.
static func power_for(roll: int) -> int:
	if roll <= 40:
		return 40
	if roll <= 70:
		return 80
	if roll <= 80:
		return 120
	return 0
