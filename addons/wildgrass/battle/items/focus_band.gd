## Focus Band (held items, batch 4), as the reference's: a move's blow
## that would knock its holder out leaves it 1 HP one time in ten,
## whatever its HP; silently, and the band is kept. Not on what is not a
## move's blow (poison, weather, recoil); not when Sturdy, Endure or a
## Focus Sash already held the blow back.
extends WgItemEffect

const _BattleFormulas := preload("res://addons/wildgrass/battle/battle_formulas.gd")

## The chance it holds, in percent.
const CHANCE := 10.0


func damage_from_move(
	battle: WgBattle,
	target: WgBattler,
	amount: int,
	user: WgBattler,
	move: WgMove,
	_said: Array[WgBattleEvent]
) -> int:
	if target != holder or user == null or move == null or amount < target.hp:
		return amount
	if not _BattleFormulas.chance(battle, CHANCE):
		return amount
	return target.hp - 1
