extends GdUnitTestSuite

# The forms worn for a while (`WgTemporaryForms`): Shaymin's Sky Forme gone
# out of dawn and day, frozen or fainted; Hoopa Unbound gone once its days
# are; both gone laid in a box, Hoopa's left in the day care; the days left
# and the last day counted kept in the save.

const World := preload("res://tests/support/battle_world.gd")

var _world: World
var _forms: WgTemporaryForms


func before_test() -> void:
	_world = World.new(self)
	for id: StringName in [&"shaymin", &"hoopa", &"tornadus"]:
		var species := WgSpecies.new()
		species.id = id
		species.name = String(id).capitalize()
		for number in 2:
			var form := WgSpeciesForm.new()
			form.form = number
			form.types.assign([&"grass"])
			for stat in WgPokemon.STATS:
				form.base_stats[stat] = 50
			# The second form's HP twice the first's.
			form.base_stats[&"hp"] = 50 * (number + 1)
			form.female_rate = -1.0
			species.forms.append(form)
		_world.species.register(species)
	_forms = _world.services.temporary_forms
	var daytime := _world.services.daytime
	daytime.reset()
	daytime.source = "game"
	daytime.forced_hour = 12.0


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


func _mon(species: StringName, form := 1, days := 0) -> WgPokemon:
	var made := _world.make(species, [&"tackle"], 50, {"form": form})
	made.form_days = days
	return made


func _member(species: StringName, form := 1, days := 0) -> WgPokemon:
	var made := _mon(species, form, days)
	_world.party.add(made)
	return made


## The game's own clock `days` later, the rest as it was, then the minute
## told.
func _days_later(days: int) -> void:
	var daytime := _world.services.daytime
	var saved := daytime.state()
	saved["minutes"] = float(saved["minutes"]) + 1440.0 * days
	daytime.restore(saved)
	_forms.tell_minute()


func test_a_sky_shaymin_of_the_party_is_land_again_out_of_dawn_and_day_its_hp_share_kept() -> void:
	var sky := _member(&"shaymin")
	sky.hp = sky.max_hp() / 2
	var share := float(sky.hp) / sky.max_hp()
	var boxed := _mon(&"shaymin")
	for hour: float in [12.0, 6.8]:
		_world.services.daytime.forced_hour = hour
		_forms.tell_minute()
		assert_int(sky.form).override_failure_message(str(hour)).is_equal(1)
	_world.services.daytime.forced_hour = 19.5
	_forms.tell_minute()
	assert_int(sky.form).is_zero()
	assert_int(sky.hp).is_equal(roundi(share * sky.max_hp()))
	# At night too; one out of the party is left as it is.
	var night := _member(&"shaymin")
	_world.services.daytime.forced_hour = 22.0
	_forms.tell_minute()
	assert_array([night.form, boxed.form]).is_equal([0, 1])


func test_with_the_day_and_night_off_a_sky_shaymin_stays_so_by_night() -> void:
	var sky := _member(&"shaymin")
	_world.services.daytime.forced_hour = 22.0
	var config := _world.services.daytime.config()
	assert_array(Array(config.load_data({"on_flag": "switch_99"}, "test"))).is_empty()
	_forms.tell_minute()
	assert_int(sky.form).is_equal(1)
	assert_array(Array(config.load_data({"on_flag": ""}, "test"))).is_empty()
	_forms.tell_minute()
	assert_int(sky.form).is_zero()


func test_frozen_or_fainted_a_sky_shaymin_of_the_party_is_land_again_at_any_hour() -> void:
	var frozen := _member(&"shaymin")
	frozen.status = &"freeze"
	var fainted := _member(&"shaymin")
	fainted.hp = 0
	var burnt := _member(&"shaymin")
	burnt.status = &"burn"
	var config := _world.services.daytime.config()
	assert_array(Array(config.load_data({"on_flag": "switch_99"}, "test"))).is_empty()
	_forms.tell_minute()
	assert_array([frozen.form, fainted.form, fainted.hp, burnt.form]).is_equal([0, 0, 0, 1])


func test_knocked_out_by_poison_a_sky_shaymin_is_land_again_at_once() -> void:
	_world.party.config().poison_faint_flag = "hard"
	_world.story.set_flag(&"hard")
	var fainting := _member(&"shaymin")
	fainting.hp = 1
	fainting.status = &"poison"
	for _step in 4:
		_world.services.field_steps.step(true)
	assert_array([fainting.hp, fainting.form]).is_equal([0, 0])


func test_hoopa_unbound_is_confined_again_once_its_days_are_gone() -> void:
	var hoopa := _member(&"hoopa", 1, 3)
	var tornadus := _member(&"tornadus", 1)
	# The first day only noted.
	_forms.tell_minute()
	_days_later(1)
	assert_array([hoopa.form, hoopa.form_days]).is_equal([1, 2])
	_days_later(2)
	assert_array([hoopa.form, hoopa.form_days]).is_equal([0, 0])
	# Another species keeps its form, days or none.
	assert_int(tornadus.form).is_equal(1)


func test_4_days_at_most_go_at_once_none_while_time_stands_still() -> void:
	var hoopa := _member(&"hoopa", 1, 9)
	_forms.tell_minute()
	_days_later(10)
	assert_int(hoopa.form_days).is_equal(5)
	_world.services.daytime.paused = true
	_days_later(2)
	assert_array([hoopa.form, hoopa.form_days]).is_equal([1, 5])


func test_an_unbound_hoopa_with_no_day_left_is_confined_at_the_next_day() -> void:
	var hoopa := _member(&"hoopa")
	_forms.tell_minute()
	assert_int(hoopa.form).is_equal(1)
	_days_later(1)
	assert_int(hoopa.form).is_zero()


func test_another_source_of_the_hour_counts_its_days_afresh() -> void:
	# The game's own clock on its first day, the player's calendar decades
	# later.
	var daytime := _world.services.daytime
	daytime.restore({"minutes": 100.0, "source": "game", "tone_set": ""})
	var hoopa := _member(&"hoopa", 1, 1)
	_forms.tell_minute()
	daytime.source = "real"
	_forms.tell_minute()
	assert_int(hoopa.form).is_equal(1)
	assert_dict(_forms.state()).is_equal({"last_day": daytime.days(), "source": "real"})


func test_laid_in_a_box_shaymin_and_hoopa_take_their_first_form_back() -> void:
	var boxes := _world.boxes
	var put := _mon(&"shaymin")
	var stored := _mon(&"hoopa", 1, 2)
	var battle_boxed := _mon(&"hoopa", 1, 2)
	var tornadus := _mon(&"tornadus")
	boxes.config().battle_boxes = 1
	assert_bool(boxes.put(0, 0, put)).is_true()
	assert_int(boxes.store(stored)).is_not_equal(-1)
	assert_bool(boxes.battle_put(0, 0, battle_boxed)).is_true()
	assert_int(boxes.store(tornadus)).is_not_equal(-1)
	assert_array([put.form, stored.form, stored.form_days, battle_boxed.form]).is_equal(
		[0, 0, 0, 0]
	)
	assert_int(tornadus.form).is_equal(1)


func test_left_in_the_day_care_hoopa_is_confined_again_shaymin_stays_sky() -> void:
	var daycare := _world.services.daycare
	daycare.reset()
	var hoopa := _mon(&"hoopa", 1, 2)
	var shaymin := _mon(&"shaymin")
	assert_bool(daycare.store(0, hoopa)).is_true()
	assert_bool(daycare.store(0, shaymin)).is_true()
	assert_array([hoopa.form, hoopa.form_days, shaymin.form]).is_equal([0, 0, 1])


func test_the_days_left_and_the_last_day_counted_are_kept_in_the_save() -> void:
	var hoopa := _mon(&"hoopa", 1, 2)
	var again := WgPokemon.from_data(hoopa.to_data())
	assert_array([again.form, again.form_days]).is_equal([1, 2])
	# An older save, with none: no day left.
	var older := hoopa.to_data()
	older.erase("form_days")
	assert_int(WgPokemon.from_data(older).form_days).is_zero()
	_forms.tell_minute()
	var saved := _forms.state()
	var daytime := _world.services.daytime
	assert_dict(saved).is_equal({"last_day": daytime.days(), "source": "game"})
	_forms.reset()
	assert_dict(_forms.state()).is_equal({"last_day": -1, "source": ""})
	_forms.restore(saved)
	assert_dict(_forms.state()).is_equal(saved)
	assert_bool(_world.services.save.has_part(&"temporary_forms")).is_true()
