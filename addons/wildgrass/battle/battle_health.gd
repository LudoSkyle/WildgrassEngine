## A battle's HP given back (feature 33): healing, draining, recoil. Each
## takes the battle; `WgBattle.hurt()` takes HP. `can_heal()` is the one gate
## of every heal in battle (design 39): moves, held items, abilities,
## terrain, drains.
extends RefCounted

const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")
const _BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")


## Whether `battler` may get HP back: not at full HP, nor under Heal Block
## unless not `blockable` (the bag's items, Regenerator), as the
## reference's. A heal the reference keeps silent asks it first.
static func can_heal(_battle: WgBattle, battler: WgBattler, blockable := true) -> bool:
	return not (blockable and blocked(battler)) and battler.hp < battler.max_hp


## Whether Heal Block keeps `battler` from healing.
static func blocked(battler: WgBattler) -> bool:
	return battler.effect(&"heal_block") != null


## `battler` gets back `amount` HP (at least 1, up to its most; a fainted
## one too, revived), then `said` about it (none if ""). The HP given; 0 if
## full, or under Heal Block unless not `blockable`: "{pokemon} was
## prevented from healing due to Heal Block!" (19:890), full or not.
static func heal(
	battle: WgBattle,
	battler: WgBattler,
	amount: int,
	said := "wg.battle.hp_restored",
	blockable := true
) -> int:
	if not can_heal(battle, battler, blockable):
		if blockable and blocked(battler):
			battle.say("wg.battle.heal_prevented", {"pokemon": battler.name()}, battler)
		return 0
	var event := WgBattleEvent.of(&"hp", battler)
	event.from = battler.hp
	battler.hp = mini(battler.hp + maxi(amount, 1), battler.max_hp)
	event.to = battler.hp
	battle.events.append(event)
	if not said.is_empty():
		battle.say(said, {"pokemon": battler.name()}, battler)
	return event.to - event.from


## `user` gets back `dealt` / `factor` HP of the damage its `move` gave
## `target`, times the effects' of both (`on_pre_drain`: Big Root, nothing
## drawn), at least 1, then "{target} had its energy drained!"; nothing
## when full or under Heal Block, as the reference's. The HP given.
static func drain(
	battle: WgBattle,
	user: WgBattler,
	target: WgBattler,
	dealt: int,
	factor: float,
	move: WgMove = null
) -> int:
	if dealt <= 0 or not user.is_alive() or not can_heal(battle, user):
		return 0
	var multiplier := 1.0
	for effect in _BattleField.each_effects(battle, [user, target], false):
		multiplier *= effect.on_pre_drain(battle, user, target, move)
	var given := heal(battle, user, maxi(floori(dealt * multiplier / factor), 1), "")
	battle.say("wg.battle.drained", {"pokemon": target.name()}, target)
	return given


## `user` loses `amount` / `factor` HP, at least 1, "{pokemon} is damaged
## by the recoil!" before it may faint; nothing with Magic Guard. The HP
## lost.
static func recoil(battle: WgBattle, user: WgBattler, amount: int, factor: float) -> int:
	if not _BattleAbilities.hurt_indirectly(user):
		return 0
	var said: Array[WgBattleEvent] = [
		WgBattleEvent.message(user.key("wg.battle.recoil"), {"pokemon": user.name()}, user)
	]
	return battle.hurt(user, maxi(floori(amount / factor), 1), &"", said)
