## Its holder endures until the end of the turn (feature 33, step 5c): a
## move's damage that would knock it out leaves it 1 HP, "{pokemon}
## endured the hit!". The end of turn's damage still knocks it out.
extends WgBattleEffect


func _init() -> void:
	name = &"endure"
	counter = 1


func damage_from_move(
	_battle: WgBattle,
	target: WgBattler,
	amount: int,
	_user: WgBattler,
	_move: WgMove,
	said: Array[WgBattleEvent]
) -> int:
	if target != holder or amount < target.hp:
		return amount
	said.append(
		WgBattleEvent.message(target.key("wg.battle.endured"), {"pokemon": target.name()}, target)
	)
	return target.hp - 1
