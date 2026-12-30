## A battle's holders of effects (feature 33): every effect asked, in the
## reference's order, their counters at the end of turn, the battlers'
## abilities and items as effects (step 6), a battler entering the field.
## Each takes the battle.
extends RefCounted

const _BattleFormulas := preload("res://addons/wildgrass/battle/battle_formulas.gd")
const _Weather := preload("res://addons/wildgrass/battle/effects/weather.gd")
const _Snatch := preload("res://addons/wildgrass/battle/effects/snatch.gd")
const _BattleEnd := preload("res://addons/wildgrass/battle/battle_end.gd")
const _BattleForms := preload("res://addons/wildgrass/battle/battle_forms.gd")
const _BattleGas := preload("res://addons/wildgrass/battle/battle_gas.gd")

## The abilities that keep the weather from being felt.
const WEATHER_LOCKS: Array[StringName] = [&"air_lock", &"cloud_nine"]


## Every effect on `battlers` (each once), in the reference's order: the battlers by
## their raw speed (`by_speed()`, a tie drawn), their own effects, then their statuses;
## their places'; their sides'; the weather, the terrain, the field's; then their
## abilities, then their allies' abilities that reach allies
## (`reaches_allies()`: an aura, Sweet Veil), then their items. Not
## `drawn`, the battlers as given, nothing drawn (a question asked again
## and again: `move_refusal()`).
static func each_effects(
	battle: WgBattle, battlers: Array[WgBattler], drawn := true
) -> Array[WgBattleEffect]:
	var once: Array[WgBattler] = []
	for battler in battlers:
		if not battler in once:
			once.append(battler)
	var ordered := by_speed(battle, once) if drawn else once
	var found: Array[WgBattleEffect] = []
	for battler in ordered:
		for effect in battler.effects:
			if not effect.is_dead():
				found.append(effect)
	for battler in ordered:
		if battler.status_effect != null and not battler.status_effect.is_dead():
			found.append(battler.status_effect)
	for battler in ordered:
		if battler.position >= 0:
			for effect: WgBattleEffect in battle.place_effects_at(battler.side, battler.position):
				if not effect.is_dead():
					found.append(effect)
	for side in 2:
		if ordered.any(func(battler: WgBattler) -> bool: return battler.side == side):
			for effect: WgBattleEffect in battle.side_effects[side]:
				if not effect.is_dead():
					found.append(effect)
	if battle.weather != null and not battle.weather.is_dead():
		var raw := battle.weather as _Weather
		var is_felt := weather_effect(battle) != null
		if raw != null:
			raw.felt = is_felt and raw.own == null
			raw.current_battle = battle
		found.append(battle.weather)
		if raw != null and raw.own != null and is_felt:
			found.append(raw.own)
	if battle.terrain != null and not battle.terrain.is_dead():
		found.append(battle.terrain)
	for effect in battle.field_effects:
		if not effect.is_dead():
			found.append(effect)
	for battler in ordered:
		var own := ability_of(battle, battler)
		if own != null:
			found.append(own)
	found.append_array(_allies_abilities(battle, ordered))
	for battler in ordered:
		var own := item_of(battle, battler)
		if own != null:
			found.append(own)
	return found


## The abilities of `battlers`' allies on the field that reach allies
## (`reaches_allies()`), each once, but those of `battlers` themselves, as
## the reference's: by `battlers`' order, then each one's allies'.
static func _allies_abilities(
	battle: WgBattle, battlers: Array[WgBattler]
) -> Array[WgBattleEffect]:
	var found: Array[WgBattleEffect] = []
	var seen: Array[WgBattler] = []
	for battler in battlers:
		if not battler.on_field():
			continue
		for ally in battle.allies_of(battler):
			if ally in battlers or ally in seen:
				continue
			seen.append(ally)
			var own := ability_of(battle, ally)
			if own != null and own.reaches_allies():
				found.append(own)
	return found


## What refuses `move` to `user` (Choice items, Assault Vest, Disable):
## the first answer of the effects of every battler on the field
## (`on_move_disabled_check`), and of `user` itself at the back of a
## rotation, about to come in with it (feature 46: a Choice item's lock
## and an Encore are kept there), then the move's procedure's own
## (`refusal()`: Stuff Cheeks), the events said when the player chooses
## it; empty when nothing does. Nothing drawn, nothing said: the menu, the
## AI and the choice ask it (step 6f).
static func move_refusal(battle: WgBattle, user: WgBattler, move: WgMove) -> Array[WgBattleEvent]:
	var asked := battle.fighting()
	if not user.ring.is_empty():
		asked.append(user)
	for effect in each_effects(battle, asked, false):
		var said := effect.on_move_disabled_check(battle, user, move)
		if not said.is_empty():
			return said
	if battle.procedures == null:
		return []
	return battle.procedures.procedure_for(move).refusal(battle, user, move)


## What stops `user` using `move`: `PREVENT` if one of its
## own effects does (`on_move_prevention_user`), then one of its foes'
## (`on_move_prevention_foe`: Imprison); `&"fainted"` if it fainted on the
## way (hurt in its confusion); empty when it goes on.
static func prevention(
	battle: WgBattle, user: WgBattler, targets: Array[WgBattler], move: WgMove
) -> StringName:
	for effect in each_effects(battle, [user]):
		if effect.on_move_prevention_user(battle, user, targets, move) == WgBattleEffect.PREVENT:
			return WgBattleEffect.PREVENT
		if not user.is_alive():
			return &"fainted"
	for effect in each_effects(battle, battle.foes_of(user)):
		if effect.on_move_prevention_foe(battle, user, targets, move) == WgBattleEffect.PREVENT:
			return WgBattleEffect.PREVENT
	return &""


## Those of `targets` sending `move` of `user` back (Magic Coat), each
## asked of its effects (`on_move_reflection`), as the reference's: none
## for a move not `reflectable` or not a status one.
static func reflectors(
	battle: WgBattle, user: WgBattler, move: WgMove, targets: Array[WgBattler]
) -> Array[WgBattler]:
	var found: Array[WgBattler] = []
	if not move.has_flag(&"reflectable") or move.category != WgMove.Category.STATUS:
		return found
	for target in targets:
		if target == user:
			continue
		for effect in each_effects(battle, [target], false):
			if effect.on_move_reflection(battle, user, target, move):
				found.append(target)
				break
	return found


## The Pokémon stealing `move` of `user` (Snatch), as the reference's: the
## fastest other one on the field waiting to, its wait over, `user` marked
## `snatched` for the turn, "{pokemon} snatched {target}'s move!" (19:754);
## null if none, or if `move` is not `snatchable`.
static func snatcher(battle: WgBattle, user: WgBattler, move: WgMove) -> WgBattler:
	if not move.has_flag(&"snatchable"):
		return null
	var thief: WgBattler = null
	for other in battle.fighting():
		if other == user or other.effect(&"snatch") == null:
			continue
		if (
			thief == null
			or (
				_BattleFormulas.stat_of(battle, other, &"speed")
				> _BattleFormulas.stat_of(battle, thief, &"speed")
			)
		):
			thief = other
	if thief == null:
		return null
	thief.effect(&"snatch").kill()
	user.add_effect(_Snatch.new(&"snatched"))
	battle.say(
		WgMoveProcedure.at_target("wg.battle.snatched", user),
		{"pokemon": thief.name(), "target": user.name()},
		thief
	)
	return thief


## `battler` takes `type` as its only type (design 41, batch 21: Soak,
## Camouflage), a type added after its own kept if `keep_added` (Conversion,
## as the reference's), or gone: "{pokemon} transformed into the {type}
## type!" (19:899). Leaving the field, its form's come back.
static func retype(
	battle: WgBattle, battler: WgBattler, type: StringName, keep_added := false
) -> void:
	var added := battler.added_type
	var types: Array[StringName] = []
	if not type.is_empty():
		types.append(type)
	battler.set_types(types)
	if keep_added:
		battler.add_type(added)
	var found := battle.types.find(type) if battle.types != null and not type.is_empty() else null
	battle.say(
		"wg.battle.type_changed",
		{"pokemon": battler.name(), "type": found.name if found != null else String(type)},
		battler
	)


## What lets `user`'s `move` go first in its priority (Quick Claw): the
## first answer of its effects (`on_speed_bypass_check`), the events said
## just before its action; empty when none does (step 6fc).
static func first_in_priority(
	battle: WgBattle, user: WgBattler, move: WgMove
) -> Array[WgBattleEvent]:
	for effect in each_effects(battle, [user]):
		var said := effect.on_speed_bypass_check(battle, user, move)
		if not said.is_empty():
			return said
	return []


## Each Pokémon gone out of reach since last told, or back: a `reach`
## event, `what` `out` or `back` (`WgBattle.show_reach()`).
static func reach(battle: WgBattle) -> void:
	for side: Array in battle.sides:
		for battler: WgBattler in side:
			var away := battler.effect(&"out_of_reach") != null
			if away == battler.hidden:
				continue
			battler.hidden = away
			var event := WgBattleEvent.of(&"reach", battler)
			event.what = &"out" if away else &"back"
			battle.events.append(event)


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
			make_effect(battle, &"ability", battler.ability, battler) as WgAbilityEffect
		)
	return battler.ability_effect


## The effect of `battler`'s held item, as `ability_of()`.
static func item_of(battle: WgBattle, battler: WgBattler) -> WgItemEffect:
	if battler.item_effect == null or battler.item_effect.name != battler.active_item(battle):
		battler.item_effect = (
			make_effect(battle, &"item", battler.active_item(battle), battler) as WgItemEffect
		)
	return battler.item_effect


## A new effect of the item `symbol` for `battler`, whatever it holds;
## null if the item has none.
static func item_effect_for(
	battle: WgBattle, symbol: StringName, battler: WgBattler
) -> WgItemEffect:
	return make_effect(battle, &"item", symbol, battler) as WgItemEffect


## A new effect of `symbol` for `battler`, of the script registered for its
## `kind` (`ability`, `item`, `status`, `weather`); null if none is.
static func make_effect(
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
	made.current_battle = battle
	return made


## The weather the battle feels: none while a battler on the field has
## Air Lock or Cloud Nine (it still counts its turns), as the reference's
## `weather_effect`. What moves and abilities read.
static func weather_effect(battle: WgBattle) -> WgBattleEffect:
	if battle.weather == null or battle.weather.is_dead():
		return null
	for battler in battle.fighting():
		if battler.ability in WEATHER_LOCKS:
			return null
	return battle.weather


## The name of the weather the battle feels (`weather_effect()`); empty if
## none. A primal weather is named as what it counts as (extremely harsh
## sunlight as `sunny`, heavy rain as `rain`: `COUNTS_AS` of
## `effects/weather.gd`), as the reference's readers; strong winds by
## their own name. `by`, given, is who feels it: none of the sun nor of the
## rain under its Utility Umbrella (`sheltered()` of `effects/weather.gd`).
static func weather_felt(battle: WgBattle, by: WgBattler = null) -> StringName:
	var felt := weather_effect(battle)
	if felt == null or (by != null and _Weather.sheltered(battle, by, felt.name)):
		return &""
	return _Weather.COUNTS_AS.get(felt.name, felt.name)


## True if the battle feels `weather`; snow counts as hail too, for what
## reads either (Blizzard, Aurora Veil, Slush Rush…), as the reference's
## `global_snowing?`. `by`, given, is who feels it, as `weather_felt()`.
static func feels(battle: WgBattle, weather: StringName, by: WgBattler = null) -> bool:
	var felt := weather_felt(battle, by)
	return felt == weather or (felt == &"snow" and weather == &"hail")


## Each effect on the field is told the weather felt (`weather_felt()`)
## changed since it was last told (`on_weather_change`): a weather started,
## ended or cleared, Air Lock coming or going; nothing if it did not.
static func tell_weather(battle: WgBattle) -> void:
	var felt := weather_felt(battle)
	if felt == battle.weather_told:
		return
	var last := battle.weather_told
	battle.weather_told = felt
	for effect in each_effects(battle, battle.fighting(), false):
		effect.on_weather_change(battle, felt, last)


## Each effect on the field is told the terrain changed from `last` to
## `terrain` (empty: none; `on_terrain_change`), as the reference's: after
## the terrain's words.
static func tell_terrain(battle: WgBattle, terrain: StringName, last: StringName) -> void:
	for effect in each_effects(battle, battle.fighting(), false):
		effect.on_terrain_change(battle, terrain, last)


## The move `user` plays as it uses `move` (`procedure`'s) on `targets`,
## as the reference's: the procedure's (`played_move()`: Weather Ball), its
## type then changed by the effects of the user and its targets
## (`on_move_type_change()`: Liquid Voice) unless the procedure keeps it
## (`type_kept`: Hidden Power), in a copy, never `move`; then
## those effects are told before its accuracy (`on_pre_accuracy_check()`:
## Protean), once the move is found usable (`usable()`), as the
## reference's.
static func played(
	battle: WgBattle,
	procedure: WgMoveProcedure,
	user: WgBattler,
	move: WgMove,
	targets: Array[WgBattler]
) -> WgMove:
	var found := procedure.played_move(battle, user, move)
	var asked: Array[WgBattler] = [user]
	asked.append_array(targets)
	var effects := each_effects(battle, asked)
	var type := found.type
	if not procedure.type_kept:
		for effect in effects:
			type = effect.on_move_type_change(battle, user, targets, found, type)
	if type != found.type:
		if found == move:
			found = move.duplicate() as WgMove
		found.type = type
	# Asked with nothing drawn: `proceed()` asks again, with the same draw
	# (Protect's odds).
	var state := battle.random.state
	var usable := procedure.usable(battle, user, found)
	battle.random.state = state
	if usable:
		for effect in effects:
			effect.on_pre_accuracy_check(battle, user, targets, found)
	return found


## True if `battler` is on the ground, as the reference's: Gravity (on
## `battle`'s field, if given), Ingrain, Smack Down or an Iron Ball hold it
## there; else a Flying type, Levitate, an Air Balloon, Magnet Rise or
## Telekinesis lift it.
static func is_grounded(battle: WgBattle, battler: WgBattler) -> bool:
	if (
		battler.active_item(battle) == &"iron_ball"
		or battler.effect(&"ingrain") != null
		or battler.effect(&"smack_down") != null
		or has_gravity(battle)
	):
		return true
	return not (
		battler.has_type(&"flying")
		or battler.ability == &"levitate"
		or battler.active_item(battle) == &"air_balloon"
		or battler.effect(&"magnet_rise") != null
		or battler.effect(&"telekinesis") != null
	)


static func has_gravity(battle: WgBattle) -> bool:
	return battle != null and on_field(battle, &"gravity") != null


## The effect named `effect_name` on `battle`'s field, alive; null if none
## (Gravity, Trick Room: design 41, batch 25).
static func on_field(battle: WgBattle, effect_name: StringName) -> WgBattleEffect:
	for effect in battle.field_effects:
		if effect.name == effect_name and not effect.is_dead():
			return effect
	return null


## True if `user`'s `move` touches its target: a contact move, but from a
## Pokémon with Long Reach (step 6e) or holding Protective Pads (held
## items, batch 4), and but a punch from one holding Punching Glove, as the
## reference's.
static func makes_contact(user: WgBattler, move: WgMove) -> bool:
	return (
		move.has_flag(&"contact")
		and user.ability != &"long_reach"
		and user.active_item(null) != &"protective_pads"
		and not (move.has_flag(&"punch") and user.active_item(null) == &"punching_glove")
	)


## True if both sides still have a Pokémon able to fight (Moxie: not on
## the blow that ends the battle).
static func can_go_on(battle: WgBattle) -> bool:
	for side: Array in battle.sides:
		if not side.any(
			func(battler: WgBattler) -> bool:
				return battler.is_alive() and not battler.pokemon.is_egg()
		):
			return false
	return true


## `move`'s priority for `user`, as its effects change it (Gale Wings).
static func priority_of(battle: WgBattle, user: WgBattler, move: WgMove) -> int:
	var priority := move.priority
	for effect in battle.each_effects([user]):
		priority = effect.move_priority(user, move, priority)
	return priority


## True if the terrain reaches `battler`: grounded and not out of reach
## (Dig, Fly), as the reference's `affected_by_terrain?`.
static func on_terrain(battle: WgBattle, battler: WgBattler) -> bool:
	return is_grounded(battle, battler) and battler.effect(&"out_of_reach") == null


## The battle starts: the setup's weather (the map's) is on for the whole
## battle, unsaid, as the reference's; then each battler on the field
## enters, fastest first by its speed in battle (a tie drawn).
static func start(battle: WgBattle) -> void:
	if not battle.setup.weather.is_empty() and battle.weather == null:
		battle.weather = _Weather.make(battle, battle.setup.weather, -1)
	var order := battle.fighting()
	var speeds: Array[int] = []
	for battler in order:
		speeds.append(_BattleFormulas.stat_of(battle, battler, &"speed"))
	for battler in ordered(battle, order, speeds):
		enter(battle, battler, battler)


## `with` comes onto the field in place of `who` (the same at the start):
## first its Primal Reversion if its orb gives one (`primal_reversion()`
## of `battle_forms.gd`), before any ability; then the `on_switch_event`
## of both's effects, but a fainted `with`'s ability
## and item. Then `who`, gone, has its own ability (`own_ability`) and its form's
## types back (a traced ability, Protean's type: step 6e'''b), once its
## own effects acted (a traced Regenerator heals it); not once the battle
## is over. `with` knocked out as it comes in (Spikes): the battle may be
## over, its experience given. Last, as after an action, every effect on the field is told
## (`on_post_action_event`: a White Herb after an Intimidate, step 6fc),
## the battlers in their order on the field: nothing drawn, so a battle's
## draws are the same as before.
static func enter(battle: WgBattle, who: WgBattler, with: WgBattler) -> void:
	var both: Array[WgBattler] = [with]
	if who != null and who != with:
		both.push_front(who)
	_BattleGas.settle(battle)
	_BattleForms.primal_reversion(battle, with)
	for effect in each_effects(battle, both):
		if battle.is_over():
			return
		if not with.is_alive() and (effect == with.ability_effect or effect == with.item_effect):
			continue
		effect.on_switch_event(battle, who, with)
	if not with.is_alive():
		_BattleEnd.check_over(battle)
	if who != null and who != with:
		who.effects.clear()
		who.ability = who.own_ability
		var form := who.form_data()
		if form != null:
			who.types.assign(form.types)
	tell_weather(battle)
	for effect in each_effects(battle, battle.fighting(), false):
		effect.on_post_action_event(battle)


## Every counter goes down, as the reference's: the field's, the sides',
## the places', then the battlers' but those at a rotation battle's back
## (feature 46: their counts wait). An effect ended says so (`on_delete`)
## and is gone.
static func count_down(battle: WgBattle) -> void:
	battle.field_effects = _counted(battle, battle.field_effects)
	for side in 2:
		battle.side_effects[side] = _counted(battle, battle.side_effects[side])
	for side in 2:
		var places: Array = battle.place_effects[side]
		for position in places.size():
			places[position] = _counted(battle, places[position])
	for side in 2:
		for battler: WgBattler in battle.sides[side]:
			if battler.ring.is_empty():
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
