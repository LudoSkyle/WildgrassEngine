## The terrain of a battle (feature 33, steps 5e and 6b): electric,
## grassy, misty or psychic, for the `battle` config's `terrain_turns`
## (with a Terrain Extender, `terrain_extender_turns`), counting the turn
## it starts; on its last, it ends with its words, as the reference's.
## On the battlers it reaches (`battle_field.gd`'s `on_terrain()`):
## - electric: their Electric moves × `terrain_boost`; they don't fall
##   asleep;
## - grassy: their Grass moves × `terrain_boost`; 1/16 of their max HP
##   back at each end of turn but its last; their Grassy Glide's
##   priority + 1; Earthquake, Bulldoze and
##   Magnitude halved against them (the reference never halves them);
## - misty: no status nor confusion for them; Dragon moves halved against
##   them;
## - psychic: their Psychic moves × `terrain_boost`; no foe's priority
##   move hits them (an ally's does, as the main games).
extends WgBattleEffect

const _BattleAnimate := preload("res://addons/wildgrass/battle/battle_animate.gd")
const _BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const _BattleHealth := preload("res://addons/wildgrass/battle/battle_health.gd")

## Its words as it starts; as it ends, `.ended`.
const STARTED: Dictionary[StringName, String] = {
	&"electric_terrain": "wg.battle.electric_terrain",
	&"grassy_terrain": "wg.battle.grassy_terrain",
	&"misty_terrain": "wg.battle.misty_terrain",
	&"psychic_terrain": "wg.battle.psychic_terrain",
}
## The type each terrain strengthens, for a user it reaches.
const BOOSTED: Dictionary[StringName, StringName] = {
	&"electric_terrain": &"electric",
	&"grassy_terrain": &"grass",
	&"psychic_terrain": &"psychic",
}
## The moves a grassy terrain halves against a battler it reaches.
const GRASSY_HALVED: Array[StringName] = [&"earthquake", &"bulldoze", &"magnitude"]
## What a battler it reaches says, kept from a status or a move.
const PROTECTED: Dictionary[StringName, String] = {
	&"electric_terrain": "wg.battle.electric_terrain.protected",
	&"misty_terrain": "wg.battle.mist.protected",
	&"psychic_terrain": "wg.battle.psychic_terrain.protected",
}

## Turns left, this one counted.
var turns := 0


## `battle`: the one it is on, for its numbers and its field (Gravity).
func _init(terrain: StringName, terrain_turns: int, battle: WgBattle = null) -> void:
	name = terrain
	turns = terrain_turns
	current_battle = battle


## `terrain` starts in place of the terrain on, for the `battle` config's
## `terrain_turns` (`terrain_extender_turns` when `user` holds a Terrain
## Extender), the one before ending first with its words, then its own
## words (Electric Terrain, Electric Surge…), or `words`, a line about
## `user`, in their place (Hadron Engine). False, with nothing done, if
## it is already on.
static func start(battle: WgBattle, terrain: StringName, user: WgBattler, words := "") -> bool:
	if not appliable(battle, terrain):
		return false
	var turns_on := (
		battle.config.terrain_extender_turns
		if user != null and user.active_item(battle) == &"terrain_extender"
		else battle.config.terrain_turns
	)
	var last := &""
	if battle.terrain != null:
		last = battle.terrain.name
		_close(battle, battle.terrain)
	battle.terrain = new(terrain, turns_on, battle)
	_BattleAnimate.play(battle, null, &"terrains", terrain)
	if words.is_empty():
		battle.say(STARTED[terrain])
	else:
		battle.say(words, {"pokemon": user.name()}, user)
	_BattleField.tell_terrain(battle, terrain, last)
	return true


## True if `terrain` can start: a terrain, and not the one on.
static func appliable(battle: WgBattle, terrain: StringName) -> bool:
	return STARTED.has(terrain) and (battle.terrain == null or battle.terrain.name != terrain)


func mod1_multiplier(user: WgBattler, target: WgBattler, move: WgMove, _critical: bool) -> float:
	var battle := current_battle
	if move.type == BOOSTED.get(name, &"") and _BattleField.on_terrain(battle, user):
		return battle.config.terrain_boost if battle != null else 1.3
	if (
		(name == &"misty_terrain" and move.type == &"dragon")
		or (name == &"grassy_terrain" and move.id in GRASSY_HALVED)
	):
		return 0.5 if _BattleField.on_terrain(battle, target) else 1.0
	return 1.0


func move_priority(user: WgBattler, move: WgMove, priority: int) -> int:
	if (
		name == &"grassy_terrain"
		and move.effect == &"grassy_glide"
		and _BattleField.on_terrain(current_battle, user)
	):
		return priority + 1
	return priority


func on_status_prevention(
	battle: WgBattle, target: WgBattler, status: StringName, _launcher: WgBattler, move: WgMove
) -> StringName:
	if not _BattleField.on_terrain(battle, target):
		return &""
	if (
		(name == &"electric_terrain" and status == &"sleep")
		or (name == &"misty_terrain" and status != &"flinch")
	):
		if move == null or move.category == WgMove.Category.STATUS:
			battle.say(PROTECTED[name], {"pokemon": target.name()}, target)
		return PREVENT
	return &""


func on_move_prevention_target(
	battle: WgBattle, user: WgBattler, target: WgBattler, move: WgMove
) -> bool:
	if target == user or not _BattleField.on_terrain(battle, target):
		return false
	var status := move.category == WgMove.Category.STATUS
	var kept := false
	match name:
		&"electric_terrain":
			kept = (
				status
				and (
					move.id == &"yawn"
					or move.statuses.any(
						func(given: Dictionary) -> bool: return given.get("status") == &"sleep"
					)
				)
			)
		&"misty_terrain":
			kept = status and (move.id == &"yawn" or not move.statuses.is_empty())
		&"psychic_terrain":
			kept = (
				user.side != target.side
				and _BattleField.priority_of(battle, user, move) >= 1
				and &"protectable" in move.flags
			)
	if kept:
		battle.say(PROTECTED[name], {"pokemon": target.name()}, target)
	return kept


func on_end_turn_event(battle: WgBattle) -> void:
	turns -= 1
	if turns <= 0:
		end(battle)
	elif name == &"grassy_terrain":
		for battler in _BattleField.by_speed(battle, battle.fighting()):
			if _BattleField.on_terrain(battle, battler) and _BattleHealth.can_heal(battle, battler):
				@warning_ignore("integer_division")
				_BattleHealth.heal(battle, battler, battler.max_hp / 16)


## It ends now, its words said, its turns run out; the effects on the
## field told (`tell_terrain()`).
func end(battle: WgBattle) -> void:
	_close(battle, self)
	# Its veil fades out; none in place of another (`start()`).
	_BattleAnimate.play(battle, null, &"terrains", &"none")
	_BattleField.tell_terrain(battle, &"", name)


## `terrain` ends, with its words.
static func _close(battle: WgBattle, terrain: WgBattleEffect) -> void:
	if battle.terrain == terrain:
		battle.terrain = null
	terrain.kill()
	if STARTED.has(terrain.name):
		battle.say(STARTED[terrain.name] + ".ended")
