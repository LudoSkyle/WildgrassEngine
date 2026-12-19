## `shell_trap` (design 41, batch 16), as the reference's: at the start of
## the turn, "{pokemon} set a shell trap!" (59:1884); a foe's physical move
## hitting its user sets it off, played next (`effects/shell_trap.gd`).
## Not set off, "{pokemon}'s shell trap didn't work!" (59:1888), with no
## "used".
extends "res://addons/wildgrass/battle/procedures/prepared.gd"

const _ShellTrap := preload("res://addons/wildgrass/battle/effects/shell_trap.gd")


func mark(_move: WgMove) -> WgBattleEffect:
	return _ShellTrap.new()


func said() -> String:
	return "wg.battle.shell_trap.set"


func say_used(battle: WgBattle, user: WgBattler, move: WgMove) -> void:
	if _sprung(user):
		super(battle, user, move)


func proceed(battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]) -> bool:
	if not _sprung(user):
		battle.say("wg.battle.shell_trap.failed", {"pokemon": user.name()}, user)
		return false
	return super(battle, user, move, targets)


func focused(_battle: WgBattle, _user: WgBattler) -> bool:
	return true


static func _sprung(user: WgBattler) -> bool:
	var trap := user.effect(&"shell_trap") as _ShellTrap
	return trap != null and trap.sprung
