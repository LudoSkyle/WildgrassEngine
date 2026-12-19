extends GdUnitTestSuite

# A Pokémon out of reach hidden on the battle screen (feature 33, step 5),
# as the reference's: its picture unseen from a `reach` event `out` till
# one `back`, its bar kept; fainting hidden, it stays unseen. The battle's
# side: out_of_reach_test.gd.

const World := preload("res://tests/support/battle_screen_world.gd")

var _world: World


func before_test() -> void:
	_world = World.new(self)


func after_test() -> void:
	_world.root.free()
	_world.cleanup()


## The screen of a wild battle, started, its foe shown in its slot.
func _screen() -> WgBattleScreen:
	_world.add_party([_world.make(&"plainmon", [&"tackle"], 50)])
	var battle := _world.wild(_world.make(&"flamon", [&"tackle"], 5))
	battle.start()
	var screen := _world.screens.open(&"battle", {"battle": battle}) as WgBattleScreen
	var foe := battle.active(1)
	screen._shown[1] = foe
	screen._picture(1).visible = true
	screen._bar(1).show_battler(foe)
	screen._bar(1).shown = true
	return screen


static func _reach(battler: WgBattler, what: StringName) -> WgBattleEvent:
	var event := WgBattleEvent.of(&"reach", battler)
	event.what = what
	return event


func test_out_of_reach_its_picture_is_unseen_till_it_is_back_its_bar_kept() -> void:
	var screen := _screen()
	var foe := screen.battle.active(1)
	var sprite := screen._picture(1)
	await screen._play([_reach(foe, &"out")])
	assert_float(sprite.modulate.a).is_equal(0.0)
	assert_bool(screen._bar(1).shown).is_true()
	await screen._play([_reach(foe, &"back")])
	assert_float(sprite.modulate.a).is_equal(1.0)


func test_one_not_shown_changes_no_picture() -> void:
	var screen := _screen()
	var own := screen.battle.active(0)
	await screen._play([_reach(own, &"out")])
	for slot in 2:
		assert_float(screen._picture(slot).modulate.a).is_equal(1.0)


func test_fainting_hidden_it_stays_unseen() -> void:
	var screen := _screen()
	var foe := screen.battle.active(1)
	var sprite := screen._picture(1)
	await screen._play([_reach(foe, &"out")])
	var done := [false]
	var faint := func() -> void:
		await screen._faint(foe)
		done[0] = true
	faint.call()
	var frames := 0
	while not done[0] and frames < 600:
		assert_float(sprite.modulate.a).is_equal(0.0)
		screen.advance(1.0 / 60.0)
		frames += 1
	assert_bool(done[0]).is_true()
	assert_bool(sprite.visible).is_false()
