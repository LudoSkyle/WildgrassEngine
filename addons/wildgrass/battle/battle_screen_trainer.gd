## A trainer on the battle screen (feature 33, steps 7c and 9), as the
## reference's sixth generation: the VS over the field from the screen's
## opening (`WgBattleVs`), each trainer's small artwork sliding in then its
## big one shown, which leaves as the trainers send their first out, the VS
## fading; the big one back at the end. Its transition id other than 0, as
## the reference's first games' instead: no VS, each trainer's picture
## sliding in from the left with the player's from the right, then going
## right as it sends its first out, and back from the right at the end. Its
## musics; the party balls of both sides (`WgBattlePartyBalls`). Each takes
## the screen.
extends RefCounted

const _BattleTrainer := preload("res://addons/wildgrass/battle/battle_trainer.gd")
const _ScreenIntro := preload("res://addons/wildgrass/battle/battle_screen_intro.gd")
const _ScreenParty := preload("res://addons/wildgrass/battle/battle_screen_party.gd")
const _ScreenScript := preload("res://addons/wildgrass/battle/battle_screen_script.gd")

## The screen, as the reference's.
const SCREEN := Vector2(320, 240)
## The small artworks slide in from a quarter of their width left of the
## screen in `SLIDE`; still `HOLD`; then fade as the big ones show in
## `SHOW`.
const SLIDE := 0.6
const HOLD := 0.3
const SHOW := 0.4
## Sending out: the big ones go `BACK` left in `ASIDE` (still till
## `ASIDE_END`), then to `GONE` in `LEAVE`, fading; the VS fades in
## `FADE`.
const BACK := 40.0
const ASIDE := 0.6
const ASIDE_END := 0.8
const LEAVE := 0.4
const GONE := 480.0
const FADE := 8.0 / 60.0
## At the end: after `WAIT`, from where they went to `BACK` left of their
## place in `RETURN`, showing, then to it in `RETURN`.
const WAIT := 0.3
const RETURN := 0.4
## A trainer's `picture` in place of its artworks: its middle on the VS's
## band, `BAND_MIDDLE`, its feet on the box at the lowest; on the box once
## the VS is gone.
const ON_BOX := 188.0
const BAND_MIDDLE := 95.0
## As the first games': where a trainer's picture's feet stand, alone or
## the first of two, or of three, each next `NEXT` from it; it goes right in
## `FIRST_LEAVE`, its width off the screen; it comes back at the end from
## `FIRST_BACK` right of its place in `FIRST_RETURN`, a pixel at a time.
const FIRST_AT := Vector2(242, 108)
const FIRST_AT_TWO := Vector2(202, 103)
const FIRST_AT_THREE := Vector2(160, 103)
const NEXT := Vector2(60, 10)
const FIRST_LEAVE := 0.8
const FIRST_BACK := 160.0
const FIRST_RETURN := 0.5


## In a trainer's battle on the VS, the VS shown and each trainer's
## artworks held: the small ones left of the screen, the big ones at their
## places, unseen. As the first games', no VS, each trainer's picture
## `SLIDE_X` left of its place. None in a wild battle. The party balls
## (`WgBattlePartyBalls`, the screen's `PartyBalls` or the engine's) ready.
static func setup(screen: WgBattleScreen) -> void:
	var drawn := screen.get_node_or_null(^"PartyBalls") as WgBattlePartyBalls
	if drawn == null:
		drawn = WgBattlePartyBalls.new()
		drawn.name = &"PartyBalls"
		screen.add_child(drawn)
	drawn.begin(screen)
	var trainers := screen.battle.setup.trainers
	if not trainers.is_empty() and not _ScreenIntro.on_vs(screen.battle):
		_first_games(screen)
		return
	var vs := screen.get_node_or_null(screen.vs) as WgBattleVs
	if vs != null:
		vs.visible = not trainers.is_empty()
		var smalls: Array[Texture2D] = []
		for trainer in trainers:
			smalls.append(_small(trainer))
		vs.hold(smalls)
		for index in vs.smalls.size():
			var small := vs.smalls[index]
			small.position = Vector2(small.offset.x / 2.0, _on_band(trainers[index]))
	var places := positions(trainers.size())
	for index in screen.trainer_pictures.size():
		var sprite := _sprite(screen, index)
		if sprite == null:
			continue
		var trainer := trainers[index] if index < trainers.size() else null
		var texture := _big(trainer)
		sprite.texture = texture
		sprite.visible = texture != null
		sprite.centered = false
		sprite.modulate.a = 0.0
		var size := texture.get_size() if texture != null else Vector2.ZERO
		sprite.offset = Vector2(-size.x / 2.0, -size.y)
		if trainer != null:
			sprite.position = Vector2(places[index], _on_band(trainer))


static func _first_games(screen: WgBattleScreen) -> void:
	var vs := screen.get_node_or_null(screen.vs) as CanvasItem
	if vs != null:
		vs.visible = false
	var trainers := screen.battle.setup.trainers
	var places := first_places(trainers.size())
	for index in places.size():
		var sprite := _sprite(screen, index)
		if sprite == null:
			continue
		var texture := trainers[index].picture
		sprite.texture = texture
		sprite.visible = texture != null
		sprite.centered = false
		sprite.modulate.a = 1.0
		var size := texture.get_size() if texture != null else Vector2.ZERO
		sprite.offset = Vector2(-size.x / 2.0, -size.y)
		sprite.position = places[index] - Vector2(_ScreenIntro.SLIDE_X, 0.0)


## Where the trainers' pictures stand as the first games': one, or two or
## three side by side.
static func first_places(count: int) -> Array[Vector2]:
	if count < 2:
		return [FIRST_AT]
	var first := FIRST_AT_TWO if count == 2 else FIRST_AT_THREE
	var places: Array[Vector2] = []
	for index in mini(count, 3):
		places.append(first + NEXT * index)
	return places


## Where the trainers' pictures stand once back at the end: around the
## `battle` config's `trainer_return`, side by side as the
## first games'; empty when it sets none.
static func return_places(screen: WgBattleScreen, count: int) -> Array[Vector2]:
	var at := screen.battle.config.trainer_return
	var places: Array[Vector2] = []
	if at != Vector2.ZERO:
		for place in first_places(count):
			places.append(place - FIRST_AT + at)
	return places


## Draws the VS at the screen's clock while it shows.
static func update(screen: WgBattleScreen) -> void:
	var vs := screen.get_node_or_null(screen.vs) as WgBattleVs
	if vs != null and vs.visible:
		vs.show_at(screen.clock)


## Where the artworks stand across the screen: one trainer in the middle,
## two at its thirds, three at its quarters.
static func positions(count: int) -> Array[float]:
	var width := int(SCREEN.x)
	var parts := clampi(count, 1, 3) + 1
	var places: Array[float] = []
	for index in range(1, parts):
		places.append(float(index * (width / parts)))
	return places


## Plays the trainers' move `what`, all together: `in`, the small artworks
## sliding in, then the big ones shown; `out`, the big ones aside then
## gone, the VS fading; `back`, the big ones coming back. `speak` and
## `spoken` (step 11): the first's picture comes in to speak and goes
## (`battle_screen_script.gd`).
static func move(screen: WgBattleScreen, what: StringName) -> void:
	if what in [&"speak", &"spoken"]:
		await _ScreenScript.speak(screen, _sprite(screen, 0), what == &"speak")
		return
	if not _ScreenIntro.on_vs(screen.battle):
		await _move_first_games(screen, what)
		return
	var trainers := screen.battle.setup.trainers
	var places := positions(trainers.size())
	var bigs: Array[Sprite2D] = []
	for index in mini(trainers.size(), screen.trainer_pictures.size()):
		bigs.append(_sprite(screen, index))
	var vs := screen.get_node_or_null(screen.vs) as WgBattleVs
	match what:
		&"in":
			await _slide_in(screen, vs, places)
			await screen._animate(
				SHOW,
				func(t: float) -> void:
					for big in bigs:
						if big != null:
							big.modulate.a = t
					if vs != null:
						for small in vs.smalls:
							small.modulate.a = 1.0 - t
			)
		&"out":
			await _move(screen, bigs, places, ASIDE, 0.0, -BACK, 1.0, 1.0)
			await screen._wait(ASIDE_END - ASIDE)
			await _move(screen, bigs, places, LEAVE, -BACK, GONE, 1.0, 0.0)
			if vs != null:
				await screen._animate(FADE, func(t: float) -> void: vs.modulate.a = 1.0 - t)
				vs.visible = false
			_off_band(bigs, trainers)
		&"back":
			_off_band(bigs, trainers)
			var back := return_places(screen, trainers.size())
			if not back.is_empty():
				for index in bigs.size():
					places[index] = back[index].x
					if bigs[index] != null:
						bigs[index].position.y = back[index].y
			await screen._wait(WAIT)
			await _move(screen, bigs, places, RETURN, GONE, -BACK, 0.0, 1.0)
			await _move(screen, bigs, places, RETURN, -BACK, 0.0, 1.0, 1.0)


## `move` as the first games': `in`, the trainers' pictures and the
## player's sliding in; `out`, the trainers' going right, each its width off
## the screen; `back`, coming back from the right.
static func _move_first_games(screen: WgBattleScreen, what: StringName) -> void:
	var places := first_places(screen.battle.setup.trainers.size())
	var shown: Array[Sprite2D] = []
	var at: Array[Vector2] = []
	for index in places.size():
		var sprite := _sprite(screen, index)
		if sprite != null:
			shown.append(sprite)
			at.append(places[index])
	match what:
		&"in":
			await _ScreenIntro.slide_sides(screen, shown, at)
		&"out":
			var from: Array[float] = []
			for sprite in shown:
				from.append(sprite.position.x)
			await screen._animate(
				FIRST_LEAVE,
				func(t: float) -> void:
					for index in shown.size():
						var width := -2.0 * shown[index].offset.x
						shown[index].position.x = lerpf(from[index], SCREEN.x + width, t)
			)
		&"back":
			var back := return_places(screen, places.size())
			if not back.is_empty():
				at = back
				for index in shown.size():
					shown[index].position.y = at[index].y
			await screen._animate(
				FIRST_RETURN,
				func(t: float) -> void:
					for index in shown.size():
						shown[index].position.x = floorf(at[index].x + FIRST_BACK * (1.0 - t))
			)


static func _slide_in(screen: WgBattleScreen, vs: WgBattleVs, places: Array[float]) -> void:
	if vs == null:
		await screen._wait(SLIDE + HOLD)
		return
	var from: Array[float] = []
	for small in vs.smalls:
		from.append(small.position.x)
	await screen._animate(
		SLIDE,
		func(t: float) -> void:
			for index in vs.smalls.size():
				vs.smalls[index].position.x = lerpf(from[index], places[index], t)
	)
	await screen._wait(HOLD)


## Moves the big artworks in `seconds`, from `from` to `to` (each its
## place's shift, `GONE` itself), their alpha from `shown` to `showing`.
static func _move(
	screen: WgBattleScreen,
	bigs: Array[Sprite2D],
	places: Array[float],
	seconds: float,
	from: float,
	to: float,
	shown: float,
	showing: float
) -> void:
	var at := func(index: int, shift: float) -> float:
		return shift if shift == GONE else places[index] + shift
	await screen._animate(
		seconds,
		func(t: float) -> void:
			for index in bigs.size():
				if bigs[index] != null:
					bigs[index].position.x = lerpf(at.call(index, from), at.call(index, to), t)
					bigs[index].modulate.a = lerpf(shown, showing, t)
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


## True if `event` starts the end of a battle won, its turn all played:
## its trainer's picture (coming back: it moves at no other time then), or
## the coins picked up after a wild one. The victory music (`victory_music()`) starts there, as the
## reference's, after every event the turn shows: a heal or a drain after
## the last foe fainted, the experience; with neither, after the last
## event.
static func ends_the_turn(event: WgBattleEvent) -> bool:
	if event.kind == &"trainer":
		return true
	return event.kind == &"message" and event.key == _BattleTrainer.PICKED_UP


## The music once the player won: the trainer's `won_music`, else the one an
## event chose (`battle_won_music`), else the `trainer_victory` role; with no
## trainer (a wild Pokémon, one caught), `wild_victory`.
static func victory_music(screen: WgBattleScreen) -> void:
	if screen.audio == null:
		return
	var trainer := _first(screen.battle)
	var chosen: Dictionary = screen.audio.battle_won_music
	if trainer != null and not trainer.won_music.is_empty():
		screen.audio.play_music(trainer.won_music)
	elif not chosen.is_empty():
		screen.audio.play_music(
			StringName(str(chosen.get("name", ""))),
			float(chosen.get("volume", 1.0)),
			float(chosen.get("pitch", 1.0))
		)
	elif trainer == null:
		screen.audio.play(&"wild_victory")
	else:
		screen.audio.play(&"trainer_victory")


## The music once the player lost: the trainer's `lost_music`; none, the
## battle's goes on, as the reference's.
static func lost_music(screen: WgBattleScreen) -> void:
	var trainer := _first(screen.battle)
	if screen.audio != null and trainer != null and not trainer.lost_music.is_empty():
		screen.audio.play_music(trainer.lost_music)


## The party balls told the player chooses (`shown`) or has chosen.
static func balls(screen: WgBattleScreen, shown: bool) -> void:
	(screen.get_node(^"PartyBalls") as WgBattlePartyBalls).choosing(shown)


## What each of the six balls of `side` shows: `none` (no Pokémon, or an
## egg), `fainted`, `status`, `fine`; the party's in a Safari battle too,
## though it stays out of it.
static func ball_states(battle: WgBattle, side: int) -> Array[StringName]:
	var states: Array[StringName] = []
	var battlers := battle.sides[side]
	if side == 0 and battle.setup.safari:
		battlers = battle.setup.sides[0].map(
			func(pokemon: WgPokemon) -> WgBattler: return WgBattler.of(pokemon, 0, 0)
		)
	for battler: WgBattler in battlers:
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


static func _sprite(screen: WgBattleScreen, index: int) -> Sprite2D:
	var path: NodePath = (
		screen.trainer_pictures[index] if index < screen.trainer_pictures.size() else ^""
	)
	return screen.get_node_or_null(path) as Sprite2D if not path.is_empty() else null


## The first trainer, its musics the battle's (step 8: two trainers, the
## first's); null in a wild battle.
static func _first(battle: WgBattle) -> WgTrainer:
	return battle.setup.trainers[0] if _BattleTrainer.has_trainer(battle) else null


## A trainer's big artwork: its own, else its picture.
static func _big(trainer: WgTrainer) -> Texture2D:
	if trainer == null:
		return null
	return trainer.artwork_big if trainer.artwork_big != null else trainer.picture


## A trainer's small artwork: its own, else its big one.
static func _small(trainer: WgTrainer) -> Texture2D:
	return trainer.artwork_small if trainer.artwork_small != null else _big(trainer)


## Where a trainer's artworks stand over the VS: the screen's foot, or its
## picture in their place in the middle of the band.
static func _on_band(trainer: WgTrainer) -> float:
	var ground := _ground(trainer)
	if ground != ON_BOX or trainer.picture == null:
		return ground
	return minf(BAND_MIDDLE + ceilf(trainer.picture.get_height() / 2.0), ON_BOX)


## The trainers' big artworks where they stand with the VS gone.
static func _off_band(bigs: Array[Sprite2D], trainers: Array[WgTrainer]) -> void:
	for index in bigs.size():
		if bigs[index] != null:
			bigs[index].position.y = _ground(trainers[index])


## Where a trainer's artworks stand: the screen's foot, or on the box for
## its picture in their place.
static func _ground(trainer: WgTrainer) -> float:
	return SCREEN.y if trainer.artwork_big != null or trainer.artwork_small != null else ON_BOX
