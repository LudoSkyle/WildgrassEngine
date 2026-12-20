## Studio's named evolution checks (feature 29), the `check` conditions of
## its species' evolutions (Studio's `func`), as the reference's: each
## called with the Pokémon and the party, true if it holds. The party
## config's `evolution_checks` names this script for a Studio project.
##
## Those counting in battle (Farfetch'd, Primeape, Bisharp, Basculin) or a
## thousand steps (Pawmo, Bramblin, Rellor) are read as the engine's
## counting conditions (`studio_species.gd`). Gimmighoul's coins and
## Ursaring's full moon need what the engine has not yet: false, the party
## logging it once.
extends RefCounted


## Tyrogue into Hitmonlee: more attack than defense.
func elv_kicklee(pokemon: WgPokemon, _party: WgPartyService) -> bool:
	return pokemon.stat(&"attack") > pokemon.stat(&"defense")


## Tyrogue into Hitmonchan: less attack than defense.
func elv_tygnon(pokemon: WgPokemon, _party: WgPartyService) -> bool:
	return pokemon.stat(&"attack") < pokemon.stat(&"defense")


## Tyrogue into Hitmontop: as much attack as defense.
func elv_kapoera(pokemon: WgPokemon, _party: WgPartyService) -> bool:
	return pokemon.stat(&"attack") == pokemon.stat(&"defense")


## Wurmple into Silcoon: its code's low half, its last digit 0 to 4.
func elv_armulys(pokemon: WgPokemon, _party: WgPartyService) -> bool:
	return (pokemon.code & 0xFFFF) % 10 <= 4


## Wurmple into Cascoon: the other half.
func elv_blindalys(pokemon: WgPokemon, party: WgPartyService) -> bool:
	return not elv_armulys(pokemon, party)


## Mantyke into Mantine: a Remoraid in the party.
func elv_demanta(_pokemon: WgPokemon, party: WgPartyService) -> bool:
	return party != null and bool(party.has(&"remoraid"))


## Pancham into Pangoro: a Dark Pokémon in the party.
func elv_pandarbare(_pokemon: WgPokemon, party: WgPartyService) -> bool:
	if party == null:
		return false
	for member: WgPokemon in party.all():
		var form := member.form_data()
		if form != null and not member.is_egg() and &"dark" in form.types:
			return true
	return false


## Inkay into Malamar: down held as it is checked, as the reference's (the
## main games' console held upside down).
func elv_sepiatroce(_pokemon: WgPokemon, _party: WgPartyService) -> bool:
	return Input.is_action_pressed(&"ui_down")


## Eevee into Sylveon: it knows a Fairy move.
func elv_nymphali(pokemon: WgPokemon, _party: WgPartyService) -> bool:
	if pokemon.maker == null:
		return false
	for slot: WgMoveSlot in pokemon.moves:
		var move: WgMove = pokemon.maker.move_of(slot.move) if slot != null else null
		if move != null and move.type == &"fairy":
			return true
	return false


## Toxtricity's amped form: one of its natures.
func elv_toxtricity_amped(pokemon: WgPokemon, _party: WgPartyService) -> bool:
	var nature := pokemon.nature_data()
	return (
		nature != null
		and (
			nature.id
			in [
				&"hardy",
				&"brave",
				&"adamant",
				&"naughty",
				&"docile",
				&"impish",
				&"lax",
				&"hasty",
				&"jolly",
				&"naive",
				&"rash",
				&"sassy",
				&"quirky"
			]
		)
	)


## Toxtricity's low key form: the other natures.
func elv_toxtricity_low_key(pokemon: WgPokemon, party: WgPartyService) -> bool:
	return pokemon.nature_data() != null and not elv_toxtricity_amped(pokemon, party)


## 99 Pokémon in 100, by its code.
func elv_99percent(pokemon: WgPokemon, _party: WgPartyService) -> bool:
	return (pokemon.code & 0xFFFF) % 100 <= 98


## The other one in 100.
func elv_1percent(pokemon: WgPokemon, party: WgPartyService) -> bool:
	return not elv_99percent(pokemon, party)
