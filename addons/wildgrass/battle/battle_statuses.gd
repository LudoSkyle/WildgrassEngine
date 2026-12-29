## A battle's statuses and stages (feature 33): a status, confusion or a
## flinch given, unless something keeps it out; a stat's stage changed;
## each side's effects (Mist…). Each takes the battle; `WgBattle.cure()`
## ends a status.
extends RefCounted

const _BattleAnimate := preload("res://addons/wildgrass/battle/battle_animate.gd")
const _BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const _BattleForms := preload("res://addons/wildgrass/battle/battle_forms.gd")
const _Confusion := preload("res://addons/wildgrass/battle/effects/confusion.gd")
const _Flinch := preload("res://addons/wildgrass/battle/effects/flinch.gd")

## What keeps each status out but another one: its refusal's key, then the
## types it never reaches. A game's own: `wg.battle.cannot.<status>`, no
## type.
const _REFUSALS: Dictionary[StringName, Array] = {
	&"sleep": ["wg.battle.stays_awake", []],
	&"freeze": ["wg.battle.cannot.freeze", [&"ice"]],
	&"poison": ["wg.battle.cannot.poison", [&"poison", &"steel"]],
	&"toxic": ["wg.battle.cannot.poison", [&"poison", &"steel"]],
	&"paralysis": ["wg.battle.cannot.paralysis", [&"electric"]],
	&"burn": ["wg.battle.cannot.burn", [&"fire"]],
}


## The effect of `status` on `target`: the game's (`register_effect()`),
## else the engine's; null for a status neither knows.
static func make_status(battle: WgBattle, target: WgBattler, status: StringName) -> WgBattleEffect:
	var own := _BattleField.make_effect(battle, &"status", status, target)
	if own != null or not WgBattle.STATUS_EFFECTS.has(status):
		return own
	return WgBattle.STATUS_EFFECTS[status].new(battle, target)


## True if `status` is one the engine or the game has an effect for.
static func is_known(battle: WgBattle, status: StringName) -> bool:
	return (
		WgBattle.STATUS_EFFECTS.has(status)
		or (
			battle.procedures != null and battle.procedures.effect_script(&"status", status) != null
		)
	)


## Gives `status` to `target` (a status, `confusion` or `flinch`), unless
## something keeps it out; their words shown for a status move. True if
## given, then its effects asked (`on_post_status_change`).
static func give_status(
	battle: WgBattle,
	target: WgBattler,
	status: StringName,
	launcher: WgBattler = null,
	move: WgMove = null
) -> bool:
	if not target.is_alive():
		return false
	var told := move == null or move.category == WgMove.Category.STATUS
	for effect in battle.each_effects([target]):
		if (
			effect.on_status_prevention(battle, target, status, launcher, move)
			== WgBattleEffect.PREVENT
		):
			return false
	if status in [&"confusion", &"flinch"]:
		if not _give_effect(battle, target, status):
			return false
		_after(battle, status, target, launcher, move)
		return true
	if not is_known(battle, status):
		battle.log.warn(&"battle", "unknown status '%s', not given" % status)
		return false
	var refused := _refusal(battle, target, status, move, launcher)
	if not refused.is_empty():
		if told or status == &"sleep":
			battle.say(refused, {"pokemon": target.name()}, target)
		return false
	target.status = status
	target.status_count = (
		battle.random.randi_range(battle.config.sleep_min, battle.config.sleep_max)
		if status == &"sleep"
		else 0
	)
	# Early Bird: half as long, as the reference's (step 6e).
	if target.ability == &"early_bird":
		@warning_ignore("integer_division")
		target.status_count /= 2
	target.status_effect = make_status(battle, target, status)
	var event := WgBattleEvent.of(&"status", target)
	event.what = status
	battle.events.append(event)
	_BattleAnimate.play(battle, target, &"statuses", status)
	battle.say("wg.battle.status." + status, {"pokemon": target.name()}, target)
	_after(battle, status, target, launcher, move)
	if status == &"freeze":
		_BattleForms.frozen(battle, target)
	return true


## True if `target` could have `status` (`poison`…): alive, without one,
## not of a type it never reaches. Nothing said.
static func can_have(battle: WgBattle, target: WgBattler, status: StringName) -> bool:
	return (
		target.is_alive()
		and is_known(battle, status)
		and _refusal(battle, target, status, null).is_empty()
	)


## Changes `target`'s `stat` by `stages`, bounded to ±6, with its words:
## first turned by its effects (Contrary), then its preventions (a doll's,
## either way; Mist's, down), then what sends a drop back to its launcher
## (Mirror Armor); once changed, its effects told (Defiant).
## Not `told`, the change's own words are left out: the caller says its
## (Throat Spray). True if it changed.
static func change_stage(
	battle: WgBattle,
	target: WgBattler,
	stat: StringName,
	stages: int,
	launcher: WgBattler = null,
	move: WgMove = null,
	told := true
) -> bool:
	if stages == 0 or not target.is_alive() or not stat in WgBattler.STAGED:
		return false
	stages = _turned(battle, target, stat, stages, launcher, move)
	if _prevented(battle, target, stat, stages, launcher, move):
		return false
	if _sent_back(battle, target, stat, stages, launcher, move):
		change_stage(battle, launcher, stat, stages)
		return false
	var now: int = target.stages[stat]
	var values := {"pokemon": target.name()}
	if stages > 0 and now >= WgBattler.MOST_STAGE:
		battle.say(WgBattle.STAT_KEY + "%s.max" % stat, values, target)
		return false
	if stages < 0 and now <= -WgBattler.MOST_STAGE:
		battle.say(WgBattle.STAT_KEY + "%s.min" % stat, values, target)
		return false
	var after := clampi(now + stages, -WgBattler.MOST_STAGE, WgBattler.MOST_STAGE)
	target.stages[stat] = after
	if after > now:
		target.raised_on = battle.turn
	else:
		target.lowered_on = battle.turn
	var event := WgBattleEvent.of(&"stat", target)
	event.what = stat
	event.from = now
	event.to = after
	battle.events.append(event)
	# Once a stat changes, whatever its stages, as the reference's.
	_BattleAnimate.play(battle, target, &"stats", &"rise" if after > now else &"fall")
	if told:
		var size := mini(absi(after - now), 3) - 1
		battle.say(
			(
				WgBattle.STAT_KEY
				+ "%s.%s" % [stat, WgBattle.STAT_CHANGES[size + (0 if stages > 0 else 3)]]
			),
			values,
			target
		)
	for effect in battle.each_effects([target]):
		effect.on_stat_change_post(battle, target, stat, after - now, launcher, move)
	if after > now and not target.copying_rises:
		# Nothing drawn: a tie in speed would change the battle's draws.
		for effect in _BattleField.each_effects(battle, battle.foes_of(target), false):
			effect.on_foe_stat_rise(battle, target, stat, after - now)
	return true


## True if `target`'s `stat` would change by `stages` (`change_stage()`), or
## its launcher's, sent back: turned, not prevented, not at its bound;
## nothing said nor shown (design 41, batch 23: Acupressure's draw).
static func stage_changes(
	battle: WgBattle,
	target: WgBattler,
	stat: StringName,
	stages: int,
	launcher: WgBattler = null,
	move: WgMove = null
) -> bool:
	if stages == 0 or not target.is_alive() or not stat in WgBattler.STAGED:
		return false
	var said := battle.events.size()
	stages = _turned(battle, target, stat, stages, launcher, move)
	var kept := _prevented(battle, target, stat, stages, launcher, move)
	var back := not kept and _sent_back(battle, target, stat, stages, launcher, move)
	battle.events.resize(said)
	if back:
		return stage_changes(battle, launcher, stat, stages)
	var now: int = target.stages[stat]
	return not kept and (now < WgBattler.MOST_STAGE if stages > 0 else now > -WgBattler.MOST_STAGE)


## True if `status` would be given to `target` (`give_status()`): alive,
## no effect keeping it out, nothing refusing it; nothing said nor shown
## (design 41, batch 24: Toxic Thread).
static func status_works(
	battle: WgBattle,
	target: WgBattler,
	status: StringName,
	launcher: WgBattler = null,
	move: WgMove = null
) -> bool:
	if not target.is_alive():
		return false
	var said := battle.events.size()
	var kept := false
	for effect in battle.each_effects([target]):
		if (
			effect.on_status_prevention(battle, target, status, launcher, move)
			== WgBattleEffect.PREVENT
		):
			kept = true
			break
	battle.events.resize(said)
	return not kept and _refusal(battle, target, status, move, launcher).is_empty()


## Sets `target`'s `stat` stage to `value`, bounded to ±6, as the
## reference's `set_stat_stage`: no effect told, nothing said, a `stat`
## event if it changed (design 41, batch 23: stages swapped, copied or
## reversed).
static func set_stage(battle: WgBattle, target: WgBattler, stat: StringName, value: int) -> void:
	var now: int = target.stages[stat]
	var after := clampi(value, -WgBattler.MOST_STAGE, WgBattler.MOST_STAGE)
	if after == now:
		return
	target.stages[stat] = after
	var event := WgBattleEvent.of(&"stat", target)
	event.what = stat
	event.from = now
	event.to = after
	battle.events.append(event)


## The effect of that name on `side`, else null.
static func side_effect(battle: WgBattle, side: int, effect_name: StringName) -> WgBattleEffect:
	for found: WgBattleEffect in battle.side_effects[side]:
		if found.name == effect_name and not found.is_dead():
			return found
	return null


static func add_side_effect(battle: WgBattle, side: int, added: WgBattleEffect) -> void:
	battle.side_effects[side].append(added)


## Takes `removed` out of `effects` (a side's, a battler's) at once, ended
## (a doll's picture back) and its words said (`on_delete`): Rapid Spin, a
## Poison type on Toxic Spikes.
static func remove_effect(battle: WgBattle, effects: Array, removed: WgBattleEffect) -> void:
	removed.kill()
	effects.erase(removed)
	removed.on_delete(battle)


## The stages `target`'s `stat` changes by, turned by its effects
## (Contrary, Simple).
static func _turned(
	battle: WgBattle,
	target: WgBattler,
	stat: StringName,
	stages: int,
	launcher: WgBattler,
	move: WgMove
) -> int:
	for effect in battle.each_effects([target]):
		stages = effect.on_stat_change(battle, target, stat, stages, launcher, move)
	return stages


## True if one of `target`'s effects keeps its `stat` from changing by
## `stages`: either way (a doll), or down (Mist, Clear Body).
static func _prevented(
	battle: WgBattle,
	target: WgBattler,
	stat: StringName,
	stages: int,
	launcher: WgBattler,
	move: WgMove
) -> bool:
	for effect in battle.each_effects([target]):
		if (
			effect.on_stat_change_prevention(battle, target, stat, stages, launcher, move)
			== WgBattleEffect.PREVENT
		):
			return true
	if stages < 0:
		for effect in battle.each_effects([target]):
			if (
				effect.on_stat_decrease_prevention(battle, target, stat, stages, launcher, move)
				== WgBattleEffect.PREVENT
			):
				return true
	return false


## True if one of `target`'s effects sends the drop of its `stat` by
## another's back to that one (Mirror Armor), its banner shown.
static func _sent_back(
	battle: WgBattle,
	target: WgBattler,
	stat: StringName,
	stages: int,
	launcher: WgBattler,
	move: WgMove
) -> bool:
	if stages >= 0 or launcher == null or launcher == target:
		return false
	for effect in battle.each_effects([target]):
		if effect.on_stat_reflection(battle, target, stat, launcher, move):
			return true
	return false


## Confusion, with its words; or a flinch, only before the target acts.
static func _give_effect(battle: WgBattle, target: WgBattler, status: StringName) -> bool:
	if status == &"confusion":
		target.add_effect(_Confusion.new(battle, target))
		_BattleAnimate.play(battle, target, &"statuses", &"confusion")
		battle.say("wg.battle.confused", {"pokemon": target.name()}, target)
		return true
	if target.acted or target.attack_order < 0:
		return false
	target.add_effect(_Flinch.new(battle, target))
	return true


## After `status` was given to `target`: its effects are asked (Steadfast),
## then its launcher's ability (Poison Puppeteer).
static func _after(
	battle: WgBattle, status: StringName, target: WgBattler, launcher: WgBattler, move: WgMove
) -> void:
	for effect in battle.each_effects([target]):
		effect.on_post_status_change(battle, status, target, launcher, move)
	if launcher == null or launcher == target or not target.is_alive():
		return
	var own := _BattleField.ability_of(battle, launcher)
	if own != null:
		own.on_post_status_change(battle, status, target, launcher, move)


## Why `target` cannot have `status`: a message key, or "" if it can. A
## `launcher` with Corrosion poisons Poison and Steel types (step 6e).
static func _refusal(
	battle: WgBattle,
	target: WgBattler,
	status: StringName,
	move: WgMove,
	launcher: WgBattler = null
) -> String:
	if (
		move != null
		and move.has_flag(&"powder")
		and battle.rules.grass_powder_immunity
		and target.has_type(&"grass")
	):
		return "wg.battle.unaffected"
	if not is_known(battle, status):
		return ""
	var refusal: Array = _REFUSALS.get(status, ["wg.battle.cannot." + status, []])
	var key: String = refusal[0]
	var spared: Array = refusal[1]
	if status == &"paralysis" and not battle.rules.electric_paralysis_immunity:
		spared = []
	var corroded := (
		launcher != null and launcher.ability == &"corrosion" and status in [&"poison", &"toxic"]
	)
	var kept_out := not target.status.is_empty() or (_has_any_type(target, spared) and not corroded)
	if (
		status == &"paralysis"
		and move != null
		and move.id == &"thunder_wave"
		and target.has_type(&"ground")
		and (launcher == null or launcher.ability != &"normalize")
	):
		kept_out = true
	return key if kept_out else ""


static func _has_any_type(target: WgBattler, types: Array) -> bool:
	for type: StringName in types:
		if target.has_type(type):
			return true
	return false
