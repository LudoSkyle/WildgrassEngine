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
const _SummaryPages := preload("res://addons/wildgrass/party/summary_pages.gd")
const _SummaryPicking := preload("res://addons/wildgrass/party/summary_picking.gd")
const _SummaryMemo := preload("res://addons/wildgrass/party/summary_memo.gd")
const _StatusWords := preload("res://addons/wildgrass/party/status_words.gd")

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
	"hatched_received": "wg.summary.hatched_received",
	"hatched_found": "wg.summary.hatched_found",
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
	"egg_received": "wg.summary.egg_received",
	"egg_found": "wg.summary.egg_found",
	"egg_received_long": "wg.summary.egg_received_long",
	"egg_found_long": "wg.summary.egg_found_long",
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

## The engine's page's labels and bars, kept and reused in order by every
## page (`summary_pages.gd`).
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
		return _SummaryPicking.choose_input(self, event)
	if picking:
		return _SummaryPicking.pick_input(self, event)
	if picking_ribbon:
		return _SummaryPicking.ribbon_input(self, event)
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


## The first ribbon of the rows shown, `offset` before, once the cursor is
## on ribbon `cursor`: a row on when it reaches the last row shown, a row
## back when it leaves the first, as the reference.
static func rows_shown_from(cursor: int, offset: int) -> int:
	if cursor >= offset + RIBBON_COLUMNS * (RIBBON_ROWS - 1):
		return offset + RIBBON_COLUMNS
	if cursor < offset:
		return offset - RIBBON_COLUMNS
	return offset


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
			shown_marks.append(_StatusWords.short(texts, pokemon.status, status_texts))
	_put(marks, "  ".join(shown_marks))
	_show_page()


func _show_page() -> void:
	var holder := get_node_or_null(page)
	if holder == null:
		return
	_SummaryPages.show(self, holder)
	_show_keys()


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


## Its memo: when and where it was caught, at which level; hatched, when
## and where its egg was got too.
func memo() -> String:
	return _SummaryMemo.met(self)


## An egg's memo: how, when and where it was got, then how close it is to
## hatching, as the reference's egg watch.
func _egg_text() -> String:
	return _SummaryMemo.egg(self)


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


func _move(id: StringName) -> WgMove:
	return moves.find(id) if moves != null else null


func _item(id: StringName) -> WgItem:
	return items.item(id) if items != null and not id.is_empty() else null


func _config() -> WgSummaryConfig:
	var found: Resource = config.get_config(&"summary") if config != null else null
	return found if found is WgSummaryConfig else WgSummaryConfig.new()


func _word(key: String) -> String:
	return _label(texts_used.get(key, key))


func _label(text: String, values := {}) -> String:
	return texts.label(text, values)


func _put(path: NodePath, text: String) -> void:
	var node := get_node_or_null(path) as Label
	if node != null:
		node.text = text
