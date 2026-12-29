## A battle's experience (feature 33, step 3), as the reference's: what
## each foe knocked out gives, to whom, by its formula and its three ways
## of sharing; the EVs; the levels gained, their friendship and their
## moves to learn. Each takes the battle.
extends RefCounted


## Each foe knocked out that has not given yet gives its experience and its
## EVs, as the reference's: right after the action, else at the end of the
## turn. The `battle_experience` hook may change who gains what.
static func give_experience(battle: WgBattle) -> void:
	for foe: WgBattler in battle.sides[1]:
		if foe.experience_given:
			continue
		if foe.is_alive() and (foe != battle.caught or not battle.rules.caught_experience):
			continue
		foe.experience_given = true
		if not battle.setup.experience:
			continue
		_give_evs(battle, foe)
		var shared: Array[WgBattler] = []
		var shares: Array = experience_shares(battle, foe)
		if battle.procedures.hooks != null:
			shares = battle.procedures.hooks.filter(&"battle_experience", shares, [battle, foe])
		for share: Array in shares:
			var receiver: WgBattler = share[0]
			var amount: int = share[1]
			if amount <= 0:
				continue
			if _to_all(battle) and not _fought(battle, receiver, foe):
				shared.append(receiver)
				continue
			battle.say(
				"wg.battle.gained" + (".boosted" if share[2] else ""),
				{"pokemon": receiver.name(), "exp": amount, "plural": amount != 1}
			)
			_grant(battle, receiver, amount)
		if not shared.is_empty():
			var always := _sharing(battle) == WgRulesConfig.Sharing.ALWAYS
			battle.say("wg.battle.gained.team" if always else "wg.battle.gained.shared")
			for share: Array in shares:
				if share[0] in shared:
					_grant(battle, share[0], share[1])


## Who gains what from `foe`: `[receiver, experience, boosted]` in party
## order, by the reference's formula and its three ways of sharing (the
## Exp. Share in the bag; without it the whole party; only those that met
## the foe or hold the Exp. Share when `hard_experience`), or a generation's
## (the `rules` config's `experience_sharing`).
static func experience_shares(battle: WgBattle, foe: WgBattler) -> Array[Array]:
	var setup := battle.setup
	var config := battle.config
	var receivers := _receivers(battle, foe, true)
	var d := 5 if setup.scaled_experience else 7
	var form := foe.pokemon.form_data()
	var base := (
		float(form.base_experience if form != null else 0)
		* foe.level
		* (battle.rules.trainer_experience if setup.kind == &"trainer" else 1.0)
	)
	var split := _sharing(battle) == WgRulesConfig.Sharing.SPLIT
	# Split among those that fought, one at the level limit takes its part.
	var counted := _receivers(battle, foe, false) if split else receivers
	var holders := (
		counted
		. filter(func(receiver: WgBattler) -> bool: return _holds_exp_share(battle, receiver))
		. size()
	)
	var fought := clampi(
		(
			counted
			. filter(func(receiver: WgBattler) -> bool: return _fought(battle, receiver, foe))
			. size()
		),
		1,
		6
	)
	var share_factor := (10 if setup.scaled_experience else 14) * (holders + 1)
	var fought_factor := d * (2.0 if holders > 0 else 1.0) * fought
	var found: Array[Array] = []
	for receiver in receivers:
		var level_factor := 1.0
		if setup.scaled_experience:
			level_factor = pow((2.0 * foe.level + 10.0) / (foe.level + receiver.level + 10.0), 2.5)
		var boosted := (
			String(receiver.held_item) in config.lucky_items
			or not receiver.pokemon.caught_by_player
		)
		var exp := floori(base * level_factor * _experience_factor(battle, receiver))
		var did_fight := _fought(battle, receiver, foe)
		var amount := 0
		if split:
			if did_fight:
				amount += int(exp / fought_factor)
			if _holds_exp_share(battle, receiver):
				@warning_ignore("integer_division")
				amount += exp / (2 * d * holders)
		elif _to_all(battle) or _sharing(battle) == WgRulesConfig.Sharing.WITH_ITEM:
			@warning_ignore("integer_division")
			amount = exp / ((1 if did_fight else 2) * d)
		elif not did_fight:
			@warning_ignore("integer_division")
			amount = exp / share_factor
		else:
			@warning_ignore("integer_division")
			amount = (
				int(exp / fought_factor)
				+ (exp / share_factor if _holds_exp_share(battle, receiver) else 0)
			)
		found.append([receiver, amount, boosted])
	return found


## The friendship `gained` comes to: times the `friendship_items` factor
## of the `item` held, rounded down; then, if above 0, plus the
## `friendship_balls` bonus of the `ball` it was caught in (the third
## generation's order). At a level, and walking on the map.
static func friendship_gained(
	rules: WgBattleConfig, gained: int, ball: StringName, item: StringName
) -> int:
	var factor := float(rules.friendship_items.get(String(item), 1.0))
	var total := floori(gained * factor)
	if total > 0:
		total += int(rules.friendship_balls.get(String(ball), 0))
	return total


## The reference's `exp_multipliers`: the Lucky Egg, not caught by the
## player, friendship over 200, evolving by level now.
static func _experience_factor(battle: WgBattle, receiver: WgBattler) -> float:
	var factor := 1.0
	if String(receiver.held_item) in battle.config.lucky_items:
		factor *= 1.5
	if not receiver.pokemon.caught_by_player:
		factor *= 1.5
	if receiver.pokemon.friendship > 200:
		factor *= battle.rules.friendship_experience
	if battle.setup.evolves.is_valid() and bool(battle.setup.evolves.call(receiver.pokemon)):
		factor *= battle.rules.evolution_experience
	return factor


## How a foe's experience is shared: the strict sharing's flag, on, wins over
## the generation's.
static func _sharing(battle: WgBattle) -> WgRulesConfig.Sharing:
	if battle.setup.hard_experience:
		return WgRulesConfig.Sharing.PARTY
	return battle.rules.experience_sharing


## The whole party gains, those that did not fight half: with the Exp. Share
## in the bag, or without it from the eighth generation.
static func _to_all(battle: WgBattle) -> bool:
	match _sharing(battle):
		WgRulesConfig.Sharing.SPLIT:
			return false
		WgRulesConfig.Sharing.ALWAYS:
			return true
	return battle.setup.exp_share


## `receiver` fought `foe`: in this turn, as the reference; as a generation,
## once they met.
static func _fought(battle: WgBattle, receiver: WgBattler, foe: WgBattler) -> bool:
	if _sharing(battle) == WgRulesConfig.Sharing.PARTY:
		return receiver.last_battle_turn == battle.turn
	return foe in receiver.met


## The player's Pokémon that gain from `foe`: alive, not eggs; for
## experience (`for_experience`) not at the level limit; when
## `hard_experience` without the Exp. Share in the bag, only those that met
## it or hold the Exp. Share; by a generation's sharing, only those it gives
## to.
static func _receivers(battle: WgBattle, foe: WgBattler, for_experience: bool) -> Array[WgBattler]:
	var found: Array[WgBattler] = []
	for receiver: WgBattler in battle.sides[0]:
		# Not the ally's (step 8).
		if not receiver.is_alive() or receiver.pokemon.is_egg() or receiver.trainer_index != 0:
			continue
		if (
			for_experience
			and receiver.pokemon.maker != null
			and receiver.level >= receiver.pokemon.maker.level_limit
		):
			continue
		if (
			battle.setup.hard_experience
			and not battle.setup.exp_share
			and not (foe in receiver.met or _holds_exp_share(battle, receiver))
		):
			continue
		var sharing := _sharing(battle)
		if (
			sharing != WgRulesConfig.Sharing.PARTY
			and not _to_all(battle)
			and not foe in receiver.met
			and not (sharing == WgRulesConfig.Sharing.SPLIT and _holds_exp_share(battle, receiver))
		):
			continue
		found.append(receiver)
	return found


static func _holds_exp_share(battle: WgBattle, battler: WgBattler) -> bool:
	return (
		not battle.config.exp_share_item.is_empty()
		and String(battler.held_item) == battle.config.exp_share_item
	)


## `foe`'s EVs to each that gains from it, at once as the reference's:
## doubled by the Macho Brace and the Pokérus, a Power item's bonus added;
## each stat capped, and the total, stat after stat.
static func _give_evs(battle: WgBattle, foe: WgBattler) -> void:
	var config := battle.config
	var form := foe.pokemon.form_data()
	if form == null:
		return
	for receiver in _receivers(battle, foe, false):
		var pokemon := receiver.pokemon
		var factor := 2 if String(receiver.held_item) in config.ev_doubling_items else 1
		if pokemon.pokerus > 0:
			factor *= 2
		var gains := {}
		for stat in WgPokemon.STATS:
			gains[stat] = int(form.effort.get(stat, 0)) * factor
		var bonus_stat := StringName(config.ev_items.get(String(receiver.held_item), ""))
		if gains.has(bonus_stat):
			gains[bonus_stat] += config.ev_item_bonus
		for stat in WgPokemon.STATS:
			var total := 0
			for counted: StringName in pokemon.evs:
				total += pokemon.evs[counted]
			var held: int = pokemon.evs.get(stat, 0)
			var added := clampi(
				gains[stat],
				0,
				mini(battle.setup.ev_limits[0] - held, battle.setup.ev_limits[1] - total)
			)
			if added > 0:
				pokemon.evs[stat] = held + added


## `receiver` gains `amount`: an experience event up to each level's
## threshold, then that level's event, its friendship and its moves to
## learn; the last experience event to where it stops. Its battler takes
## the new stats.
static func _grant(battle: WgBattle, receiver: WgBattler, amount: int) -> void:
	var pokemon := receiver.pokemon
	pokemon.hp = receiver.hp
	var from := pokemon.experience
	var grown := pokemon.gain_experience(amount)
	var form := pokemon.form_data()
	var curve := form.growth_rate if form != null else WgExperience.Growth.NORMAL
	for level: Dictionary in grown:
		var reached := WgExperience.total(curve, level["level"])
		_experience_event(battle, receiver, from, reached)
		from = reached
		receiver.refresh()
		var gains := battle.config.friendship_levels
		var gained: int = (
			gains[0]
			if pokemon.friendship < 100
			else (gains[1] if pokemon.friendship < 200 else gains[2])
		)
		pokemon.friendship += friendship_gained(
			battle.config, gained, pokemon.ball, receiver.held_item
		)
		var shown := WgBattleEvent.of(&"level", receiver)
		shown.from = level["level"] - 1
		shown.to = level["level"]
		shown.values = {"before": level["before"], "after": level["after"], "hp": level["hp"]}
		battle.events.append(shown)
		for move in form.moves_at(level["level"]) if form != null else ([] as Array[StringName]):
			if not pokemon.knows(move):
				var learnt := WgBattleEvent.of(&"learn", receiver)
				learnt.what = move
				battle.events.append(learnt)
		if not pokemon in battle.leveled:
			battle.leveled.append(pokemon)
	if pokemon.experience > from or grown.is_empty():
		_experience_event(battle, receiver, from, pokemon.experience)


static func _experience_event(battle: WgBattle, receiver: WgBattler, from: int, to: int) -> void:
	var event := WgBattleEvent.of(&"experience", receiver)
	event.from = from
	event.to = to
	battle.events.append(event)
