## The party screen's modes that pick more than one Pokémon or change one
## (feature 25): the `team` mode's entries, its notes and its count, and
## the `fuse` and `separate` modes, as the reference's. Each takes the
## screen; it holds nothing.
extends RefCounted


## Enters the Pokémon under the cursor in the team, unless it is full.
static func enter(screen: WgPartyScreen) -> void:
	if screen.team.size() >= screen.count:
		if screen.count - 1 < screen.no_more_texts.size():
			await screen.dialogue.say(screen.no_more_texts[screen.count - 1])
		return
	screen.team.append(screen.party.at(screen.index))
	show_team(screen)


## Takes the Pokémon under the cursor out of the team.
static func withdraw(screen: WgPartyScreen) -> void:
	screen.team.erase(screen.party.at(screen.index))
	show_team(screen)


## Closes with the team if it has its count, else says how many are needed.
static func validate(screen: WgPartyScreen) -> void:
	if screen.team.size() < screen.count:
		await screen.dialogue.say(screen.needs_texts[screen.count - 1])
		return
	screen.close()


## Each place's note in the team: its rank, not entered, or banned.
static func show_team(screen: WgPartyScreen) -> void:
	if screen.mode != &"team":
		return
	var places := screen._places
	for at in places.size():
		var pokemon := screen.party.at(at)
		var note := screen.not_entered_text
		var kind := &"none"
		if pokemon in screen.team:
			note = screen.rank_texts[screen.team.find(pokemon)]
			kind = &"rank"
		elif pokemon.species in screen.excluded:
			note = screen.banned_text
			kind = &"banned"
		places[at].show_note(screen.texts.label(note), kind)
		places[at].picked = pokemon in screen.team


## The `fuse` mode, as the reference's: the first Pokémon picked of species
## `base`, not fused, fainted nor an egg; then one of the `partners`
## species, not fainted nor an egg, fused into it.
static func fuse(screen: WgPartyScreen) -> void:
	var pokemon := screen.party.at(screen.index)
	var dialogue := screen.dialogue
	if screen.fusing == null:
		if (
			pokemon.species != screen.base
			or pokemon.is_fused()
			or pokemon.is_egg()
			or pokemon.hp <= 0
		):
			await dialogue.say(screen.unfit_text)
			return
		screen.fusing = pokemon
		await dialogue.say(screen.fuse_which_text)
		screen._ask(screen.fuse_which_text)
		return
	if pokemon == screen.fusing or pokemon.species not in screen.partners:
		await dialogue.say(screen.cannot_fuse_text)
	elif pokemon.hp <= 0:
		await dialogue.say(screen.fainted_fuse_text)
	elif pokemon.is_egg():
		await dialogue.say(screen.egg_fuse_text)
	else:
		screen.party.fuse(screen.fusing, pokemon)
		await _changed_form(screen, screen.fusing)


## The `separate` mode, as the reference's: a fused Pokémon of species
## `base`, not fainted nor an egg, separated while the party has room.
static func separate(screen: WgPartyScreen) -> void:
	var pokemon := screen.party.at(screen.index)
	if (
		pokemon.species != screen.base
		or not pokemon.is_fused()
		or pokemon.is_egg()
		or pokemon.hp <= 0
	):
		await screen.dialogue.say(screen.unfit_text)
	elif screen.party.is_full():
		await screen.dialogue.say(screen.no_room_text)
	else:
		screen.party.separate(pokemon)
		await _changed_form(screen, pokemon)


## Says `pokemon` changed form, then closes: the reference says it even
## when its form could not change.
static func _changed_form(screen: WgPartyScreen, pokemon: WgPokemon) -> void:
	await screen.dialogue.say(
		screen.changed_form_text, {"values": {"pokemon": pokemon.display_name()}}
	)
	screen.close()
