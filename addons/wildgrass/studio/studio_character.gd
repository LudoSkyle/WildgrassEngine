# gdlint: disable=max-public-methods
# Studio's script API: each public method is a word Studio's scripts call.
## A character as Studio's scripts see it (feature 22): its cell from its
## map's origin (`x`, `y`), its direction numbered 2, 4, 6, 8 (down, left,
## right, up), how far it shows from its cell and its shadow (Studio's
## screen units, 32 a cell). The Studio layer's; nothing of the engine
## depends on it.
extends "res://addons/wildgrass/studio/studio_character_moves.gd"

const DIRECTIONS: Dictionary[int, Vector2i] = {
	2: Vector2i.DOWN, 4: Vector2i.LEFT, 6: Vector2i.RIGHT, 8: Vector2i.UP
}
## The player's pace climbing, in cells a second: the reference's speed 5,
## a step in 4 frames of 60 a second.
const CLIMB_PACE := 15.0
## Fishing, the player's drawings change each 6 frames of 60 a second, and
## on foot it stands 8 Studio screen units lower, as the reference's.
const FISHING_TICKS := 6
const FISHING_LOWER := 8
## The player's look's Pokémon centre and berry watering states.
const POKECENTER := &"pokecenter"
const WATERING := &"watering"
## The story's value keeping the direction the player faced before a held
## Pokémon centre pose, as the reference's `@prelock_direction`.
const PRELOCK_DIRECTION := &"studio_prelock_direction"
## The reference's map edges a path may go to, and their ways.
const EDGES: Dictionary[String, Vector2i] = {
	"north": Vector2i.UP, "south": Vector2i.DOWN, "east": Vector2i.RIGHT, "west": Vector2i.LEFT
}

const _StudioMaps := preload("res://addons/wildgrass/studio/studio_maps.gd")
const _StudioBattlePlayer := preload("res://addons/wildgrass/studio/studio_battle_player.gd")
const _StudioTileData := preload("res://addons/wildgrass/studio/studio_tile_data.gd")
const _StudioEvents := preload("res://addons/wildgrass/studio/studio_events.gd")
const _StudioPlayerLook := preload("res://addons/wildgrass/studio/studio_player_look.gd")
## How far the dowsing machine finds an invisible event: columns, rows.
const SEARCH_REACH := Vector2i(10, 7)

var x: int:
	get:
		return walker.destination.x - _origin().x
var y: int:
	get:
		return walker.destination.y - _origin().y
## Its height as Studio counts it: its `height` raised, else 1 on the
## ground, its level + 1 on a deck. Under 1, Studio draws it 32 pixels a
## unit higher in its order, under whoever stands on its cell or the one
## above: what lies on the floor (an escalator, a light). It is drawn
## `below` its level's walkers here, whatever cell they stand on: Studio's
## offset put a character two cells above it behind it. Set to 1, a
## character standing is put back on the ground; from 2 up, it is raised to
## it (`WgWalker.height`), its level kept.
var z: int:
	get:
		if walker.below:
			return 0
		return walker.height if walker.height > 0 else walker.level + 1
	set(value):
		walker.below = value < 1
		walker.height = value if value >= 2 else 0
		if value == 1 and walker.level != 0 and not walker.is_moving:
			walker.place_at(walker.cell, 0)
## Set as Studio sets it: at once, whatever fixes its direction.
var direction: int:
	get:
		return DIRECTIONS.find_key(walker.facing) if DIRECTIONS.values().has(walker.facing) else 2
	set(value):
		if DIRECTIONS.has(value):
			walker.facing = DIRECTIONS[value]

## How far it shows from its cell (`offset_screen_x`, `offset_screen_y`) and
## its shadow (`offset_shadow_screen_x`, `offset_shadow_screen_y`), in
## Studio's screen units; set to `null`, 0. An event's start from its
## name's `[offset_x=N]`, `[offset_y=N]`, drawn by its sprite's rest:
## read with it, set over it.
var offset_screen_x: Variant:
	get:
		return _units(walker.look_offset.x) + int(_named_offset().x)
	set(value):
		walker.look_offset.x = _pixels(value) - _pixels(_named_offset().x)
var offset_screen_y: Variant:
	get:
		return _units(walker.look_offset.y) + int(_named_offset().y)
	set(value):
		walker.look_offset.y = _pixels(value) - _pixels(_named_offset().y)
var offset_shadow_screen_x: Variant:
	get:
		return _units(walker.shadow_offset.x)
	set(value):
		walker.shadow_offset.x = _pixels(value)
var offset_shadow_screen_y: Variant:
	get:
		return _units(walker.shadow_offset.y)
	set(value):
		walker.shadow_offset.y = _pixels(value)
## The number of the system tag of the cell it faces (feature 31), as the
## reference's tags; 0 if none.
var front_system_tag: int:
	get:
		return _StudioTileData.system_tag_at(_tiles(), walker.cell + walker.facing)
## The number of the system tag (`SystemTags.TSea`) and the terrain tag of
## its own cell, as the reference's `system_tag` and `terrain_tag`; 0 if
## none.
var system_tag: int:
	get:
		return _StudioTileData.system_tag_at(_tiles(), walker.cell)
var terrain_tag: int:
	get:
		return _StudioTileData.terrain_tag_at(_tiles(), walker.cell)
var shadow_disabled: bool:
	get:
		return not walker.shadow_shown
	set(value):
		walker.shadow_shown = not value
## How much it shows, 0 (not at all) to 255, as its page's opacity: its
## page set again gives the page's back, as the reference's refresh.
var opacity: int:
	get:
		var shown := walker.get_node_or_null(walker.sprite) as CanvasItem
		return roundi(shown.modulate.a * 255.0) if shown != null else 255
	set(value):
		var shown := walker.get_node_or_null(walker.sprite) as CanvasItem
		if shown != null:
			shown.modulate.a = clampi(value, 0, 255) / 255.0

## The player's appearance set (`charset_base`): the base of its look's
## sheets, `set_appearance_set()`'s; "" if none, or on another character.
var charset_base: String:
	get:
		var events: WgEventsService = _events.get_ref()
		if events == null or events.story == null or not _is_player():
			return ""
		if not events.story.has_value(_StudioBattlePlayer.APPEARANCE_SET):
			return ""
		return str(events.story.value(_StudioBattlePlayer.APPEARANCE_SET))

## The character following this one (`follower`), Studio's view of it:
## the one it leads (`Wildgrass.walkers.lead()`), else the line's follower
## behind it; null if none.
var follower: Variant:
	get:
		var events: WgEventsService = _events.get_ref()
		if events == null:
			return null
		var found: WgWalker = events.walkers.led_by(walker) if events.walkers != null else null
		if found == null and events.followers != null:
			for behind: WgFollower in events.followers.line:
				if behind.leader == walker:
					found = behind
					break
		return (get_script() as GDScript).new(found, events) if found != null else null


## The dowsing machine (`search_item`), as the reference's: the first
## invisible event (`OBJ_INVISIBLE`, or tagged `invisible_`) of the maps
## shown, by number, the map's own first, not deleted for good, at most 10
## columns and 7 rows away: the `dowsing` sound, the player turned toward it
## (along the axis it is further on, the rows on a tie), true. None: false.
func search_item() -> bool:
	var events: WgEventsService = _events.get_ref()
	if events == null:
		return false
	for event: WgEvent in events.shown():
		var offset := events.tiles.cell_of(event.global_position) - walker.cell
		if (
			not _StudioEvents.is_invisible(event.title)
			or events.story.has(events.story.local(event, WgEventsService.DELETED))
			or absi(offset.x) > SEARCH_REACH.x
			or absi(offset.y) > SEARCH_REACH.y
		):
			continue
		if events.audio != null:
			events.audio.play(&"dowsing")
		walker.turn_toward(event)
		return true
	return false


## The reference's `enter_in_fishing_state`: the player's look holds `fish`
## (`surf_fish` while it surfs; Studio's `_fish` and `_surf_fish` sheets),
## its drawings 0 to 3 a step each `FISHING_TICKS`, the last held. On foot,
## it gets off its bike and stands `FISHING_LOWER` units lower
## (`offset_screen_y`). Nothing on another character.
func enter_in_fishing_state() -> void:
	var events: WgEventsService = _events.get_ref()
	if not _is_player() or events.player_look == null:
		return
	var ride := _player_ride()
	var surfs := ride != null and ride.surfing()
	if not surfs:
		offset_screen_y = FISHING_LOWER
		if ride != null and ride.riding():
			ride.get_off()
	events.player_look.hold(&"surf_fish" if surfs else &"fish")
	events.player_look.play([0, 1, 2, 3], FISHING_TICKS, true)


## The reference's `leave_fishing_state`: the player's drawings 3 to 0, a
## step each `FISHING_TICKS`, then its look lets the state go, back to the
## walk's or the surf's (it got off its bike), and it stands at its cell again
## (`offset_screen_y` 0).
func leave_fishing_state() -> void:
	var events: WgEventsService = _events.get_ref()
	if not _is_player() or events.player_look == null:
		return
	events.player_look.play([3, 2, 1, 0, 0], FISHING_TICKS)
	# The walker's own, not this word's: the script may end before the pose.
	events.player_look.release(true, walker.set_indexed.bind(^"look_offset:y", 0.0))


## The reference's `surfing?`: it swims (feature 36), the player while it
## surfs.
func surfing() -> bool:
	return walker.swims


## The reference's `set_surfing`: another character swims from now; the
## player's surfing starts with `enter_in_surfing_state()`.
func set_surfing() -> void:
	if not _is_player():
		walker.swims = true


## The player onto the water ahead, surfing (`Wildgrass.ride.surf()`): its
## surf sheet on the bank, then its step. Where it cannot, the ride logs it.
func enter_in_surfing_state() -> void:
	var ride := _player_ride()
	if ride != null:
		ride.surf()


## Nothing: once the player stands on land, through the way its bump
## opened, the engine ends surfing.
func leave_surfing_state() -> void:
	pass


## The reference's climbing states (`enter_in_climbing_up_state`,
## `enter_in_climbing_down_state`): the player's look holds `climb_up` or
## `climb_down` (Studio's `_rockclimb_up` and `_rockclimb_down` sheets), its
## steps at `CLIMB_PACE`, over its ride's. Nothing on another character.
func enter_in_climbing_up_state() -> void:
	_climb(&"climb_up")


func enter_in_climbing_down_state() -> void:
	_climb(&"climb_down")


## The reference's `leave_climbing_state`: the player's look lets its held
## state go, back to the walk's or its ride's, at their pace. The shadow
## stays as the script set it, as the reference's, whose own call to show
## it again changes nothing.
func leave_climbing_state() -> void:
	var events: WgEventsService = _events.get_ref()
	if _is_player() and events.player_look != null:
		events.player_look.release()


## The reference's `return_to_previous_state`: after a held Pokémon centre
## pose (`enter_in_saving_state`, `enter_in_using_skill_state`), the player's
## look lets it go, its walk's, ride's or surf's again, and it faces the way
## it faced before. Else nothing to put back: the look already follows its
## ride, its surfing or its walk.
func return_to_previous_state() -> void:
	var events: WgEventsService = _events.get_ref()
	if not _is_player() or events.player_look == null:
		return
	if events.player_look.held != POKECENTER:
		return
	walker.stop_sheet_animation()
	events.player_look.release()
	if events.story != null and events.story.has_value(PRELOCK_DIRECTION):
		direction = int(events.story.value(PRELOCK_DIRECTION))
		events.story.set_value(PRELOCK_DIRECTION, null)


## The reference's `enter_in_saving_state` and `enter_in_using_skill_state`:
## the player's look holds its `pokecenter` sheet; it faces up (saving) or
## right (a skill used on the map) and shows its four drawings, one each 12
## ticks, the last kept until `return_to_previous_state()`. None for another
## character; a look without that sheet is told.
func enter_in_saving_state() -> void:
	_held_pose(Vector2i.UP)


func enter_in_using_skill_state() -> void:
	_held_pose(Vector2i.RIGHT)


## The reference's `enter_in_watering_berries_state`: the player's look holds
## `watering` (Studio's `_misc2` sheet) until
## `leave_watering_berries_state()`, back to its walk's or ride's. Nothing on
## another character.
func enter_in_watering_berries_state() -> void:
	var events: WgEventsService = _events.get_ref()
	if _is_player() and events.player_look != null:
		events.player_look.hold(WATERING)


func leave_watering_berries_state() -> void:
	var events: WgEventsService = _events.get_ref()
	if _is_player() and events.player_look != null and events.player_look.held == WATERING:
		events.player_look.release()


## Nothing: the engine's player runs by its run action. The reference's,
## called while a list runs, walks again at its next frame.
func enter_in_running_state() -> void:
	pass


func _held_pose(facing: Vector2i) -> void:
	var events: WgEventsService = _events.get_ref()
	if not _is_player() or events.player_look == null:
		return
	var looks := events.player_look
	var girl := events.trainer != null and bool(events.trainer.girl)
	if looks.look == null or looks.look.own_sheet(girl, POKECENTER) == null:
		events.report_unsupported("the player's Pokémon centre pose (no pokecenter sheet)")
		return
	if looks.held != POKECENTER and events.story != null:
		events.story.set_value(PRELOCK_DIRECTION, direction)
	looks.hold(POKECENTER)
	walker.facing = facing
	looks.play([0, 1, 2, 3], 12, true)


func _climb(state: StringName) -> void:
	var events: WgEventsService = _events.get_ref()
	if _is_player() and events.player_look != null:
		events.player_look.hold(state, CLIMB_PACE)


func _tiles() -> WgTilesService:
	var events: WgEventsService = _events.get_ref()
	return events.tiles if events != null else null


func _is_player() -> bool:
	var events: WgEventsService = _events.get_ref()
	return events != null and walker == events.maps.traveller


## The reference's Pokémon centre poses, on the look's `pokecenter` sheet,
## a drawing each 12 ticks, then the player stands as before: it hands its
## Pokémon over (facing down, its four drawings, then left) or takes them
## back (facing left, its four drawings back, then down). None for a
## character that is not the player or a look without that sheet.
func enter_in_giving_pokemon_state() -> void:
	_pose(
		[
			Vector2i(0, 0),
			Vector2i(1, 0),
			Vector2i(2, 0),
			Vector2i(3, 0),
			Vector2i(3, 1),
			Vector2i(3, 1)
		]
	)


func enter_in_taking_pokemon_state() -> void:
	_pose(
		[
			Vector2i(3, 1),
			Vector2i(2, 1),
			Vector2i(1, 1),
			Vector2i(0, 1),
			Vector2i(0, 0),
			Vector2i(0, 0)
		]
	)


## `cells` on the pose's sheet; the last shown as it ends, so the one
## before holds its 12 ticks.
func _pose(cells: Array[Vector2i]) -> void:
	var events: WgEventsService = _events.get_ref()
	if events == null or walker != events.maps.traveller:
		return
	var looks := events.player_look
	var look: WgPlayerLook = looks.look if looks != null else null
	var trainer: WgTrainerService = events.trainer
	var sheet := (
		look.own_sheet(bool(trainer.girl) if trainer != null else false, &"pokecenter")
		if look != null
		else null
	)
	if sheet == null:
		events.report_unsupported("the player's Pokémon centre pose (no pokecenter sheet)")
		return
	walker.animate_sheet(cells, 12, {"sheet": sheet})


## Puts it on cell (`to_x`, `to_y`) of its map, at once.
func moveto(to_x: int, to_y: int) -> void:
	var at := _origin() + Vector2i(to_x, to_y)
	if walker is WgFollower:
		(walker as WgFollower).stay_at(at)
	else:
		walker.place_at(at, walker.level)


## A step at random within the zone from column `lx` to `rx` and row `ty`
## to `dy` of its map, ends included and taken either way round; outside
## it, a step toward its centre (`Wildgrass.events.routes.step_random_within`).
func move_random_within_zone(lx: int, rx: int, ty: int, dy: int) -> void:
	var events: WgEventsService = _events.get_ref()
	if events != null:
		events.routes.step_random_within(
			walker, Rect2i(mini(lx, rx), mini(ty, dy), absi(rx - lx) + 1, absi(dy - ty) + 1)
		)


## A step at random onto a cell of system tag `tag` (Studio's number,
## `SystemTags.TGrass`), if it stands on one.
func move_random_within_systemtag(tag: int) -> void:
	var events: WgEventsService = _events.get_ref()
	if events != null and _StudioMaps.TAG_NAMES.has(tag):
		events.routes.step_random_on_tile(walker, &"system_tag", _StudioMaps.TAG_NAMES[tag])


## Studio's emotion over it, as a script's `emotion()`; then its route or
## its moves of its own wait `wait` ticks (in a route's step, the step takes
## its tick).
func emotion(type: Variant, wait: Variant = 34, params: Variant = {}) -> void:
	var events: WgEventsService = _events.get_ref()
	if events == null:
		return
	if wait is Dictionary:
		params = wait
		wait = 34
	var particles: WgParticlesService = events.particles
	if particles != null:
		particles.show(walker, StringName(str(type)), particle_options(params))
	events.routes.wait_moves(walker, int(wait))


## The player's look from now: the sheets `<base>_m_walk`, `<base>_m_run`,
## `<base>_f_walk`, `<base>_f_run` of the game's characters, as the
## reference's names them, its surf and bike ones too (`_surf`,
## `_cycle_roll`, `_cycle_stop`, feature 36), its swamp ones (`_swamp`,
## `_swamp_run`, `_deep_swamp_sinking`), and the trainer card's
## pictures, `<base>_m` and `<base>_f` of `interface/tcard/`, else `<base>`
## for both (feature 35);
## its picture in battle, `battlers/<base>`, read as a battle starts
## (step 9: the base kept in the story). Nothing on another character.
func set_appearance_set(base: Variant) -> void:
	var events: WgEventsService = _events.get_ref()
	if events == null or base == null or walker != events.maps.traveller:
		return
	if events.story != null:
		events.story.set_value(_StudioBattlePlayer.APPEARANCE_SET, str(base))
	var looks := events.player_look
	if looks == null:
		return
	var look := WgPlayerLook.new()
	var paths := _StudioPlayerLook.sheet_paths(str(base))
	# One picture a file: both bikes share theirs.
	var loaded := {}
	for who: String in ["boy", "girl"]:
		var sheets: Dictionary[StringName, Texture2D] = {}
		var given: Dictionary = paths[who]
		for state: String in given:
			var path := str(given[state])
			if not loaded.has(path):
				loaded[path] = _sheet(path)
			if loaded[path] != null:
				sheets[StringName(state)] = loaded[path]
		look.set(who, sheets)
	looks.set_look(look)


## Shows the game's character sheet `character_name` (`set_appearance`):
## on an event, as a route's Change Graphic, its direction and drawing
## kept; on the player, until its state changes. A sheet of the player's
## own look (`<charset_base>_<m or f>_<walk, cycle_roll…>`) changes
## nothing: the look shows it by itself, by the player's state and ride.
func set_appearance(character_name: String, _character_hue := 0) -> void:
	var events: WgEventsService = _events.get_ref()
	if events == null:
		return
	if _is_player() and _own_look(character_name):
		return
	var setting := str(ProjectSettings.get_setting("wildgrass/paths/graphics", "res://graphics/"))
	var sheet := (
		_sheet(setting.trim_suffix("/") + "/characters/%s.png" % character_name)
		if not character_name.is_empty()
		else null
	)
	if walker is WgEvent:
		(walker as WgEvent).show_graphic(sheet, walker.facing, (walker as WgEvent).pattern)
	elif _is_player() and events.player_look != null:
		events.player_look.show_graphic(sheet)
	else:
		var sprite := walker.get_node_or_null(walker.sprite)
		if sprite is WgCharacterSprite:
			(sprite as WgCharacterSprite).sheet = sheet


func _own_look(character_name: String) -> bool:
	for gender: String in ["m", "f"]:
		for suffix: String in _StudioMaps._StudioEvents.LOOK_SHEETS:
			if character_name == "%s_%s_%s" % [charset_base, gender, suffix]:
				return true
	return false


## The sheet at `path`: imported, else read from its file; null if none.
static func _sheet(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	if not FileAccess.file_exists(path):
		return null
	var image := Image.load_from_file(path)
	return ImageTexture.create_from_image(image) if image != null else null


## The options of a particle from Studio's `params`: `oy_offset`,
## `ox_offset`, `state`.
static func particle_options(params: Variant) -> Dictionary:
	var made := {}
	if not params is Dictionary:
		return made
	for pair: Array in [["oy_offset", "offset_y"], ["ox_offset", "offset_x"], ["state", "state"]]:
		var value: Variant = _option(params, pair[0], null)
		if value != null:
			made[pair[1]] = value
	return made


## A keyword argument of Studio's, given as a String or a StringName key.
static func _option(options: Dictionary, key: String, default: Variant) -> Variant:
	return options.get(key, options.get(StringName(key), default))


## The engine's character of `character` (one of these, or a walker), or null.
## Studio lets go of the characters following this one, down the line of
## those led; the player's line is put back on its cell.
func reset_follower() -> void:
	var events: WgEventsService = _events.get_ref()
	if events == null:
		return
	var walkers: WgWalkersService = events.walkers
	var leader := walker
	var seen: Array[WgWalker] = []
	while leader != null and leader not in seen:
		seen.append(leader)
		var next: WgWalker = walkers.led_by(leader)
		walkers.let_go(leader)
		leader = next
	var followers: WgFollowersService = events.followers
	if followers != null and walker == events.maps.traveller:
		followers.put_back()


## Has `other` (a character, or null: none) follow this one, a step after
## each of its own (`Wildgrass.walkers.lead`).
func set_follower(other: Variant) -> void:
	var events: WgEventsService = _events.get_ref()
	if events == null:
		return
	var follower := _walker_of(other)
	if follower == null:
		reset_follower()
		return
	events.walkers.lead(walker, follower)


## Studio's sheet animation: each line of `lines` (0 down, 1 left, 2 right,
## 3 up) its four columns, the whole lasting `duration` of RPG Maker's 60
## frames a second. Options: `reverse`, `repeat` (true, false or a count),
## `last_frame_delay`, `reset_at_end`.
func animate_from_charset(lines: Array, duration: int, options := {}) -> bool:
	var cells: Array[Vector2i] = []
	for line: Variant in lines:
		for pattern in 4:
			cells.append(Vector2i(pattern, int(line)))
	if bool(_option(options, "reverse", false)):
		cells.reverse()
	if cells.is_empty():
		return false
	var repeat: Variant = _option(options, "repeat", false)
	(
		walker
		. animate_sheet(
			cells,
			roundi(float(duration) / cells.size()),
			{
				"repeat": repeat if repeat is int or repeat is bool else repeat != null,
				"last_frame_delay": bool(_option(options, "last_frame_delay", false)),
				"reset_at_end": bool(_option(options, "reset_at_end", false)),
			}
		)
	)
	return true


func cancel_charset_animation() -> void:
	walker.stop_sheet_animation()


## It takes no step of its own until its sheet animation ends.
func wait_charset_animation() -> void:
	walker.wait_for_sheet = true


## Finds its way and walks it (`Wildgrass.events.walk_path`): `to` a cell
## `[x, y]` of its map or a character; `radius`, `tries` (`&"infinity"`),
## `running`. `type` `:Character_Reject`: it flees character `to` until
## farther than `radius`; `:Border`: it walks to its map's edge `to`
## (`:north`, `:south`, `:east`, `:west`), within `radius` cells of it.
## Another `to` or `type` is told, nothing walked.
func find_path(options: Dictionary) -> void:
	var events: WgEventsService = _events.get_ref()
	if events == null:
		return
	var to: Variant = _option(options, "to", null)
	var type := str(_option(options, "type", ""))
	var walking := {}
	for key: String in ["radius", "tries", "running"]:
		if _option(options, key, null) != null:
			walking[key] = _option(options, key, null)
	var target: Variant = null
	if type == "Border":
		target = _edge_cell(str(to), int(walking.get("radius", 0)))
		walking["edge"] = EDGES.get(str(to), Vector2i.ZERO)
	elif type in ["", "Coords", "Character", "Character_Reject"]:
		walking["away"] = type == "Character_Reject"
		if _walker_of(to) != null:
			target = _walker_of(to)
		elif to is Array and (to as Array).size() >= 2 and type != "Character_Reject":
			target = _origin() + Vector2i(int(to[0]), int(to[1]))
	else:
		events.report_unsupported("find_path of type %s" % type)
		return
	if target == null:
		events.report_unsupported("find_path to %s" % str(to))
		return
	events.walk_path(walker, target, walking)


## A cell on the line `radius` cells inside its map's edge `side`, as the
## reference's border; null for another side or a map of no size.
func _edge_cell(side: String, radius: int) -> Variant:
	var way: Vector2i = EDGES.get(side, Vector2i.ZERO)
	var map: Node = walker
	while map != null and not map is WgMap:
		map = map.get_parent()
	if way == Vector2i.ZERO or map == null or (map as WgMap).size == Vector2i.ZERO:
		return null
	var last := _origin() + (map as WgMap).size - Vector2i.ONE
	var first := _origin()
	return Vector2i(
		first.x + radius if way.x < 0 else (last.x - radius if way.x > 0 else walker.cell.x),
		first.y + radius if way.y < 0 else (last.y - radius if way.y > 0 else walker.cell.y)
	)


## Turns toward event `target` of the map shown, or toward a character
## (`look_to`): along the longer gap, up or down when they are equal. An
## event it does not find, nothing.
func look_to(target: Variant) -> void:
	var events: WgEventsService = _events.get_ref()
	var other: WgWalker = _walker_of(target)
	# Better than the reference: it looks only for an event's number, so a
	# script giving it an event turns nobody.
	if other == null and target is int and int(target) > 0 and events != null:
		other = events.character(int(target), null)
	if other == null:
		return
	var gap := other.cell - walker.cell
	if absi(gap.x) <= absi(gap.y):
		walker.turn(Vector2i.UP if gap.y < 0 else Vector2i.DOWN)
	else:
		walker.turn(Vector2i.LEFT if gap.x < 0 else Vector2i.RIGHT)


func stop_path() -> void:
	var events: WgEventsService = _events.get_ref()
	if events != null:
		events.routes.stop_path(walker)


## The reference's `cycling?`: the player rides a bike, the Acro Bike too.
func cycling() -> bool:
	var ride := _player_ride()
	return ride != null and ride.riding()


## The player gets on the bike (`Wildgrass.ride.ride(&"bike")`).
func enter_in_cycling_state() -> void:
	var ride := _player_ride()
	if ride != null:
		ride.ride(&"bike")


## The player gets on the Acro Bike.
func enter_in_acro_bike_state() -> void:
	var ride := _player_ride()
	if ride != null:
		ride.ride(&"acro_bike")


## The player gets off its bike, back on foot; refused while held on it.
func leave_cycling_state() -> void:
	var ride := _player_ride()
	if ride != null and ride.riding():
		ride.get_off()


func leave_acro_bike_state() -> void:
	leave_cycling_state()


## The player back to walking (`enter_in_walking_state`): it stops
## running, and gets off its bike (refused, logged, while held on it). Its
## surfing goes on: it ends once the player stands on land.
func enter_in_walking_state() -> void:
	if not _is_player():
		return
	walker.is_running = false
	var ride := _player_ride()
	if ride != null and ride.riding():
		ride.get_off()


## Before flying, an Escape Rope or Teleport, as the reference's: the
## player back on the ground, no more held on its bike, which it keeps;
## surfing ends at once, back on the bike ridden before it
## (`Wildgrass.ride.take_off()`).
func fly_reset_attributes() -> void:
	var ride := _player_ride()
	if ride != null:
		ride.take_off()


## The reference's `falling_hole_warp`: the player down the holes of the
## map shown, onto the map below (`Wildgrass.ride.hole_warp()`, the `ride`
## config's `hole_warps`); waits until it is there.
func falling_hole_warp() -> void:
	var ride := _player_ride()
	if ride != null:
		await ride.hole_warp()


## The reference's `player_move_on_cracked_floor_update`: the player treads
## the cell it landed on (`Wildgrass.ride.tread()`): a cracked floor turns,
## a hole there lets it fall again.
func player_move_on_cracked_floor_update() -> void:
	var ride := _player_ride()
	if ride != null:
		ride.tread()


## The ride, when this character is the player; else null.
func _player_ride() -> WgRideService:
	var events: WgEventsService = _events.get_ref()
	return events.ride if events != null and _is_player() else null


## Game pixels a Studio screen unit is: a cell is 32 of them.
func _unit() -> float:
	var events: WgEventsService = _events.get_ref()
	var maps: WgMapsService = events.maps if events != null else null
	return (float(maps.tile_size()) if maps != null else 16.0) / 32.0


## The offset its event's name gives (`_StudioEvents.offset_of`); none for
## the player.
func _named_offset() -> Vector2:
	var event := walker as WgEvent
	return _StudioEvents.offset_of(event.title) if event != null else Vector2.ZERO


func _units(pixels: float) -> int:
	return roundi(pixels / _unit())


func _pixels(units: Variant) -> float:
	return float(units) * _unit() if units != null else 0.0
