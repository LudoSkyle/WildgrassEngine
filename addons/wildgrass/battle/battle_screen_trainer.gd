## A trainer on the battle screen (feature 33, step 7c), as the
## reference's: its picture where its Pokémon will stand, sliding in as the
## battle starts, out before its first Pokémon, back at the end; its
## musics; the party balls of both sides while the player chooses. Each
## takes the screen.
extends RefCounted

const _BattleTrainer := preload("res://addons/wildgrass/battle/battle_trainer.gd")
const _ScreenParty := preload("res://addons/wildgrass/battle/battle_screen_party.gd")

## The picture's slides, in seconds: in as the wild Pokémon's, out and back.
const SLIDE_IN := 0.8
const SLIDE := 0.4
## Out of the screen to the left (in) and to the right (out, back).
const OFF := 320.0
## The party balls: where each side's first is, the space between two, the
## size of one.
const BALLS: Array[Vector2] = [Vector2(190, 132), Vector2(20, 56)]
const BALL_STEP := 12.0
const BALL_RADIUS := 4.0
const BALL_COLORS: Dictionary[StringName, Color] = {
	&"none": Color(0.3, 0.3, 0.3, 0.5),
	&"fainted": Color(0.45, 0.45, 0.45),
	&"status": Color(0.95, 0.6, 0.2),
	&"fine": Color(0.9, 0.2, 0.2),
}


## Shows each trainer's picture, hidden, where its Pokémon will stand.
static func setup(screen: WgBattleScreen) -> void:
	var trainers := screen.battle.setup.trainers
	for index in screen.trainer_pictures.size():
		var sprite := _sprite(screen, index)
		if sprite == null:
			continue
		sprite.visible = false
		var texture := trainers[index].picture if index < trainers.size() else null
		sprite.texture = texture
		sprite.centered = false
		var size := texture.get_size() if texture != null else Vector2.ZERO
		sprite.offset = Vector2(-size.x / 2.0, -size.y)


## Plays the pictures' move `what`, all together: `in`, from the left,
## black, then shown; `out`, to the right; `back`, from the right. One
## trainer stands where a single battle's foe does; two (step 8), each
## where its Pokémon will (the screen's `double_anchors`).
static func move(screen: WgBattleScreen, what: StringName) -> void:
	var sprites: Array[Sprite2D] = []
	var anchors: Array[Vector2] = []
	var two := screen.battle.setup.trainers.size() > 1
	for index in screen.trainer_pictures.size():
		var sprite := _sprite(screen, index)
		if sprite != null and sprite.texture != null:
			sprites.append(sprite)
			anchors.append(screen._anchor(1 + 2 * index) if two else WgBattleScreen.ANCHORS[1])
	if sprites.is_empty():
		return
	var place := func(shift: Vector2) -> void:
		for at in sprites.size():
			sprites[at].position = anchors[at] + shift
	for sprite in sprites:
		sprite.visible = true
		sprite.modulate = Color.BLACK if what == &"in" else Color.WHITE
	match what:
		&"in":
			await screen._animate(
				SLIDE_IN, func(t: float) -> void: place.call(Vector2(-OFF * (1.0 - t), 0.0))
			)
			for sprite in sprites:
				sprite.modulate = Color.WHITE
		&"out":
			await screen._animate(SLIDE, func(t: float) -> void: place.call(Vector2(OFF * t, 0.0)))
			for sprite in sprites:
				sprite.visible = false
		&"back":
			await screen._animate(
				SLIDE, func(t: float) -> void: place.call(Vector2(OFF * (1.0 - t), 0.0))
			)


## "{title} {name} is about to send in {pokemon}. Will you switch your
## Pokémon?": yes opens the party, which may be cancelled; the answer goes
## to the logic, the question asked again while it refuses it.
static func offer(screen: WgBattleScreen) -> void:
	var battle := screen.battle
	var trainer := _BattleTrainer.trainer_of(battle, battle.offered)
	var values := {"title": trainer.title, "name": trainer.name, "pokemon": battle.offered.name()}
	var index := -1
	var yes := (
		screen.dialogue != null
		and await screen.dialogue.confirm(
			screen.switch_offer_text, {"values": screen._labels(values)}
		)
	)
	# The question's box closes before the screen as the game quits.
	if not await _ScreenParty.back(screen):
		return
	if yes:
		index = await _ScreenParty.party(screen, false)
	if not screen._freed:
		await screen._play(battle.replace(index))


## The music once the player won: the trainer's `won_music`, else the
## `trainer_victory` role; with no trainer (a wild Pokémon, one caught),
## `wild_victory`.
static func victory_music(screen: WgBattleScreen) -> void:
	if screen.audio == null:
		return
	var trainer := _first(screen.battle)
	if trainer == null:
		screen.audio.play(&"wild_victory")
	elif not trainer.won_music.is_empty():
		screen.audio.play_music(trainer.won_music)
	else:
		screen.audio.play(&"trainer_victory")


## The music once the player lost: the trainer's `lost_music`; none, the
## battle's goes on, as the reference's.
static func lost_music(screen: WgBattleScreen) -> void:
	var trainer := _first(screen.battle)
	if screen.audio != null and trainer != null and not trainer.lost_music.is_empty():
		screen.audio.play_music(trainer.lost_music)


## Shows the party balls of both sides (`shown`), in a trainer's battle
## only, or hides them.
static func balls(screen: WgBattleScreen, shown: bool) -> void:
	if not _BattleTrainer.has_trainer(screen.battle):
		return
	var drawn := screen.get_node_or_null(^"PartyBalls") as Control
	if drawn == null:
		drawn = Control.new()
		drawn.name = &"PartyBalls"
		drawn.mouse_filter = Control.MOUSE_FILTER_IGNORE
		drawn.draw.connect(func() -> void: _draw_balls(screen, drawn))
		screen.add_child(drawn)
	drawn.visible = shown
	drawn.queue_redraw()


## What each of the six balls of `side` shows: `none` (no Pokémon, or an
## egg), `fainted`, `status`, `fine`.
static func ball_states(battle: WgBattle, side: int) -> Array[StringName]:
	var states: Array[StringName] = []
	for battler: WgBattler in battle.sides[side]:
		if states.size() == 6:
			break
		# The player's own, not the ally's (step 8).
		if side == 0 and battler.trainer_index != 0:
			continue
		if battler.pokemon.is_egg():
			states.append(&"none")
		elif not battler.is_alive():
			states.append(&"fainted")
		elif not battler.status.is_empty():
			states.append(&"status")
		else:
			states.append(&"fine")
	while states.size() < 6:
		states.append(&"none")
	return states


static func _draw_balls(screen: WgBattleScreen, drawn: Control) -> void:
	for side in 2:
		var states := ball_states(screen.battle, side)
		for at in states.size():
			var centre := BALLS[side] + Vector2(BALL_STEP * at, 0.0)
			drawn.draw_circle(centre, BALL_RADIUS, BALL_COLORS[states[at]])


static func _sprite(screen: WgBattleScreen, index: int) -> Sprite2D:
	var path: NodePath = (
		screen.trainer_pictures[index] if index < screen.trainer_pictures.size() else ^""
	)
	return screen.get_node_or_null(path) as Sprite2D if not path.is_empty() else null


## The first trainer, its musics the battle's (step 8: two trainers, the
## first's); null in a wild battle.
static func _first(battle: WgBattle) -> WgTrainer:
	return battle.setup.trainers[0] if _BattleTrainer.has_trainer(battle) else null
