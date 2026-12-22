## What a battle lost costs the player and where it sends them (feature
## 33, step 3): the money lost, the return point, the trip there. Each
## takes the battles service.
extends RefCounted


## What the player loses on a defeat: the `battle` config's `payout` for
## the trainer's badges times the party's highest level, at most the money
## they hold, taken from the bag. The reference takes the level of the
## Pokémon last on the field; the main games, the highest.
static func lose_money(battles: WgBattlesService) -> int:
	var rules := battles.config()
	var badges := battles.player.badge_count() if battles.player != null else 0
	var rate: int = rules.payout[mini(badges, rules.payout.size() - 1)]
	var highest := 0
	for pokemon: WgPokemon in battles.party.all() if battles.party != null else []:
		if not pokemon.is_egg():
			highest = maxi(highest, pokemon.level)
	var held: int = int(battles.bag.money) if battles.bag != null else 0
	var lost := clampi(rate * highest, 0, held)
	if battles.bag != null and lost > 0:
		battles.bag.spend(lost)
	return lost


## Where a defeat sends the player: `{map, cell}` from the `battle`
## config's return variables; empty if none is set (map 0 or unknown).
static func return_point(battles: WgBattlesService) -> Dictionary:
	var rules := battles.config()
	if battles.maps == null or rules.return_map_variable.is_empty():
		return {}
	var number := int(battles._value(rules.return_map_variable))
	if number <= 0:
		return {}
	var map: StringName = battles.maps.map_of_number(number)
	if map.is_empty():
		battles.log.warn(
			&"battle",
			(
				(
					"no map numbered %d to go back to after a defeat: give it in "
					+ "the map config's numbers"
				)
				% number
			)
		)
		return {}
	var x := int(battles._value(rules.return_x_variable))
	return {"map": map, "cell": Vector2i(x, int(battles._value(rules.return_y_variable)))}


## A defeat sends the player to `point`, facing up, under the battle
## screen still black (`transition` none), or through `transition` over
## the map config's fade (poison on the map); the wild encounters'
## countdowns are drawn again; the `defeat_common_event` starts (it heals
## the party, as the reference's).
## The event list that started the battle stops, the main one or a
## parallel one (its run's `meet()`): the reference's goes on, its
## event forgotten, where the player was sent.
static func send_back(battles: WgBattlesService, point: Dictionary, transition := &"none") -> void:
	var events := battles.events
	if events != null:
		events.sent_back += 1
		if events.main != null and events.main.is_running():
			events.main.finish()
	var seconds := 0.0 if transition == &"none" else -1.0
	await battles.maps.transfer(point["map"], point["cell"], Vector2i.UP, transition, seconds)
	if battles.encounters != null:
		battles.encounters.redraw()
	var common := battles.config().defeat_common_event
	if events != null and common > 0:
		events.start_common(common)
