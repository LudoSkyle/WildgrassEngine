## A battle's holders of effects (feature 33): every effect asked, in the
## reference's order, their counters at the end of turn, the battlers'
## abilities and items as effects (step 6), a battler entering the field.
## Each takes the battle.
extends RefCounted

const _BattleFormulas := preload("res://addons/wildgrass/battle/battle_formulas.gd")


## Every effect on `battlers` (each once), in the reference's order: the battlers by
## their raw speed (`by_speed()`, a tie drawn), their own effects, then their statuses;
## their sides'; the weather, the terrain, the field's; then their
## abilities, then their items.
static func each_effects(battle: WgBattle, battlers: Array[WgBattler]) -> Array[WgBattleEffect]:
	var once: Array[WgBattler] = []
	for battler in battlers:
		if not battler in once:
			once.append(battler)
	var ordered := by_speed(battle, once)
	var found: Array[WgBattleEffect] = []
	for battler in ordered:
		for effect in battler.effects:
			if not effect.is_dead():
				found.append(effect)
	for battler in ordered:
		if battler.status_effect != null and not battler.status_effect.is_dead():
			found.append(battler.status_effect)
	for side in 2:
		if ordered.any(func(battler: WgBattler) -> bool: return battler.side == side):
			for effect: WgBattleEffect in battle.side_effects[side]:
				if not effect.is_dead():
					found.append(effect)
	for effect: WgBattleEffect in [battle.weather, battle.terrain]:
		if effect != null and not effect.is_dead():
			found.append(effect)
	for effect in battle.field_effects:
		if not effect.is_dead():
			found.append(effect)
	for battler in ordered:
		var own := ability_of(battle, battler)
		if own != null:
			found.append(own)
	for battler in ordered:
		var own := item_of(battle, battler)
		if own != null:
			found.append(own)
	return found


## `battlers` by their raw speed, fastest first; a tie drawn (`ordered()`).
static func by_speed(battle: WgBattle, battlers: Array[WgBattler]) -> Array[WgBattler]:
	var speeds: Array[int] = []
	for battler in battlers:
		speeds.append(battler.basis(&"speed"))
	return ordered(battle, battlers, speeds)


## `battlers` by `speeds` (one each), fastest first. A tie is drawn on the
## battle's generic draw, as the actions' and the main games'; with no tie,
## nothing is drawn.
static func ordered(
	battle: WgBattle, battlers: Array[WgBattler], speeds: Array[int]
) -> Array[WgBattler]:
	var ties: Array[float] = []
	var seen: Dictionary[int, bool] = {}
	for speed in speeds:
		if seen.has(speed):
			for _battler in battlers:
				ties.append(battle.random.randf())
			break
		seen[speed] = true
	var indexes := range(battlers.size())
	indexes.sort_custom(
		func(a: int, b: int) -> bool:
			if speeds[a] != speeds[b]:
				return speeds[a] > speeds[b]
			return ties[a] < ties[b]
	)
	var found: Array[WgBattler] = []
	for index: int in indexes:
		found.append(battlers[index])
	return found


## The effect of `battler`'s ability, made when first asked and again when
## the ability changed; null if it has none or the engine has no effect for
## it (it does nothing, as the reference's).
static func ability_of(battle: WgBattle, battler: WgBattler) -> WgAbilityEffect:
	if battler.ability_effect == null or battler.ability_effect.name != battler.ability:
		battler.ability_effect = (
			_made(battle, &"ability", battler.ability, battler) as WgAbilityEffect
		)
	return battler.ability_effect


## The effect of `battler`'s held item, as `ability_of()`.
static func item_of(battle: WgBattle, battler: WgBattler) -> WgItemEffect:
	if battler.item_effect == null or battler.item_effect.name != battler.held_item:
		battler.item_effect = _made(battle, &"item", battler.held_item, battler) as WgItemEffect
	return battler.item_effect


static func _made(
	battle: WgBattle, kind: StringName, symbol: StringName, battler: WgBattler
) -> WgBattleEffect:
	if symbol.is_empty() or battle.procedures == null:
		return null
	var script := battle.procedures.effect_script(kind, symbol)
	if script == null:
		return null
	var made: WgBattleEffect = script.new()
	made.name = symbol
	made.holder = battler
	return made


## The battle starts: each battler on the field enters, fastest first by
## its speed in battle (a tie drawn).
static func start(battle: WgBattle) -> void:
	var order := battle.fighting()
	var speeds: Array[int] = []
	for battler in order:
		speeds.append(_BattleFormulas.stat_of(battle, battler, &"speed"))
	for battler in ordered(battle, order, speeds):
		enter(battle, battler, battler)


## `with` comes onto the field in place of `who` (the same at the start):
## the `on_switch_event` of both's effects, but a fainted `with`'s ability
## and item.
static func enter(battle: WgBattle, who: WgBattler, with: WgBattler) -> void:
	var both: Array[WgBattler] = [with]
	if who != null and who != with:
		both.push_front(who)
	for effect in each_effects(battle, both):
		if battle.is_over():
			return
		if not with.is_alive() and (effect == with.ability_effect or effect == with.item_effect):
			continue
		effect.on_switch_event(battle, who, with)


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
