extends GdUnitTestSuite

# The Nuzlocke mode (feature 33): the knocked out buried, a zone locked by
# its first wild battle, no ball caught there, no fainted one revived in a
# battle, every defeat a blackout; saved with the game.

const World := preload("res://tests/support/battle_screen_world.gd")
const _BattleBag := preload("res://addons/wildgrass/battle/battle_bag.gd")

var _world: World
var _nuzlocke: WgNuzlockeService


func before_test() -> void:
	_world = World.new(self)
	_nuzlocke = _world.services.nuzlocke
	var rules := _nuzlocke.config()
	rules.on_flag = "switch_16"
	rules.defeat_allowed_flag = "switch_46"
	rules.duplicates_free = false
	_world.story.set_flag(&"switch_16")
	for spec: Array in [[&"route", true], [&"house", false], [&"cave", true], [&"lake", true]]:
		var zone := WgZone.new()
		zone.id = spec[0]
		zone.name = String(spec[0])
		zone.shows_banner = spec[1]
		_world.zones.register(zone)
	_enter(&"route")
	_item(&"potion", &"heal", {"hp": 20})
	_item(&"revive", &"heal", {"hp_rate": 0.5, "statuses": [&"fainted"]})
	_item(&"poke_ball", &"ball")


func _item(id: StringName, kind: StringName, data := {}) -> void:
	var item := WgItem.new()
	item.id = id
	item.kind = kind
	item.battle_usable = true
	item.data = data
	_world.items.register(item)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## The player enters zone `id`.
func _enter(id: StringName) -> void:
	_world.maps.zone_changed.emit(&"", id)


## A battle of `own` against a wild Aquamon, its result `result`, played
## to its end by the battles service's rules.
func _fought(own: Array, kind := &"wild", caught := false) -> WgBattle:
	var made := _world.battle(own, [_world.make(&"aquamon", [&"tackle"], 5)], 1, kind)
	_nuzlocke.prepare(made.setup)
	if caught:
		made.caught = made.sides[1][0]
	return made


func test_the_knocked_out_leave_the_party_for_the_graveyard_after_those_before_items_in_the_bag(
) -> void:
	var fallen := _world.make(&"flamon", [&"tackle"], 5)
	fallen.hp = 0
	fallen.held_item = &"potion"
	var standing := _world.make(&"plainmon", [&"tackle"], 5)
	standing.hp = 1
	var egg := _world.make(&"plainmon", [&"tackle"], 5)
	egg.steps_left = 100
	egg.hp = 0
	var last := _world.make(&"aquamon", [&"tackle"], 5)
	last.hp = 0
	_world.add_party([fallen, standing, egg, last])
	_nuzlocke.after(_fought(_world.party.all()))
	assert_array(_world.party.all()).is_equal([standing, egg])
	assert_array(_nuzlocke.graveyard).is_equal([fallen, last])
	assert_str(fallen.held_item).is_empty()
	assert_int(_world.bag.count(&"potion")).is_equal(1)
	# A later battle's buried come after, the first buried first.
	var later := _world.make(&"plainmon", [&"tackle"], 5)
	later.hp = 0
	_world.add_party([later])
	_nuzlocke.after(_fought(_world.party.all()))
	assert_array(_nuzlocke.graveyard).is_equal([fallen, last, later])


func test_off_the_mode_buries_none_locks_nothing_changes_no_battle() -> void:
	_world.story.clear_flag(&"switch_16")
	var fallen := _world.make(&"flamon", [&"tackle"], 5)
	fallen.hp = 0
	_world.add_party([fallen])
	var battle := _fought(_world.party.all())
	battle.setup.can_lose = true
	_nuzlocke.prepare(battle.setup)
	_nuzlocke.after(battle)
	assert_array(_world.party.all()).is_equal([fallen])
	assert_bool(battle.setup.can_lose).is_true()
	assert_bool(battle.setup.nuzlocke).is_false()
	_world.story.set_flag(&"switch_16")
	assert_bool(_nuzlocke.catch_locked()).is_false()


func test_the_first_wild_battle_locks_its_zone_a_trainer_s_does_not() -> void:
	_world.add_party([_world.make(&"flamon", [&"tackle"], 5)])
	_world.bag.add(&"poke_ball")
	_nuzlocke.after(_fought(_world.party.all(), &"trainer"))
	assert_bool(_nuzlocke.catch_locked()).is_false()
	_nuzlocke.after(_fought(_world.party.all()))
	assert_bool(_nuzlocke.catch_locked()).is_true()
	var next := _fought(_world.party.all())
	assert_bool(next.setup.catch_locked).is_true()
	assert_str(_BattleBag.item_refusal(next, &"poke_ball")).is_equal("wg.bag.catch_locked")
	# A house shows no banner: still the route's.
	_enter(&"house")
	assert_bool(_nuzlocke.catch_locked()).is_true()
	_enter(&"cave")
	assert_bool(_nuzlocke.catch_locked()).is_false()
	assert_str(_BattleBag.item_refusal(_fought(_world.party.all()), &"poke_ball")).is_empty()


func test_with_the_duplicates_clause_a_species_caught_before_locks_only_when_caught_again() -> void:
	_nuzlocke.config().duplicates_free = true
	_world.pokedex.catch(&"aquamon")
	_world.add_party([_world.make(&"flamon", [&"tackle"], 5)])
	_nuzlocke.after(_fought(_world.party.all()))
	assert_bool(_nuzlocke.catch_locked()).is_false()
	_nuzlocke.after(_fought(_world.party.all(), &"wild", true))
	assert_bool(_nuzlocke.catch_locked()).is_true()
	# Without the clause, caught before: locked at once.
	_nuzlocke.config().duplicates_free = false
	_enter(&"lake")
	_nuzlocke.after(_fought(_world.party.all()))
	assert_bool(_nuzlocke.catch_locked()).is_true()
	# Not caught before: locked at once.
	_nuzlocke.config().duplicates_free = true
	_enter(&"cave")
	_world.pokedex.forget(&"aquamon")
	_nuzlocke.after(_fought(_world.party.all()))
	assert_bool(_nuzlocke.catch_locked()).is_true()


func test_a_defeat_is_a_blackout_unless_its_flag_allows_it_no_fainted_one_revived() -> void:
	_world.add_party([_world.make(&"flamon", [&"tackle"], 5)])
	var battle := _world.battle(_world.party.all(), [_world.make(&"aquamon", [&"tackle"], 5)])
	battle.setup.can_lose = true
	_nuzlocke.prepare(battle.setup)
	assert_bool(battle.setup.can_lose).is_false()
	battle.setup.can_lose = true
	_world.story.set_flag(&"switch_46")
	_nuzlocke.prepare(battle.setup)
	assert_bool(battle.setup.can_lose).is_true()
	var own: WgBattler = battle.sides[0][0]
	own.hp = 0
	_world.bag.add(&"revive")
	assert_str(_BattleBag.item_refusal(battle, &"revive", 0)).is_equal("wg.bag.no_effect")
	battle.setup.nuzlocke = false
	assert_str(_BattleBag.item_refusal(battle, &"revive", 0)).is_empty()


func test_a_wild_battle_lost_buries_the_party_and_locks_the_zone() -> void:
	var fallen := _world.make(&"flamon", [&"tackle"], 1)
	_world.add_party([fallen])
	var battle := _world.wild(_world.make(&"aquamon", [&"tackle"], 60))
	battle.setup.can_lose = true
	_world.inputs.assign(["ui_accept", "ui_accept", "ui_accept", "ui_accept"])
	assert_str(await _world.play(battle)).is_equal("lost")
	assert_bool(battle.setup.can_lose).is_false()
	assert_bool(_world.party.is_empty()).is_true()
	assert_array(_nuzlocke.graveyard).is_equal([fallen])
	assert_bool(_nuzlocke.catch_locked()).is_true()


func test_its_locks_zone_and_graveyard_are_saved_a_new_game_has_none() -> void:
	var fallen := _world.make(&"flamon", [&"tackle"], 5)
	fallen.hp = 0
	_world.add_party([fallen])
	_nuzlocke.after(_fought(_world.party.all()))
	var saved := JSON.parse_string(JSON.stringify(_nuzlocke.state())) as Dictionary
	_nuzlocke.reset()
	_enter(&"route")
	assert_bool(_nuzlocke.catch_locked()).is_false()
	assert_array(_nuzlocke.graveyard).is_empty()
	_enter(&"cave")
	_nuzlocke.restore(saved)
	assert_bool(_nuzlocke.catch_locked()).is_true()
	(
		assert_array(
			_nuzlocke.graveyard.map(func(each: WgPokemon) -> StringName: return each.species)
		)
		. is_equal([&"flamon"])
	)
	assert_bool(_world.services.save.has_part(&"nuzlocke")).is_true()
