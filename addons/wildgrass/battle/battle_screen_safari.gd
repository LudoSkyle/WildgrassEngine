## A Safari battle on the battle screen (feature 53): the menu of BALL,
## BAIT, MUD and RUN, the keys of the last item and of the player's bars
## saying how many balls are left, the Bait and the Mud flying from the
## player's hand. Each takes the screen; it holds nothing.
extends RefCounted

const _ScreenBars := preload("res://addons/wildgrass/battle/battle_screen_bars.gd")
const _ScreenChoice := preload("res://addons/wildgrass/battle/battle_screen_choice.gd")
const _ScreenIntro := preload("res://addons/wildgrass/battle/battle_screen_intro.gd")
const _ScreenLastItem := preload("res://addons/wildgrass/battle/battle_screen_last_item.gd")
const _ScreenTrainer := preload("res://addons/wildgrass/battle/battle_screen_trainer.gd")

## What the menu picks to say how many balls are left.
const COUNTED := 4
## The Bait's or the Mud's flight, as the reference's: in an arc `ARC` high,
## from `HAND` off the feet of the player's picture to `HIT` over the
## Pokémon's; then still.
const FLIGHT := 0.5
const ARC := 64.0
const HAND := Vector2(-40, -40)
const HIT := Vector2(0, -8)
const AFTER := 0.4
## The plain round shape thrown when the game gives no picture.
const RADIUS := 5.0
const COLORS: Dictionary[StringName, Color] = {
	&"bait": Color(0.86, 0.36, 0.28),
	&"mud": Color(0.45, 0.32, 0.18),
}


## The player chooses until they threw something or the battle is over.
static func choose(screen: WgBattleScreen) -> void:
	var battle := screen.battle
	_ScreenTrainer.balls(screen, true)
	_ScreenBars.choosing(screen)
	while not screen._freed and not battle.is_over() and not battle.has_chosen():
		var chosen: int = await _ScreenChoice._menu(screen, screen.player)
		if chosen == -1:
			continue
		if chosen == COUNTED:
			await _count(screen)
			continue
		await screen._way_out(screen.menu)
		screen._node(screen.menu).visible = false
		screen._node(screen.prompt).visible = false
		_ScreenTrainer.balls(screen, false)
		var choice := WgBattleChoice.run()
		match chosen:
			0:
				choice = WgBattleChoice.use_item(ball_of(battle))
			1:
				choice = WgBattleChoice.bait()
			2:
				choice = WgBattleChoice.mud()
		await screen._play(battle.choose(choice))


## The item a Safari battle throws.
static func ball_of(battle: WgBattle) -> StringName:
	return StringName(battle.procedures.safari_config().ball)


## The keys a Safari battle takes for itself: on its menu, the last item's
## and the player's bars'; true if it took `event`.
static func input(screen: WgBattleScreen, event: InputEvent) -> bool:
	if not screen.battle.setup.safari or screen.phase != &"menu":
		return false
	if not (_ScreenLastItem._key(screen, event) or _ScreenChoice._bars_key(screen, event)):
		return false
	screen.picked.emit(COUNTED)
	return true


## "You have {count} Safari Balls left!", or none.
static func _count(screen: WgBattleScreen) -> void:
	var bag := screen.battle.procedures.bag
	var count := bag.count(ball_of(screen.battle)) if bag != null else 0
	if count <= 0:
		await screen.say(screen._label("wg.battle.safari.no_balls"))
		return
	await screen.say(screen._label("wg.battle.safari.balls_left", {"count": count}))


## The Bait or the Mud (`event`'s `what`) thrown at the Pokémon, the
## player's picture playing its throw's frames, then back on its first.
static func throw(screen: WgBattleScreen, event: WgBattleEvent) -> void:
	var setup := screen.battle.setup
	var thrown := _Thrown.new()
	thrown.color = COLORS[event.what]
	thrown.texture = setup.bait_picture if event.what == &"bait" else setup.mud_picture
	thrown.vframes = _ScreenIntro.frames(thrown.texture)
	screen.add_child(thrown)
	screen.move_child(thrown, screen._node(screen.ball).get_index())
	var hand := screen.get_node_or_null(screen.player_sprite) as Sprite2D
	var pictured := hand != null and hand.texture != null
	var frames := hand.vframes if pictured else 1
	var from := (hand.position if pictured else screen._anchor(0)) + HAND
	var to := screen._anchor(screen._slot_of(event.battler)) + HIT
	var seconds := maxf(FLIGHT, _ScreenIntro.FRAME * (frames + 1) if frames > 1 else 0.0)
	screen._sound(&"send_out")
	await screen._animate(
		seconds,
		func(t: float) -> void:
			var passed := t * seconds
			var way := minf(passed / FLIGHT, 1.0)
			var lift := ARC * (1.0 - pow(2.0 * way - 1.0, 2.0))
			thrown.position = from.lerp(to, way) - Vector2(0.0, lift)
			thrown.frame = int(way * (thrown.vframes - 1) + _ScreenIntro.EPSILON)
			if frames > 1:
				hand.frame = mini(
					1 + int(passed / _ScreenIntro.FRAME + _ScreenIntro.EPSILON), frames - 1
				)
	)
	if screen._freed:
		return
	if frames > 1:
		hand.frame = 0
	await screen._wait(AFTER)
	if not screen._freed:
		thrown.queue_free()


## What flies: its picture, else a plain round shape of its colour.
class _Thrown:
	extends Sprite2D
	var color := Color.WHITE

	func _draw() -> void:
		if texture == null:
			draw_circle(Vector2.ZERO, RADIUS, color)
