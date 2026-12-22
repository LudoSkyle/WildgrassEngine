## `expanding_force`: `basic`; from a user a Psychic Terrain reaches, 1.5
## times its power, on every foe next to it: played as a copy of the move
## aimed at them all, each reached, protected and hit on its own.
extends "res://addons/wildgrass/battle/procedures/basic.gd"

## The target kind it takes on the terrain.
const WIDE := &"adjacent_all_foe"


func played_move(battle: WgBattle, user: WgBattler, move: WgMove) -> WgMove:
	if not _boosted(battle, user):
		return super(battle, user, move)
	var played := move.duplicate() as WgMove
	played.target = WIDE
	return played


func proceed(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	if move.target == WIDE:
		targets = battle._targets(user, move, 1 - user.side, 0)
		battle._spread = targets.size() > 1
	return super(battle, user, move, targets)


func power_of(battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove) -> int:
	var power := super(battle, user, target, move)
	return floori(power * 1.5) if _boosted(battle, user) else power


static func _boosted(battle: WgBattle, user: WgBattler) -> bool:
	return (
		battle.terrain != null
		and battle.terrain.name == &"psychic_terrain"
		and _BattleField.on_terrain(battle, user)
	)
