## A battle's HP given back (feature 33): healing, draining, recoil. Each
## takes the battle; `WgBattle.hurt()` takes HP. `can_heal()` is the one gate
## of every heal in battle (design 39): moves, held items, abilities,
## terrain, drains.
extends RefCounted

const _BattleAbilities := preload("res://addons/wildgrass/battle/battle_abilities.gd")
const _BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const _BattleGrowth := preload("res://addons/wildgrass/battle/battle_growth.gd")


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


## `battler` gets back `amount` HP as `heal()`, but at full HP (not under
## Heal Block) "{pokemon}'s HP is full!" (19:896), as the reference's heal
## not asked first (Wish, Healing Wish, Purify, Swallow). The HP given.
static func heal_or_say_full(
	battle: WgBattle, battler: WgBattler, amount: int, said := "wg.battle.hp_restored"
) -> int:
	if not blocked(battler) and not can_heal(battle, battler):
		battle.say("wg.battle.hp_full", {"pokemon": battler.name()}, battler)
		return 0
	return heal(battle, battler, amount, said)


## `user` gets back `dealt` / `factor` HP of the damage its `move` gave
## `target`, times the effects' of both (`on_pre_drain`: Big Root, nothing
## drawn), at least 1, then "{target} had its energy drained!"; nothing
## when full or under Heal Block, as the reference's. Before that, both's
## effects may keep the heal off (`on_drain_prevention`: Liquid Ooze),
## full or not. The HP given.
static func drain(
	battle: WgBattle,
	user: WgBattler,
	target: WgBattler,
	dealt: int,
	factor: float,
	move: WgMove = null
) -> int:
	if dealt <= 0 or not user.is_alive():
		return 0
	var effects := _BattleField.each_effects(battle, [user, target], false)
	var multiplier := 1.0
	for effect in effects:
		multiplier *= effect.on_pre_drain(battle, user, target, move)
	var amount := maxi(floori(dealt * multiplier / factor), 1)
	for effect in effects:
		if effect.on_drain_prevention(battle, user, target, amount) == WgBattleEffect.PREVENT:
			return 0
	if not can_heal(battle, user):
		return 0
	var given := heal(battle, user, amount, "")
	battle.say("wg.battle.drained", {"pokemon": target.name()}, target)
	return given


## `user` loses `amount` / `factor` HP, at least 1, "{pokemon} is damaged
## by the recoil!" before it may faint; nothing with Magic Guard or Rock
## Head. The HP lost, counted for its evolution (`battle_growth.gd`).
static func recoil(battle: WgBattle, user: WgBattler, amount: int, factor: float) -> int:
	# Rock Head (design 41, batch 37): no recoil, Struggle's apart.
	if not _BattleAbilities.hurt_indirectly(user) or user.ability == &"rock_head":
		return 0
	var said: Array[WgBattleEvent] = [
		WgBattleEvent.message(user.key("wg.battle.recoil"), {"pokemon": user.name()}, user)
	]
	var lost := battle.hurt(user, maxi(floori(amount / factor), 1), &"", said)
	_BattleGrowth.recoiled(user, lost)
	return lost
