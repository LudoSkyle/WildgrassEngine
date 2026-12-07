## A battle's holders of effects (feature 33): every effect asked, in the
## reference's order, and their counters at the end of turn. Each takes the
## battle.
extends RefCounted


## Every effect on `battlers`, in the reference's order: theirs, then their
## statuses, their sides', the weather, the terrain, the field's.
static func each_effects(battle: WgBattle, battlers: Array[WgBattler]) -> Array[WgBattleEffect]:
	var found: Array[WgBattleEffect] = []
	for battler in battlers:
		for effect in battler.effects:
			if not effect.is_dead():
				found.append(effect)
	for battler in battlers:
		if battler.status_effect != null and not battler.status_effect.is_dead():
			found.append(battler.status_effect)
	for side in 2:
		if battlers.any(func(battler: WgBattler) -> bool: return battler.side == side):
			for effect: WgBattleEffect in battle.side_effects[side]:
				if not effect.is_dead():
					found.append(effect)
	for effect: WgBattleEffect in [battle.weather, battle.terrain]:
		if effect != null and not effect.is_dead():
			found.append(effect)
	for effect in battle.field_effects:
		if not effect.is_dead():
			found.append(effect)
	return found


## Every counter goes down, as the reference's: the field's, the sides',
## then the battlers'. An effect ended says so (`on_delete`) and is gone.
static func count_down(battle: WgBattle) -> void:
	battle.field_effects = _counted(battle, battle.field_effects)
	for side in 2:
		battle.side_effects[side] = _counted(battle, battle.side_effects[side])
	for side in 2:
		for battler: WgBattler in battle.sides[side]:
			battler.effects = _counted(battle, battler.effects)


static func _counted(battle: WgBattle, effects: Array) -> Array[WgBattleEffect]:
	var kept: Array[WgBattleEffect] = []
	for effect: WgBattleEffect in effects:
		effect.count_down()
		if effect.is_dead():
			effect.on_delete(battle)
		else:
			kept.append(effect)
	return kept
