## The world of Studio's transitions' tests (feature 33, step 9): a battle
## screen's world, Studio's look, each transition's pictures in its
## interface folder, the transition's scene.
extends RefCounted

const World := preload("res://tests/support/battle_screen_world.gd")
const StudioBattleLook := preload("res://tests/support/studio_battle_look.gd")
const Look := preload("res://addons/wildgrass/studio/look/studio_look.gd")
const SCENE := "res://addons/wildgrass/studio/look/studio_battle_transition.tscn"

var world: World


func _init(suite: GdUnitTestSuite) -> void:
	world = World.new(suite)
	StudioBattleLook.prepare(world)
	var folder := world.sandbox.root + "graphics/interface/transitions/"
	DirAccess.make_dir_recursive_absolute(folder)
	Image.create(200, 45, false, Image.FORMAT_RGBA8).save_png(folder + "rby_wild.png")
	# Each sheet its own cells: 20 × 20, 40 × 30, 64 × 48, 80 × 60.
	for sheet: Array in [
		["gold_wild", 200, 60],
		["crystal_wild", 400, 90],
		["heartgold_soulsilver_wild", 640, 144],
		["heartgold_soulsilver_cave_wild", 800, 180],
	]:
		Image.create(sheet[1], sheet[2], false, Image.FORMAT_RGBA8).save_png(
			folder + sheet[0] + ".png"
		)
	for step in 6:
		Image.create(32, 32 + step, false, Image.FORMAT_RGBA8).save_png(
			folder + "black_out%02d.png" % step
		)
	# The first games' trainer one: 4 × 2 cells, each its time to go black
	# in its red, then its green.
	var cells := Image.create(4, 2, false, Image.FORMAT_RGB8)
	cells.fill(Color8(255, 0, 0))
	cells.set_pixel(0, 0, Color8(0, 0, 0))
	cells.set_pixel(1, 0, Color8(128, 0, 0))
	cells.set_pixel(2, 0, Color8(128, 255, 0))
	cells.set_pixel(3, 0, Color8(64, 0, 0))
	cells.save_png(folder + "rby_trainer.png")
	Image.create(320, 240, false, Image.FORMAT_RGBA8).save_png(folder + "black_screen.png")
	Image.create(320, 320, false, Image.FORMAT_RGBA8).save_png(folder + "pokeball_gold.png")
	Image.create(80, 60, false, Image.FORMAT_RGBA8).save_png(folder + "vs_white.png")
	Image.create(80, 60, false, Image.FORMAT_RGBA8).save_png(folder + "vs_red_crossed.png")
	for rocket: Array in [
		["hgss_bg_1", 512, 384], ["hgss_bg_2", 512, 384], ["hgss_strobes", 640, 240]
	]:
		Image.create(rocket[1], rocket[2], false, Image.FORMAT_RGBA8).save_png(
			folder + rocket[0] + ".png"
		)
	Image.create(512, 384, false, Image.FORMAT_RGBA8).save_png(folder + "ruby_saphir_wild.png")
	Image.create(512, 512, false, Image.FORMAT_RGBA8).save_png(folder + "diamant_perle_wild.png")
	# Diamond's cells 320 × 240, the fourth games' 160 × 120.
	for sheet: String in ["diamant_perle_trainer_01", "diamant_perle_trainer_02"]:
		Image.create(960, 960, false, Image.FORMAT_RGBA8).save_png(folder + sheet + ".png")
	for sheet: String in ["heartgold_soulsilver_trainer_01", "heartgold_soulsilver_trainer_02"]:
		Image.create(480, 480, false, Image.FORMAT_RGBA8).save_png(folder + sheet + ".png")
	for shaded: Array in [
		["ruby_saphir_trainer", 512, 384],
		["battle_frontier_vertical", 384, 576],
		["battle_frontier_horizontal", 640, 384],
	]:
		Image.create(shaded[1], shaded[2], false, Image.FORMAT_RGBA8).save_png(
			folder + shaded[0] + ".png"
		)
	for sea: Array in [
		["heartgold_soulsilver_sea_wild_01", 320, 240],
		["heartgold_soulsilver_sea_wild_02", 160, 160],
		["diamant_perle_sea_wild", 512, 512],
	]:
		Image.create(sea[1], sea[2], false, Image.FORMAT_RGBA8).save_png(folder + sea[0] + ".png")
	world.screens.set_scene(&"battle_transition", SCENE)


func free_all() -> void:
	world.root.free()
	world.cleanup()


## A transition's picture as the look reads it.
func picture(picture_name: String) -> Texture2D:
	var look := world.config.get_config(&"look") as WgStudioLookConfig
	return Look.picture(look, look.interface_folder, picture_name)


## The transition opened for a battle of `kind` whose id is `id`, against
## `trainer` if any.
func opened(kind: StringName, id: int, trainer: WgTrainer = null) -> WgStudioBattleTransition:
	var battle := world.wild(world.make(&"flamon", [&"tackle"], 5))
	battle.setup.kind = kind
	if trainer != null:
		battle.setup.trainers.append(trainer)
	battle.setup.transition = id
	return world.screens.open(&"battle_transition", {"battle": battle}) as WgStudioBattleTransition


## The transition's veil, its colour with its alpha.
static func veil(transition: WgBattleTransition) -> Color:
	var shown := transition.get_node(transition.veil) as ColorRect
	return Color(shown.color, shown.color.a * shown.modulate.a)
