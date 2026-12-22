## A fainted Pokémon back in the battle (specs MOV-445, BTL-310): who can
## be, the player asked whom (`needs()`' `revive`), back on its place if it
## stayed empty. Each takes the battle.
extends RefCounted

const _BattleHealth := preload("res://addons/wildgrass/battle/battle_health.gd")
const _BattleTrainer := preload("res://addons/wildgrass/battle/battle_trainer.gd")


## Those of `battler`'s trainer fainted, not eggs, in party order. In the
## Nuzlocke mode the player's are not revived: none, as with an item.
static func fainted(battle: WgBattle, battler: WgBattler) -> Array[WgBattler]:
	var found: Array[WgBattler] = []
	if battle.setup.nuzlocke and _BattleTrainer.is_player_s(battler):
		return found
	for other: WgBattler in battle.sides[battler.side]:
		if (
			other.trainer_index == battler.trainer_index
			and not other.is_alive()
			and not other.pokemon.is_egg()
		):
			found.append(other)
	return found


## One fainted of `user`'s trainer revived: the player's asked for once the
## action is over (`switch_as_asked()` of `battle_turn_end.gd`); another's,
## the first of the highest level, at once.
static func ask(battle: WgBattle, user: WgBattler) -> void:
	if _BattleTrainer.is_player_s(user):
		battle.switch_requests.append({"who": user, "revive": true})
		return
	var best: WgBattler = null
	for battler in fainted(battle, user):
		if best == null or battler.level > best.level:
			best = battler
	if best != null:
		_revive(battle, best)


## The turn waits for the player to choose whom `user` revives; false with
## none fainted.
static func wait(battle: WgBattle, user: WgBattler) -> bool:
	if fainted(battle, user).is_empty():
		return false
	battle._leaving = user
	battle.reviving = true
	return true


## The player revives its Pokémon `index`: the turn goes on. Nothing done
## for one that is not fainted.
static func answer(battle: WgBattle, index: int) -> Array[WgBattleEvent]:
	for battler in fainted(battle, battle._leaving):
		if battler.party_index == index:
			battle.reviving = false
			battle._leaving = null
			_revive(battle, battler)
			battle._go_on()
			return battle._take_events()
	return []


## `battler` back on the place that stayed empty since it fainted.
static func back(battle: WgBattle, battler: WgBattler) -> void:
	var event := WgBattleEvent.of(&"send_out", battler)
	event.values = {"position": battler.position, "hp": battler.hp}
	battle.events.append(event)


## Half its max HP back, "{pokemon} was revived and is ready to fight
## again!"; on its place, its action of this turn lost.
static func _revive(battle: WgBattle, battler: WgBattler) -> void:
	@warning_ignore("integer_division")
	_BattleHealth.heal(battle, battler, battler.max_hp / 2, "wg.battle.revived", false)
	if not battler.on_field():
		return
	back(battle, battler)
	battle._rest.assign(
		battle._rest.filter(func(action: Dictionary) -> bool: return action["battler"] != battler)
	)
