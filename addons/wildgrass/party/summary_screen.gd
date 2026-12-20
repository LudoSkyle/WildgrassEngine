## A Pokémon's summary (feature 26): on top, its picture, name, gender,
## ball, shiny and Pokérus marks and status; then a page among Memo, Stats,
## Moves, and Contest and Ribbons when the `summary` config shows them (never
## in a battle), turned with left and right. Up and down show the list's
## previous and next Pokémon, its cry playing. On Moves and Contest, confirm
## picks moves to put them in another order (Contest then shows the move's
## appeal); on Ribbons, it picks a ribbon, whose title confirm gives or takes
## back. Cancel closes. Asked to choose a move for an item (the party's, a
## PP restored), it shows Moves only, its keys the question and cancel:
## confirm closes with the move under the cursor, one the item can't help
## said and the summary stays; cancel closes with none. The engine's scene
## uses Godot's default theme; a game points `wildgrass/screens/summary` to
## its own.
##
## A look (Studio's, feature 27) draws it its own way and keeps the rest:
## it replaces `_show_pokemon()` (the top block, then the page),
## `_show_page()` (the page shown, then the keys) and `_show_keys()`, and
## reads the values from `memo()`, `dex_number()`, `to_next_level()`,
## `level_progress()`.
##
## `Wildgrass.screens.open(&"summary", {"pokemon": …})`; arguments:
## `pokemon`; `list`, the Pokémon one may move through (`[pokemon]`) and
## `index`, its place there; `battle` (false): true in a battle, no
## contest nor ribbons page; `choose_move`, the question asked to choose a
## move for an item, with `move_can`, `func(index) -> bool`, whether the
## item helps that move (any, unless given), `refused`, what one it can't
## help says, and `moves`, the moves shown (the Pokémon's, unless given: a
## battle's), closed with `chosen_move` (-1: none); the services (the engine's): `texts`,
## `dialogue`, `species`, `types`, `moves`, `abilities`, `natures`,
## `ribbons`, `items`, `zones`, `pokedex`, `maker` (the engine's `pokemon`),
## `audio`, `config`.
class_name WgSummaryScreen
extends WgScreen

const _SummaryPointer := preload("res://addons/wildgrass/party/summary_pointer.gd")

## Every page, in order; `pages` are those shown.
const ALL_PAGES: Array[StringName] = [&"memo", &"stats", &"moves", &"contest", &"ribbons"]
## The contest conditions the contest page draws, in the reference's order.
const CONDITIONS: Array[StringName] = [&"cool", &"beautiful", &"cute", &"clever", &"tough"]
## The ribbons page: so many a row, so many rows shown.
const RIBBON_COLUMNS := 4
const RIBBON_ROWS := 3
const STATS: Array[StringName] = [
	&"attack", &"defense", &"special_attack", &"special_defense", &"speed"
]
## The reference's grid: two columns, a line every 16 pixels.
const COLUMNS: Array[int] = [114, 211]
const COLUMN_WIDTH := 95
const FIRST_LINE := 19
const LINE := 16
## Where each move shows on Moves.
const MOVE_PLACES: Array[Vector2] = [
	Vector2(8, 138), Vector2(162, 138), Vector2(8, 170), Vector2(162, 170)
]

@export_group("Nodes")
@export var picture: NodePath = ^"Top/Picture"
@export var name_label: NodePath = ^"Top/Name"
@export var gender: NodePath = ^"Top/Gender"
@export var marks: NodePath = ^"Top/Marks"
## Where a page's lines are written.
@export var page: NodePath = ^"Page"
@export var keys: NodePath = ^"Keys"

@export_group("Texts")
@export var texts_used: Dictionary[String, String] = {
	"name": "wg.summary.name",
	"dex_number": "wg.summary.dex_number",
	"level": "wg.summary.level",
	"type": "wg.summary.type",
	"trainer": "wg.summary.trainer",
	"trainer_id": "wg.summary.trainer_id",
	"experience": "wg.summary.experience",
	"to_next": "wg.summary.to_next",
	"item": "wg.summary.item",
	"no_item": "wg.summary.no_item",
	"met": "wg.summary.met",
	"nature": "wg.summary.nature",
	"hp": "wg.summary.hp",
	"attack": "wg.summary.attack",
	"defense": "wg.summary.defense",
	"special_attack": "wg.summary.special_attack",
	"special_defense": "wg.summary.special_defense",
	"speed": "wg.summary.speed",
	"evs": "wg.summary.evs",
	"ivs": "wg.summary.ivs",
	"ability": "wg.summary.ability",
	"pp": "wg.summary.pp",
	"category": "wg.summary.category",
	"power": "wg.summary.power",
	"accuracy": "wg.summary.accuracy",
	"none": "wg.summary.none",
	"physical": "wg.summary.physical",
	"special": "wg.summary.special",
	"status": "wg.summary.status",
	"shiny": "wg.summary.shiny",
	"pokerus": "wg.summary.pokerus",
	"cured": "wg.summary.cured",
	"male": "wg.party.male",
	"female": "wg.party.female",
	"egg_long": "wg.summary.egg_long",
	"egg_far": "wg.summary.egg_far",
	"egg_close": "wg.summary.egg_close",
	"egg_soon": "wg.summary.egg_soon",
	"key_next": "wg.summary.key_next",
	"key_quit": "wg.summary.key_quit",
	"key_switch": "wg.summary.key_switch",
	"key_cancel": "wg.summary.key_cancel",
	"key_select": "wg.summary.key_select",
	"page_memo": "wg.summary.page_memo",
	"page_stats": "wg.summary.page_stats",
	"page_moves": "wg.summary.page_moves",
	"page_contest": "wg.summary.page_contest",
	"page_ribbons": "wg.summary.page_ribbons",
	"key_title": "wg.summary.key_title",
	"cool": "wg.summary.cool",
	"beautiful": "wg.summary.beautiful",
	"cute": "wg.summary.cute",
	"clever": "wg.summary.clever",
	"tough": "wg.summary.tough",
	"sheen": "wg.summary.sheen",
	"condition": "wg.summary.condition",
	"appeal": "wg.summary.appeal",
	"jam": "wg.summary.jam",
	"no_ribbons": "wg.summary.no_ribbons",
	"title": "wg.summary.title",
	"no_title": "wg.summary.no_title",
}
@export var status_texts: Dictionary[StringName, String] = {
	&"poison": "wg.status.poison",
	&"toxic": "wg.status.toxic",
	&"paralysis": "wg.status.paralysis",
	&"burn": "wg.status.burn",
	&"sleep": "wg.status.sleep",
	&"freeze": "wg.status.freeze",
}

var pokemon: WgPokemon
## The Pokémon one may move through, and the place of the one shown.
var list: Array[WgPokemon] = []
var index := 0
## The pages shown, in order, among `ALL_PAGES`; the page shown, among them.
var pages: Array[StringName] = [&"memo", &"stats", &"moves"]
var page_shown: StringName = &"memo"
## True in a battle: no contest nor ribbons page.
var battle := false
## True while moves are picked, on Moves or Contest; the move under the
## cursor, the one held.
var picking := false
var move_cursor := 0
var move_held := -1
## True while a ribbon is picked; the ribbon under the cursor (-1: none),
## and the first ribbon of the rows shown.
var picking_ribbon := false
var ribbon_cursor := -1
var ribbon_offset := 0
## Choosing a move for an item: the question asked, which moves it helps
## (`move_can`), what a refused one says, the move chosen (-1: none).
var choosing_move := false
var move_question := ""
var move_can := Callable()
var refused_text := ""
var chosen_move := -1

var texts: WgTextsService
var species: WgSpeciesService
var types: WgTypesService
var moves: WgMovesService
var abilities: WgAbilitiesService
var natures: WgNaturesService
var ribbons: WgRibbonsService
var items: WgItemsService
var zones: WgZonesService
var pokedex: WgPokedexService
var maker: WgPokemonService
var audio: WgAudioService
var dialogue: WgDialogueService
var config: WgConfigService

## The page's labels and bars, kept and reused in order by every page; the
## ones a page does not use are hidden. The reference builds its pages
## once and only fills them.
var _labels: Array[Label] = []
var _bars: Array[ColorRect] = []
var _labels_used := 0
var _bars_used := 0


func _on_open(args: Dictionary) -> void:
	texts = services.texts
	dialogue = services.dialogue
	species = services.species
	types = services.types
	moves = services.moves
	abilities = services.abilities
	natures = services.natures
	ribbons = services.ribbons
	items = services.items
	zones = services.zones
	pokedex = services.pokedex
	audio = services.audio
	config = services.config
	maker = services.pokemon
	pokemon = args.get("pokemon") as WgPokemon
	if pokemon == null or texts == null or dialogue == null:
		push_error("summary screen: no Pokémon, texts or dialogue")
		close()
		return
	move_question = str(args.get("choose_move", ""))
	choosing_move = not move_question.is_empty()
	if choosing_move:
		_start_choosing(args)
	else:
		list.assign(args.get("list", [pokemon]))
		if not pokemon in list:
			list.push_front(pokemon)
	index = list.find(pokemon)
	battle = bool(args.get("battle", false))
	pages = shown_pages(_config(), battle)
	if choosing_move:
		pages.assign([&"moves"])
	_SummaryPointer.wire(self)
	_show_pokemon()
	_cry()


## Choosing a move: the Pokémon alone, on Moves, with the moves given (a
## copy of it shows them, the Pokémon untouched); the cursor on the first
## move the item helps.
func _start_choosing(args: Dictionary) -> void:
	move_can = args.get("move_can", Callable())
	refused_text = str(args.get("refused", ""))
	if args.has("moves"):
		var slots: Array[WgMoveSlot] = []
		slots.assign(args["moves"])
		var own := pokemon
		pokemon = own.duplicate() as WgPokemon
		pokemon.maker = own.maker
		pokemon.moves = slots
	list.assign([pokemon])
	page_shown = &"moves"
	for at in pokemon.moves.size():
		if can_help(at):
			move_cursor = at
			return


## True if the item being given helps the move at `at` (any, unless said).
func can_help(at: int) -> bool:
	return not move_can.is_valid() or bool(move_can.call(at))


## The pages `config` shows, in order: the contest and ribbons pages as it
## says, never in a battle.
static func shown_pages(summary_config: WgSummaryConfig, in_battle: bool) -> Array[StringName]:
	var shown: Array[StringName] = []
	for id in ALL_PAGES:
		if id == &"contest" and (in_battle or not summary_config.contest_page):
			continue
		if id == &"ribbons" and (in_battle or not summary_config.ribbons_page):
			continue
		shown.append(id)
	return shown


func _on_input(event: InputEvent) -> bool:
	if choosing_move:
		return _choose_input(event)
	if picking:
		return _pick_input(event)
	if picking_ribbon:
		return _ribbon_input(event)
	if dialogue.is_action(event, "cancel"):
		close()
	elif dialogue.is_action(event, "left"):
		_turn(-1)
	elif dialogue.is_action(event, "right"):
		_turn(1)
	elif dialogue.is_action(event, "up"):
		_switch(-1)
	elif dialogue.is_action(event, "down"):
		_switch(1)
	elif dialogue.is_action(event, "confirm"):
		_confirm()
	else:
		return false
	return true


## The wheel and the right button reach the summary as keys
## (`summary_pointer.gd`).
func _takes_pointer_keys() -> bool:
	return true


## Confirm, not picking: on Moves and Contest, picks moves; on Ribbons,
## picks the first ribbon (none: the buzzer, as the reference).
func _confirm() -> void:
	if page_shown in [&"moves", &"contest"] and not pokemon.moves.is_empty():
		picking = true
		move_cursor = clampi(move_cursor, 0, pokemon.moves.size() - 1)
		_show_page()
	elif page_shown == &"ribbons":
		if pokemon.ribbons.is_empty():
			take_quietly()
			_buzz()
			return
		picking_ribbon = true
		ribbon_cursor = 0
		_show_page()


## The page `step` pages on among those shown, round; an egg stays on Memo.
func _turn(step: int) -> void:
	if pokemon.is_egg():
		return
	page_shown = neighbour_page(step)
	_show_page()


## The page `step` pages on from the one shown, among those shown, round.
func neighbour_page(step: int) -> StringName:
	var at := maxi(pages.find(page_shown), 0)
	return pages[wrapi(at + step, 0, pages.size())]


## The list's Pokémon `step` places on, round; an egg shows Memo.
func _switch(step: int) -> void:
	if list.size() <= 1:
		return
	index = wrapi(index + step, 0, list.size())
	pokemon = list[index]
	if pokemon.is_egg():
		page_shown = &"memo"
	if move_cursor >= pokemon.moves.size():
		move_cursor = 0
	_show_pokemon()
	_cry()


func _cry() -> void:
	if audio != null and not pokemon.is_egg():
		audio.cry(pokemon.species, pokemon.form, 1.0, true)


## Keys while choosing a move for an item: the cursor moves as when
## picking; confirm closes with the move under it, or says that the item
## can't help it and stays (no move: the same); cancel closes with none.
func _choose_input(event: InputEvent) -> bool:
	if dialogue.is_action(event, "cancel"):
		close()
	elif dialogue.is_action(event, "confirm"):
		if pokemon.moves.is_empty() or not can_help(move_cursor):
			dialogue.say(refused_text)
			return true
		chosen_move = move_cursor
		close()
	elif _cursor_input(event):
		_show_page()
	else:
		return false
	return true


func _pick_input(event: InputEvent) -> bool:
	if dialogue.is_action(event, "cancel"):
		if move_held >= 0:
			move_held = -1
		else:
			picking = false
	elif dialogue.is_action(event, "confirm"):
		if move_held < 0:
			move_held = move_cursor
		elif move_held != move_cursor:
			var held := pokemon.moves[move_held]
			pokemon.moves[move_held] = pokemon.moves[move_cursor]
			pokemon.moves[move_cursor] = held
			move_held = -1
		else:
			move_held = -1
	elif not _cursor_input(event):
		return false
	_show_page()
	return true


## Left and right move the move cursor a move, round; up and down two, as
## the reference. False for another key.
func _cursor_input(event: InputEvent) -> bool:
	var count := pokemon.moves.size()
	if dialogue.is_action(event, "left"):
		move_cursor = count - 1 if move_cursor == 0 else move_cursor - 1
	elif dialogue.is_action(event, "right"):
		move_cursor = 0 if move_cursor + 1 >= count else move_cursor + 1
	elif dialogue.is_action(event, "up"):
		move_cursor = move_above(move_cursor, count)
	elif dialogue.is_action(event, "down"):
		move_cursor = move_below(move_cursor, count)
	else:
		return false
	return true


## Keys while a ribbon is picked: left and right one ribbon, up and down a
## row, kept within the ribbons (a key that moves nothing is silent: the
## reference sounds the cursor all the same); the rows shown follow the
## cursor a row at a time, a row below it shown while there is one.
## Confirm gives the ribbon's title, or takes it back (none: the buzzer);
## cancel stops picking.
func _ribbon_input(event: InputEvent) -> bool:
	if dialogue.is_action(event, "cancel"):
		picking_ribbon = false
		ribbon_cursor = -1
		ribbon_offset = 0
	elif dialogue.is_action(event, "confirm"):
		_give_title()
		return true
	else:
		var step := _ribbon_step(event)
		if step == 0:
			return false
		var moved := clampi(ribbon_cursor + step, 0, pokemon.ribbons.size() - 1)
		if moved == ribbon_cursor:
			take_quietly()
			return true
		ribbon_cursor = moved
		ribbon_offset = rows_shown_from(ribbon_cursor, ribbon_offset)
	_show_page()
	return true


## How far a key moves the ribbon cursor: 0 for a key that does not.
func _ribbon_step(event: InputEvent) -> int:
	for pair: Array in [
		["left", -1], ["right", 1], ["up", -RIBBON_COLUMNS], ["down", RIBBON_COLUMNS]
	]:
		if dialogue.is_action(event, pair[0]):
			return pair[1]
	return 0


## The first ribbon of the rows shown, `offset` before, once the cursor is
## on ribbon `cursor`: a row on when it reaches the last row shown, a row
## back when it leaves the first, as the reference.
static func rows_shown_from(cursor: int, offset: int) -> int:
	if cursor >= offset + RIBBON_COLUMNS * (RIBBON_ROWS - 1):
		return offset + RIBBON_COLUMNS
	if cursor < offset:
		return offset - RIBBON_COLUMNS
	return offset


## The ribbon under the cursor becomes the Pokémon's title, or stops being
## it; a ribbon that gives none sounds the buzzer.
func _give_title() -> void:
	var ribbon := picked_ribbon()
	if ribbon == null or not ribbon.gives_title():
		take_quietly()
		_buzz()
		return
	pokemon.title_ribbon = &"" if pokemon.title_ribbon == ribbon.id else ribbon.id
	_show_page()


## The ribbon under the cursor; null if none is picked or it is unknown.
func picked_ribbon() -> WgRibbon:
	if ribbon_cursor < 0:
		return null
	return ribbon_of(pokemon.ribbons[ribbon_cursor])


func ribbon_of(id: StringName) -> WgRibbon:
	return ribbons.find(id) if ribbons != null else null


## The ribbon's title line: `Title:` then the Pokémon's name and the title,
## or that it gives none.
func title_line(ribbon: WgRibbon) -> String:
	var said := (
		"%s %s" % [_label(pokemon.display_name()), _label(ribbon.title)]
		if ribbon.gives_title()
		else _word("no_title")
	)
	return "%s %s" % [_word("title"), said]


func _buzz() -> void:
	if audio != null:
		audio.play(&"buzzer")


## The move two places up from `at` among `count`, as the reference: from
## the first row to the second, or staying if there is none.
static func move_above(at: int, count: int) -> int:
	if at >= 2:
		return at - 2
	return at + 2 if at + 2 < count else at


## The move two places down from `at`, back to the first row of its
## column past the end.
static func move_below(at: int, count: int) -> int:
	return at + 2 if at + 2 < count else at % 2


func _show_pokemon() -> void:
	var egg := pokemon.is_egg()
	var shown := get_node_or_null(picture) as TextureRect
	if shown != null:
		shown.texture = pokemon.picture(&"front")
	_put(name_label, _label(pokemon.display_name()))
	var sign := ""
	if not egg and not String(pokemon.species) in _config().gender_in_name:
		sign = (
			_word("male")
			if pokemon.gender == WgPokemon.Gender.MALE
			else (_word("female") if pokemon.gender == WgPokemon.Gender.FEMALE else "")
		)
	_put(gender, sign)
	var shown_marks: Array[String] = []
	var ball := _item(pokemon.ball)
	if ball != null:
		shown_marks.append(_label(ball.name))
	if not egg:
		if pokemon.is_shiny():
			shown_marks.append(_word("shiny"))
		if pokemon.pokerus > 0:
			shown_marks.append(_word("pokerus") if pokemon.pokerus & 0x0F > 0 else _word("cured"))
		if not pokemon.status.is_empty():
			shown_marks.append(_label(status_texts.get(pokemon.status, String(pokemon.status))))
	_put(marks, "  ".join(shown_marks))
	_show_page()


func _show_page() -> void:
	var holder := get_node_or_null(page)
	if holder == null:
		return
	_labels_used = 0
	_bars_used = 0
	match page_shown:
		&"memo":
			_show_memo(holder)
		&"stats":
			_show_stats(holder)
		&"moves":
			_show_moves(holder)
		&"contest":
			_show_contest(holder)
		&"ribbons":
			_show_ribbons(holder)
	for at in range(_labels_used, _labels.size()):
		_labels[at].visible = false
	for at in range(_bars_used, _bars.size()):
		_bars[at].visible = false
	_show_keys()


func _show_memo(holder: Node) -> void:
	_line(holder, 0, 0, _word("name"))
	_line(holder, 0, 1, "", _label(_species_name()))
	if pokemon.is_egg():
		_text(holder, Vector2(13, 138), 294, _egg_text())
		return
	_line(holder, 1, 0, _word("dex_number"), "%03d" % dex_number())
	_line(holder, 1, 1, _word("level"), str(pokemon.level))
	_line(holder, 2, 0, _word("type"))
	_line(
		holder,
		2,
		1,
		"",
		" / ".join(_type_names(pokemon.form_data().types if pokemon.form_data() != null else []))
	)
	_line(holder, 3, 0, _word("trainer"), pokemon.trainer_name)
	_line(holder, 3, 1, _word("trainer_id"), "%05d" % (pokemon.trainer_id % 100000))
	_line(holder, 4, 0, _word("experience"))
	_line(holder, 4, 1, "", str(pokemon.experience))
	_line(holder, 5, 0, _word("to_next"))
	_line(holder, 5, 1, "", str(to_next_level()))
	_bar(
		holder,
		Vector2(COLUMNS[1], FIRST_LINE + 6 * LINE - 2),
		COLUMN_WIDTH,
		level_progress(),
		Color(0.35, 0.6, 0.95)
	)
	var item := _item(pokemon.held_item) if not pokemon.held_item.is_empty() else null
	_line(holder, 6, 0, _word("item"))
	_line(holder, 6, 1, "", _label(item.name) if item != null else _word("no_item"))
	_text(holder, Vector2(13, 138), 294, memo())


func _show_stats(holder: Node) -> void:
	var nature: WgNature = pokemon.nature_data()
	_text(
		holder,
		Vector2(COLUMNS[0], FIRST_LINE),
		COLUMNS[1] + COLUMN_WIDTH - COLUMNS[0],
		_label(texts_used["nature"], {"nature": _label(nature.name) if nature != null else ""})
	)
	var most := maxi(pokemon.max_hp(), 1)
	_line(holder, 1, 0, _word("hp"), "%d/%d" % [pokemon.hp, most])
	_bar(
		holder,
		Vector2(COLUMNS[0], FIRST_LINE + 2 * LINE - 2),
		COLUMN_WIDTH,
		float(pokemon.hp) / most,
		Color(0.3, 0.8, 0.35)
	)
	_numbers(holder, 1, &"hp")
	for at in STATS.size():
		var stat := STATS[at]
		var raised := nature != null and nature.factor(stat) > 100
		var lowered := nature != null and nature.factor(stat) < 100
		var label := _word(String(stat)) + (" ▲" if raised else (" ▼" if lowered else ""))
		var made := _line(holder, at + 2, 0, label, str(pokemon.stat(stat)))
		if raised or lowered:
			made.modulate = _config().raised_color if raised else _config().lowered_color
		_numbers(holder, at + 2, stat)
	var ability: WgAbility = (
		abilities.find(pokemon.ability)
		if abilities != null and not pokemon.ability.is_empty()
		else null
	)
	var ability_name := _label(ability.name) if ability != null else ""
	_text(
		holder,
		Vector2(13, 138),
		294,
		(
			"%s : %s" % [_word("ability"), ability_name]
			if not _word("ability").ends_with(":")
			else "%s %s" % [_word("ability"), ability_name]
		)
	)
	_text(holder, Vector2(13, 154), 294, _label(ability.description) if ability != null else "")


## A stat's EVs and IVs, beside its line.
func _numbers(holder: Node, line: int, stat: StringName) -> void:
	_text(
		holder,
		Vector2(216, FIRST_LINE + line * LINE),
		44,
		_label(texts_used["evs"], {"value": pokemon.evs.get(stat, 0)})
	)
	_text(
		holder,
		Vector2(262, FIRST_LINE + line * LINE),
		44,
		_label(texts_used["ivs"], {"value": pokemon.ivs.get(stat, 0)})
	)


## Moves: the four moves, their type and PP, the move under the cursor's
## details.
func _show_moves(holder: Node) -> void:
	_list_moves(holder, false)
	if pokemon.moves.is_empty():
		return
	var cursor := clampi(move_cursor, 0, pokemon.moves.size() - 1)
	var move: WgMove = _move(pokemon.moves[cursor].move)
	if move == null:
		return
	_line(holder, 0, 0, _word("type"), ", ".join(_type_names([move.type])))
	_line(holder, 1, 0, _word("category"), _word(["physical", "special", "status"][move.category]))
	_line(holder, 2, 0, _word("power"), str(move.power) if move.power > 0 else _word("none"))
	_line(
		holder, 3, 0, _word("accuracy"), str(move.accuracy) if move.accuracy > 0 else _word("none")
	)
	_text(
		holder,
		Vector2(COLUMNS[0], FIRST_LINE + 4 * LINE),
		COLUMNS[1] + COLUMN_WIDTH - COLUMNS[0],
		_label(move.description)
	)


## Contest: the moves, their condition and PP; while picking, the move under
## the cursor's condition, appeal, jamming and what it does in contests,
## else the Pokémon's conditions and sheen.
func _show_contest(holder: Node) -> void:
	_list_moves(holder, true)
	if not picking:
		for at in CONDITIONS.size():
			var condition := CONDITIONS[at]
			_line(
				holder, at, 0, _word(String(condition)), str(pokemon.conditions.get(condition, 0))
			)
		_line(
			holder, CONDITIONS.size(), 0, _word("sheen"), str(pokemon.conditions.get(&"sheen", 0))
		)
		return
	var cursor := clampi(move_cursor, 0, pokemon.moves.size() - 1)
	var move: WgMove = _move(pokemon.moves[cursor].move)
	if move == null:
		return
	_line(holder, 0, 0, _word("condition"), _condition_word(move.contest_condition))
	_line(holder, 1, 0, _word("appeal"), str(move.appeal))
	_line(holder, 2, 0, _word("jam"), str(move.jam))
	_text(
		holder,
		Vector2(COLUMNS[0], FIRST_LINE + 3 * LINE),
		COLUMNS[1] + COLUMN_WIDTH - COLUMNS[0],
		_label(move.contest_description)
	)


## A move's contest condition's word; empty for none.
func _condition_word(condition: StringName) -> String:
	return _word(String(condition)) if condition in CONDITIONS else ""


## Ribbons: the rows shown, a ribbon's name each, the picked one marked
## and the title's with a star; the picked one's name, description and
## title; or that it has none.
func _show_ribbons(holder: Node) -> void:
	if pokemon.ribbons.is_empty():
		_text(
			holder,
			Vector2(COLUMNS[0], FIRST_LINE + 2 * LINE),
			2 * COLUMN_WIDTH,
			_word("no_ribbons")
		)
		return
	for at in RIBBON_COLUMNS * RIBBON_ROWS:
		var shown := ribbon_offset + at
		if shown >= pokemon.ribbons.size():
			break
		var ribbon := ribbon_of(pokemon.ribbons[shown])
		var marks := (
			("> " if shown == ribbon_cursor else "")
			+ ("* " if pokemon.title_ribbon == pokemon.ribbons[shown] else "")
		)
		_text(
			holder,
			Vector2(COLUMNS[at % 2], FIRST_LINE + floori(at / 2.0) * LINE),
			COLUMN_WIDTH,
			marks + (_label(ribbon.name) if ribbon != null else String(pokemon.ribbons[shown]))
		)
	var picked := picked_ribbon()
	if picked == null:
		return
	_text(holder, Vector2(13, 138), 294, _label(picked.name))
	_text(holder, Vector2(13, 154), 294, _label(picked.description))
	_text(holder, Vector2(13, 186), 294, title_line(picked))


## The four moves, each its name, type (its contest condition on Contest)
## and PP; the one under the cursor marked while picking or choosing.
func _list_moves(holder: Node, contest: bool) -> void:
	for at in pokemon.moves.size():
		var slot := pokemon.moves[at]
		var move: WgMove = _move(slot.move)
		var place := MOVE_PLACES[at] if at < MOVE_PLACES.size() else MOVE_PLACES[0]
		var shown := _text(
			holder,
			place,
			150,
			(
				"%s%s"
				% [
					"> " if (picking or choosing_move) and at == move_cursor else "",
					_label(move.name) if move != null else String(slot.move)
				]
			)
		)
		if at == move_held:
			shown.modulate = Color(0.5, 0.95, 0.5)
		var kind := ""
		if move != null:
			kind = (
				_condition_word(move.contest_condition)
				if contest
				else ", ".join(_type_names([move.type]))
			)
		_text(holder, place + Vector2(0, 14), 70, kind)
		_text(holder, place + Vector2(70, 14), 80, "%s %d/%d" % [_word("pp"), slot.pp, slot.max_pp])


## The keys' line: what each key does now; a key that does nothing is not
## named.
func _show_keys() -> void:
	if choosing_move:
		_put(keys, "%s  %s" % [_label(move_question), _word("key_cancel")])
		return
	if picking:
		_put(keys, "%s  %s" % [_word("key_switch"), _word("key_cancel")])
		return
	if picking_ribbon:
		var ribbon := picked_ribbon()
		_put(
			keys,
			(
				"%s  %s" % [_word("key_title"), _word("key_cancel")]
				if ribbon != null and ribbon.gives_title()
				else _word("key_cancel")
			)
		)
		return
	var parts: Array[String] = []
	if list.size() > 1:
		parts.append(_word("key_next"))
	if not pokemon.is_egg() and pages.size() > 1:
		parts.append("< " + _word("page_" + String(neighbour_page(-1))))
		parts.append(_word("page_" + String(neighbour_page(1))) + " >")
	if can_select():
		parts.append(_word("key_select"))
	parts.append(_word("key_quit"))
	_put(keys, "  ".join(parts))


## True if confirm picks something on the page shown: a move on Moves and
## Contest, a ribbon on Ribbons.
func can_select() -> bool:
	if page_shown in [&"moves", &"contest"]:
		return not pokemon.moves.is_empty()
	return page_shown == &"ribbons" and not pokemon.ribbons.is_empty()


## Its memo: when and where it was caught, at which level.
func memo() -> String:
	var day := Time.get_datetime_dict_from_unix_time(
		pokemon.caught_at + Time.get_time_zone_from_system().get("bias", 0) * 60
	)
	var zone: WgZone = (
		zones.find(pokemon.caught_in)
		if zones != null and not pokemon.caught_in.is_empty()
		else null
	)
	return _label(
		texts_used["met"],
		{
			"day": "%02d" % day["day"],
			"month": "%02d" % day["month"],
			"year": "%04d" % day["year"],
			"level": pokemon.caught_level,
			"zone": _label(zone.name) if zone != null else "",
		}
	)


## How close an egg is to hatching, as the reference's egg watch.
func _egg_text() -> String:
	var left := pokemon.steps_left
	return _word(
		(
			"egg_long"
			if left > 10240
			else ("egg_far" if left > 2560 else ("egg_close" if left > 1280 else "egg_soon"))
		)
	)


## Its number in the Pokédex shown; 0 if it is not in it.
func dex_number() -> int:
	return pokedex.number_of(pokemon.species) if pokedex != null else 0


## What its next level needs; 0 at the level limit.
func to_next_level() -> int:
	if pokemon.level >= _level_limit():
		return 0
	var form := pokemon.form_data()
	return maxi(
		(
			WgExperience.total(form.growth_rate if form != null else 0, pokemon.level + 1)
			- pokemon.experience
		),
		0
	)


## How far into its level it is, 0 to 1; 1 at the level limit.
func level_progress() -> float:
	if pokemon.level >= _level_limit():
		return 1.0
	var form := pokemon.form_data()
	var growth := form.growth_rate if form != null else 0
	var start := WgExperience.total(growth, pokemon.level)
	var span := WgExperience.total(growth, pokemon.level + 1) - start
	return clampf(float(pokemon.experience - start) / span, 0.0, 1.0) if span > 0 else 1.0


func _level_limit() -> int:
	return maker.level_limit if maker != null else 100


func _species_name() -> String:
	if pokemon.is_egg():
		return "wg.pokemon.egg"
	var found := pokemon.species_data()
	return found.name if found != null else String(pokemon.species)


func _type_names(ids: Array) -> Array[String]:
	var names: Array[String] = []
	for id: Variant in ids:
		var type: WgType = types.find(StringName(str(id))) if types != null else null
		names.append(_label(type.name) if type != null else String(id))
	return names


func _move(id: StringName) -> WgMove:
	return moves.find(id) if moves != null else null


func _item(id: StringName) -> WgItem:
	return items.item(id) if items != null and not id.is_empty() else null


func _config() -> WgSummaryConfig:
	var found: Resource = config.get_config(&"summary") if config != null else null
	return found if found is WgSummaryConfig else WgSummaryConfig.new()


## A line of the grid: `label` left in its column, `value` right; the
## label's `Label`, else the value's.
func _line(holder: Node, line: int, column: int, label: String, value := "") -> Label:
	var at := Vector2(COLUMNS[column], FIRST_LINE + line * LINE)
	var made: Label = null
	if not label.is_empty():
		made = _text(holder, at, COLUMN_WIDTH, label)
	if not value.is_empty():
		var right := _text(holder, at, COLUMN_WIDTH, value)
		right.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		if made == null:
			made = right
	return made


## The page's next label, kept or made once, set as a fresh one would be.
func _text(holder: Node, at: Vector2, width: float, text: String) -> Label:
	if _labels_used == _labels.size():
		var made := Label.new()
		made.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		holder.add_child(made)
		_labels.append(made)
	var label := _labels[_labels_used]
	_labels_used += 1
	label.visible = true
	label.position = at
	label.size = Vector2(width, LINE)
	label.autowrap_mode = (
		TextServer.AUTOWRAP_WORD_SMART if width > COLUMN_WIDTH else TextServer.AUTOWRAP_OFF
	)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.modulate = Color.WHITE
	label.text = text
	return label


## The page's next bar, kept or made once.
func _bar(holder: Node, at: Vector2, width: float, rate: float, color: Color) -> void:
	if _bars_used == _bars.size():
		var back := ColorRect.new()
		back.color = Color(0.1, 0.1, 0.1)
		back.add_child(ColorRect.new())
		holder.add_child(back)
		_bars.append(back)
	var bar := _bars[_bars_used]
	_bars_used += 1
	bar.visible = true
	bar.position = at
	bar.size = Vector2(width, 3)
	var fill := bar.get_child(0) as ColorRect
	fill.size = Vector2(ceilf(width * clampf(rate, 0.0, 1.0)), 3)
	fill.color = color


func _word(key: String) -> String:
	return _label(texts_used.get(key, key))


func _label(text: String, values := {}) -> String:
	return texts.label(text, values)


func _put(path: NodePath, text: String) -> void:
	var node := get_node_or_null(path) as Label
	if node != null:
		node.text = text
