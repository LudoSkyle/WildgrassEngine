extends GdUnitTestSuite

# Transform and Imposter (design 39): the user becomes a copy of its target
# till it leaves the field, faints or the battle ends.

const World := preload("res://tests/support/battle_world.gd")
const Substitute := preload("res://addons/wildgrass/battle/effects/substitute.gd")
const Suppressed := preload("res://addons/wildgrass/battle/effects/ability_suppressed.gd")
const Pictures := preload("res://addons/wildgrass/battle/battle_screen_pictures.gd")
const AttractMove := preload("res://addons/wildgrass/battle/procedures/attract.gd")
const BattleItems := preload("res://addons/wildgrass/battle/battle_items.gd")
const BattleTransform := preload("res://addons/wildgrass/battle/battle_transform.gd")
const BattleField := preload("res://addons/wildgrass/battle/battle_field.gd")
const Imposter := preload("res://addons/wildgrass/battle/abilities/imposter.gd")

var _world: World
## The last turn's events.
var _events: Array[WgBattleEvent] = []


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.cleanup()


## A battle of `kind`, started, nothing said yet: the player's `own` (made,
## or a plainmon at level 50 knowing Transform and Tackle), faster, against
## `foe` (made, or a leafmon at level 30 with Overgrow knowing Water Gun
## and Growl).
func _battle(own: Array = [], foe: Array = [], kind := &"wild") -> WgBattle:
	if own.is_empty():
		own = [_world.make(&"plainmon", [&"transform", &"tackle"])]
	if foe.is_empty():
		foe = [_world.make(&"leafmon", [&"water_gun", &"growl"], 30, {"ability": &"overgrow"})]
	var battle := _world.battle(own, foe, 1, kind)
	battle.config.critical_rates.assign([0])
	battle.start()
	battle.active(0).stages[&"speed"] = 1
	battle.events.clear()
	return battle


## A turn, the player's move `index` used unless forced: what is said and
## shown.
func _turn(battle: WgBattle, index := 0) -> Array[String]:
	var events: Array[WgBattleEvent] = []
	if not battle.has_chosen():
		events.append_array(battle.choose(WgBattleChoice.use(index)))
	events.append_array(battle.play_turn())
	_events = events
	return World.said(events)


## The index of the last turn's first event of `kind` about `battler`;
## -1 if none.
func _index_of(kind: StringName, battler: WgBattler) -> int:
	for index in _events.size():
		if _events[index].kind == kind and _events[index].battler == battler:
			return index
	return -1


## The `form` events of the last turn.
func _forms() -> Array[WgBattleEvent]:
	var found: Array[WgBattleEvent] = []
	for event in _events:
		if event.kind == &"form":
			found.append(event)
	return found


func test_it_copies_its_target_but_its_name_level_and_hp() -> void:
	var battle := _battle()
	var own := battle.active(0)
	var foe := battle.active(1)
	foe.stages[&"attack"] = 2
	foe.stages[&"accuracy"] = 1
	own.stages[&"evasion"] = -1
	var said := _turn(battle)
	var words := _events.filter(
		func(event: WgBattleEvent) -> bool: return event.key == "wg.battle.transformed.at_wild"
	)
	assert_int(words.size()).is_equal(1)
	assert_dict(words[0].values).is_equal({"pokemon": own.name(), "target": foe.name()})
	assert_int(said.find("wg.battle.transformed.at_wild")).is_greater(said.find("wg.battle.used"))
	assert_object(own.transform).is_same(foe)
	assert_array(own.types).is_equal([&"grass"])
	assert_str(own.ability).is_equal("overgrow")
	for stat: StringName in [
		&"attack", &"defense", &"speed", &"special_attack", &"special_defense"
	]:
		assert_int(own.basis(stat)).is_equal(foe.basis(stat))
		assert_int(own.stages[stat]).is_equal(foe.stages[stat])
	assert_int(own.basis(&"attack")).is_less(own.pokemon.stat(&"attack"))
	# Accuracy's and evasion's stages are its own.
	assert_int(own.stages[&"accuracy"]).is_equal(0)
	assert_int(own.stages[&"evasion"]).is_equal(-1)
	var moves: Array = own.moves.map(
		func(slot: WgMoveSlot) -> Array: return [slot.move, slot.pp, slot.max_pp]
	)
	assert_array(moves).is_equal([[&"water_gun", 5, 5], [&"growl", 5, 5]])
	assert_object(own.looks_like()).is_same(foe.pokemon)
	assert_object(own.form_data()).is_same(foe.pokemon.form_data())
	assert_str(own.name()).is_equal(own.pokemon.display_name())
	assert_int(own.level).is_equal(50)
	assert_int(own.max_hp).is_equal(own.pokemon.max_hp())
	# Its picture changes, read as it was then.
	var forms := _forms()
	assert_int(forms.size()).is_equal(1)
	assert_object(forms[0].battler).is_same(own)
	assert_object(forms[0].values["look"]).is_same(foe.pokemon)
	assert_int(forms[0].what.length()).is_equal(0)


func test_it_fails_from_a_user_transformed_already() -> void:
	var battle := _battle(
		[_world.make(&"plainmon", [&"transform"])], [_world.make(&"leafmon", [&"transform"], 30)]
	)
	var own := battle.active(0)
	var foe := battle.active(1)
	_turn(battle)
	assert_object(own.transform).is_same(foe)
	# The foe's Transform copies the copy: it looks as it did.
	assert_object(foe.transform).is_same(own)
	assert_object(foe.looks_like()).is_same(foe.pokemon)
	# Its copy knows Transform: used again, it fails.
	var said := _turn(battle)
	var used := said.find("wg.battle.used")
	assert_int(used).is_greater(-1)
	assert_str(said[used + 1]).is_equal("wg.battle.failed")
	assert_int(said.count("wg.battle.transformed.at_wild")).is_equal(0)


func test_a_target_behind_a_doll_is_not_copied_infiltrator_or_not() -> void:
	for ability: StringName in [&"", &"infiltrator"]:
		var battle := _battle([_world.make(&"plainmon", [&"transform"], 50, {"ability": ability})])
		var foe := battle.active(1)
		foe.add_effect(Substitute.new(battle, foe))
		var said := _turn(battle)
		assert_object(battle.active(0).transform).is_null()
		var used := said.find("wg.battle.used")
		assert_int(used).is_greater(-1)
		assert_int(said.count("wg.battle.transformed.at_wild")).is_equal(0)
		assert_int(said.count("wg.battle.failed")).is_equal(0)
		assert_int(_index_of(&"form", battle.active(0))).is_equal(-1)


func test_its_words_go_by_both_sides() -> void:
	var battle := _battle([], [_world.make(&"leafmon", [&"transform"], 30)], &"trainer")
	battle.active(0).stages[&"speed"] = -6
	battle.choose(WgBattleChoice.use(1))
	var said := World.said(battle.play_turn())
	assert_int(said.count("wg.battle.transformed.foe")).is_equal(1)
	assert_object(battle.active(1).transform).is_same(battle.active(0))


func test_a_typeless_target_gives_normal_and_an_added_type_stays_its_own() -> void:
	var battle := _battle()
	var own := battle.active(0)
	var foe := battle.active(1)
	foe.types.clear()
	own.add_type(&"ghost")
	_turn(battle)
	assert_array(own.types).is_equal([&"normal", &"ghost"])
	var other := _battle()
	var copier := other.active(0)
	other.active(1).add_type(&"ghost")
	_turn(other)
	assert_array(copier.types).is_equal([&"grass"])
	assert_str(copier.added_type).is_equal("")


func test_it_copies_a_suppressed_ability_as_its_own() -> void:
	var battle := _battle()
	var foe := battle.active(1)
	foe.add_effect(Suppressed.new())
	assert_str(foe.ability).is_equal("")
	_turn(battle)
	assert_str(battle.active(0).ability).is_equal("overgrow")


func test_leaving_the_field_gives_its_own_self_back() -> void:
	var battle := _battle(
		[_world.make(&"plainmon", [&"transform", &"tackle"]), _world.make(&"aquamon")]
	)
	var own := battle.active(0)
	var own_moves := own.moves
	var basis := own.basis(&"attack")
	own.add_type(&"ghost")
	_turn(battle)
	assert_array(own.types).is_equal([&"grass", &"ghost"])
	assert_object(own.transform).is_not_null()
	battle.choose(WgBattleChoice.switch_to(1))
	_events = battle.play_turn()
	assert_object(own.transform).is_null()
	assert_array(own.types).is_equal([&"normal"])
	assert_str(own.ability).is_equal("")
	assert_int(own.basis(&"attack")).is_equal(basis)
	assert_array(own.moves).is_equal(own_moves)
	assert_object(own.looks_like()).is_same(own.pokemon)
	# Its own picture kept for its next time out, after its recall.
	var recall := _index_of(&"recall", own)
	var back := _index_of(&"form", own)
	assert_int(recall).is_greater(-1)
	assert_int(back).is_greater(recall)
	assert_object(_events[back].values["look"]).is_same(own.pokemon)


func test_one_not_transformed_leaves_with_no_picture_change() -> void:
	var battle := _battle([_world.make(&"plainmon"), _world.make(&"aquamon")])
	var own := battle.active(0)
	battle.choose(WgBattleChoice.switch_to(1))
	_events = battle.play_turn()
	assert_int(_index_of(&"recall", own)).is_greater(-1)
	assert_int(_index_of(&"form", own)).is_equal(-1)


func test_fainting_gives_its_own_self_back() -> void:
	var battle := _battle(
		[
			_world.make(&"plainmon", [&"transform"], 50, {"ability": &"keen_eye"}),
			_world.make(&"aquamon")
		],
		[_world.make(&"leafmon", [&"tackle"], 30, {"ability": &"overgrow"})]
	)
	var own := battle.active(0)
	own.add_type(&"fire")
	_turn(battle)
	assert_object(own.transform).is_not_null()
	own.hp = 1
	battle.active(1).stages[&"speed"] = 6
	var said := _turn(battle)
	assert_bool(own.is_alive()).is_false()
	assert_object(own.transform).is_null()
	assert_array(own.types).is_equal([&"normal"])
	assert_str(own.ability).is_equal("keen_eye")
	var faint := said.find("faint plainmon")
	assert_int(faint).is_greater(-1)


func test_the_battle_writes_back_its_own_moves_pp() -> void:
	var battle := _battle(
		[_world.make(&"plainmon", [&"transform", &"tackle"])],
		[_world.make(&"leafmon", [&"tackle"], 30)]
	)
	var own := battle.active(0)
	_turn(battle)
	_turn(battle)
	assert_int(own.moves[0].pp).is_equal(4)
	own.write_back()
	var pps: Array = own.pokemon.moves.map(func(slot: WgMoveSlot) -> int: return slot.pp)
	assert_array(pps).is_equal([9, 10])


func test_a_level_or_a_move_learnt_while_transformed_keeps_the_copy() -> void:
	var battle := _battle()
	var own := battle.active(0)
	_turn(battle)
	var copied := own.basis(&"attack")
	own.pokemon.level = 60
	own.refresh()
	assert_int(own.level).is_equal(60)
	assert_int(own.basis(&"attack")).is_equal(copied)
	own.change_form(0)
	assert_int(own.basis(&"attack")).is_equal(copied)
	own.pokemon.moves.append(WgMoveSlot.of(&"ember", 10))
	own.refresh_moves()
	assert_int(own.moves.size()).is_equal(2)
	(
		assert_array(own.own_moves().map(func(slot: WgMoveSlot) -> StringName: return slot.move))
		. is_equal([&"transform", &"tackle", &"ember"])
	)
	own.untransform()
	assert_int(own.basis(&"attack")).is_equal(own.pokemon.stat(&"attack"))
	assert_int(own.moves.size()).is_equal(3)


func test_it_takes_its_target_s_gender() -> void:
	var male := _world.make(&"plainmon", [&"transform"])
	male.gender = WgPokemon.Gender.MALE
	var female := _world.make(&"leafmon", [&"attract"], 30)
	female.gender = WgPokemon.Gender.FEMALE
	var battle := _battle([male], [female])
	var own := battle.active(0)
	assert_bool(AttractMove.may_love(own, battle.active(1))).is_true()
	_turn(battle)
	assert_int(own.gender()).is_equal(WgPokemon.Gender.FEMALE)
	# The foe's Attract on its like fails.
	var said := _turn(battle)
	assert_int(said.count("wg.battle.attract.fell")).is_equal(0)
	assert_object(own.effect(&"attract")).is_null()
	# Its bar says so too.
	var bar := WgBattleBar.new()
	var label := Label.new()
	label.name = "Gender"
	bar.add_child(label)
	bar.battler = own
	bar.refresh()
	assert_str(label.text).is_equal(bar.female_text)
	bar.free()


func test_a_doll_s_own_picture_is_the_copy_s() -> void:
	var battle := _battle()
	var own := battle.active(0)
	_turn(battle)
	var event := Substitute.picture(own, false)
	assert_object(event.values["look"]).is_same(battle.active(1).pokemon)


func test_the_screen_reads_the_look_an_event_kept() -> void:
	var battle := _battle()
	var own := battle.active(0)
	var foe := battle.active(1)
	var own_back := ImageTexture.create_from_image(Image.create(2, 2, false, Image.FORMAT_RGBA8))
	var foe_back := ImageTexture.create_from_image(Image.create(4, 4, false, Image.FORMAT_RGBA8))
	own.pokemon.form_data().pictures[&"back"] = own_back
	foe.pokemon.form_data().pictures[&"back"] = foe_back
	var before := own.look_values()
	_turn(battle)
	var screen := WgBattleScreen.new()
	screen.battle = battle
	assert_object(Pictures.picture(screen, own)).is_same(foe_back)
	assert_object(Pictures.picture(screen, own, false, before)).is_same(own_back)
	# Shown after it is its own self again, the copy's picture all the same.
	own.untransform()
	Pictures.change_form(screen, _forms()[0])
	assert_object(screen._textures[own]).is_same(foe_back)
	screen.free()


func test_its_species_moves_items_and_cry_are_its_target_s() -> void:
	var battle := _battle()
	var own := battle.active(0)
	var foe := battle.active(1)
	battle.config.one_species_moves["water_gun"] = "leafmon"
	battle.config.held_by_species["leafmon"] = ["light_ball"]
	own.held_item = &"light_ball"
	assert_bool(BattleItems.can_lose(battle, own, foe)).is_true()
	_turn(battle)
	var copied := _forms()[0]
	assert_bool(BattleItems.can_lose(battle, own, foe)).is_false()
	# Water Gun, the target's species' own, works.
	var said := _turn(battle)
	assert_int(said.count("wg.battle.failed")).is_equal(0)
	assert_int(foe.hp).is_less(foe.max_hp)
	var screen := WgBattleScreen.new()
	var audio := FakeAudio.new(
		_world.paths, _world.logger, _world.config, _world.species, _world.root
	)
	screen.audio = audio
	screen.battle = battle
	# Its own cry till the screen shows the copy (sent out before it).
	screen._cry(own)
	Pictures.change_form(screen, copied)
	screen._cry(own)
	assert_array(audio.cries).is_equal(["plainmon 0", "leafmon 0"])
	screen.free()


func test_a_copy_s_picture_shows_its_doll_unless_its_own_move_shows_it() -> void:
	var battle := _battle()
	var own := battle.active(0)
	assert_str(BattleTransform.look(own).what).is_equal("")
	var doll := Substitute.new(battle, own)
	own.add_effect(doll)
	assert_str(BattleTransform.look(own).what).is_equal("substitute")
	doll.own_shown = true
	assert_str(BattleTransform.look(own).what).is_equal("")


func test_it_copies_its_target_s_form_as_it_is_in_the_battle() -> void:
	var school := _world.make(&"schoolmon", [&"water_gun"], 30)
	var battle := _battle([], [school])
	var own := battle.active(0)
	var foe := battle.active(1)
	foe.change_form(1)
	var forms := school.species_data().forms
	var solo := ImageTexture.create_from_image(Image.create(2, 2, false, Image.FORMAT_RGBA8))
	var schooling := ImageTexture.create_from_image(Image.create(4, 4, false, Image.FORMAT_RGBA8))
	forms[0].pictures[&"back"] = solo
	forms[1].pictures[&"back"] = schooling
	battle.config.one_species_moves["water_gun"] = "schoolmon/1"
	_turn(battle)
	assert_object(own.form_data()).is_same(forms[1])
	assert_object(own.picture(&"back")).is_same(schooling)
	assert_int(school.form).is_equal(0)
	var screen := WgBattleScreen.new()
	screen.battle = battle
	assert_object(Pictures.picture(screen, own, false, own.look_values())).is_same(schooling)
	assert_int(school.form).is_equal(0)
	var audio := FakeAudio.new(
		_world.paths, _world.logger, _world.config, _world.species, _world.root
	)
	screen.audio = audio
	Pictures.change_form(screen, _forms()[0])
	screen._cry(own)
	# A form event without a look: its own cry again.
	Pictures.change_form(screen, WgBattleEvent.of(&"form", own))
	screen._cry(own)
	assert_array(audio.cries).is_equal(["schoolmon 1", "plainmon 0"])
	screen.free()
	# The form's own Water Gun works.
	var said := _turn(battle)
	assert_int(said.count("wg.battle.failed")).is_equal(0)
	assert_int(foe.hp).is_less(foe.max_hp)


func test_a_copied_form_change_is_the_copy_s_its_own_form_kept() -> void:
	var school := _world.make(&"schoolmon", [&"water_gun"], 30, {"ability": &"schooling"})
	var battle := _battle([], [school])
	var own := battle.active(0)
	var foe := battle.active(1)
	assert_int(foe.form).is_equal(1)
	var forms := school.species_data().forms
	_turn(battle)
	assert_int(own.look_form()).is_equal(1)
	assert_str(own.ability).is_equal("schooling")
	# Schooled as its target: no new school at the turn's end.
	assert_int(World.said(_events).count("wg.battle.schooling")).is_equal(0)
	own.hp = 1
	BattleField.ability_of(battle, own).on_end_turn_event(battle)
	assert_int(own.look_form()).is_equal(0)
	assert_object(own.form_data()).is_same(forms[0])
	assert_array(own.types).is_equal([&"water"])
	assert_int(own.form).is_equal(0)
	own.untransform()
	assert_int(own.form).is_equal(0)
	assert_array(own.types).is_equal([&"normal"])


func test_copied_battle_bond_and_as_one_read_the_copy_s_form() -> void:
	var school := _world.make(&"schoolmon", [&"water_gun"], 30, {"ability": &"battle_bond"})
	var battle := _battle([], [school])
	var own := battle.active(0)
	_turn(battle)
	var bond := BattleField.ability_of(battle, own)
	# Its target's species has a form 1, its own none.
	assert_bool(bond.call(&"_bonds", battle)).is_true()
	own.change_form(1)
	assert_bool(bond.call(&"_bonds", battle)).is_false()
	bond.call(&"_spend")
	assert_int(own.look_form()).is_equal(0)
	own.ability = &"as_one"
	own.change_form(1)
	assert_str(BattleField.ability_of(battle, own).call(&"boosted")).is_equal("attack")


func test_imposter_copies_the_foe_opposite_as_it_comes_in_at_the_start() -> void:
	var battle := _world.battle(
		[_world.make(&"plainmon", [&"tackle"], 50, {"ability": &"imposter"})],
		[_world.make(&"leafmon", [&"tackle"], 30)]
	)
	_events = battle.start()
	var said := World.said(_events)
	var own := battle.active(0)
	assert_object(own.transform).is_same(battle.active(1))
	var sent := said.rfind("send_out plainmon")
	assert_int(sent).is_greater(said.find("send_out leafmon"))
	var banner := said.find("ability plainmon")
	assert_int(banner).is_greater(sent)
	assert_int(_index_of(&"form", own)).is_greater(banner)
	assert_int(said.find("wg.battle.transformed.at_wild")).is_greater(_index_of(&"form", own))


func test_imposter_copies_the_foe_opposite_as_it_comes_even_behind_a_doll() -> void:
	var battle := _battle(
		[
			_world.make(&"plainmon"),
			_world.make(&"plainmon", [&"tackle"], 50, {"ability": &"imposter"})
		]
	)
	var foe := battle.active(1)
	foe.add_effect(Substitute.new(battle, foe))
	var ditto: WgBattler = battle.sides[0][1]
	var first: WgBattler = battle.sides[0][0]
	# Another coming in: nothing for the holder.
	var other := Imposter.new()
	other.holder = first
	other.on_switch_event(battle, first, ditto)
	assert_bool(first.is_transformed()).is_false()
	battle.choose(WgBattleChoice.switch_to(1))
	var said := World.said(battle.play_turn())
	assert_object(ditto.transform).is_same(foe)
	var banner := said.find("ability plainmon")
	assert_int(banner).is_greater(-1)
	assert_int(said.find("wg.battle.transformed.at_wild")).is_greater(banner)
	assert_str(ditto.ability).is_equal("overgrow")
	# Transformed already: nothing more.
	var effect := Imposter.new()
	effect.holder = ditto
	effect.on_switch_event(battle, null, ditto)
	assert_object(ditto.transform).is_same(foe)
	# Leaving, its own self (its own moves) and not copied again; a fainted
	# foe opposite gives nothing.
	battle.choose(WgBattleChoice.switch_to(0))
	battle.play_turn()
	assert_bool(ditto.is_transformed()).is_false()
	(
		assert_array(ditto.moves.map(func(slot: WgMoveSlot) -> StringName: return slot.move))
		. is_equal([&"tackle"])
	)
	foe.hp = 0
	other.on_switch_event(battle, null, first)
	assert_bool(first.is_transformed()).is_false()
	foe.hp = foe.max_hp
	other.on_switch_event(battle, null, first)
	assert_bool(first.is_transformed()).is_true()


func test_imposter_with_no_foe_opposite_does_nothing() -> void:
	var setup := WgBattleSetup.wild(
		[
			_world.make(&"plainmon"),
			_world.make(&"plainmon", [&"tackle"], 50, {"ability": &"imposter"})
		],
		[_world.make(&"leafmon")]
	)
	setup.double = true
	var battle := _world.battles.create(setup)
	battle.seed_all(1)
	var said := World.said(battle.start())
	var ditto: WgBattler = battle.sides[0][1]
	assert_int(ditto.position).is_equal(1)
	assert_object(ditto.transform).is_null()
	assert_array(said).not_contains(["ability plainmon"])


class FakeAudio:
	extends WgAudioService

	var cries: Array[String] = []

	func cry(species: StringName, form := 0, _volume := 1.0, _force := false) -> bool:
		cries.append("%s %d" % [species, form])
		return true
