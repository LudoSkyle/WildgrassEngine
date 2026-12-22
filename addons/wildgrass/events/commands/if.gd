## A condition: the commands after it, at a greater indent, run when it
## holds; a `WgEventElse` at its indent runs otherwise. `negate` turns it
## over; `ALL` and `ANY` hold several. A part the engine cannot read yet
## makes the whole false.
class_name WgEventIf
extends WgEventCommand

enum Kind {
	## Switch `number` is on (`on`) or off.
	SWITCH,
	## Variable `number` compares to `value`, or to variable `value`.
	VARIABLE,
	## Local switch `letter` is on (`on`) or off: of the event, or of event
	## `event` of `map` (empty: the map the list started on).
	LOCAL_SWITCH,
	## The timer is on and shows at least (`on`) or at most `value` seconds;
	## off: false.
	TIMER,
	## Character `number` (-1 the player, 0 this event) faces `direction`.
	FACING,
	## The money is at least (`on`) or at most `value`.
	MONEY,
	## The bag holds the item `item`.
	ITEM,
	## The input action `action` is held.
	KEY,
	## A story condition, `condition` (feature 7).
	STORY,
	## A condition the engine cannot read yet (`about` says which): false.
	UNSUPPORTED,
	## Character `number` sees the player within `reach` cells ahead (or the
	## reach of its facing in `reaches`: down, left, right, up), nothing
	## between them; with `side`, in a band that wide on each side. Then
	## common event `then_common` starts, if any.
	PLAYER_SEEN,
	## The player on the line `direction` from character `number`, at most
	## `reach` cells, whatever stands between.
	PLAYER_IN_LINE,
	## The player at most `size.x` cells across and `size.y` along from
	## character `number`.
	PLAYER_IN_RECT,
	## The player's distance to character `number`, squared, at most `value`.
	PLAYER_IN_CIRCLE,
	## Character `number`'s cell from its map's origin, along `axis` (0: x,
	## 1: y), compares to `value`.
	CELL,
	## Each of `terms` holds.
	ALL,
	## One of `terms` holds.
	ANY,
	## `source`, a GDScript expression in the project's script words (feature
	## 22), is true.
	SCRIPT,
	## The last battle the list started ended with one of `results` (`won`,
	## `lost`, `fled`, `caught`, `blown_away`, `foe_fled`); none played:
	## false.
	BATTLE_RESULT,
	## The party's Pokémon at `number` (0 the first) passes `check` with
	## `what`; none there: false.
	POKEMON,
}
enum Comparison { EQUAL, AT_LEAST, AT_MOST, MORE, LESS, NOT_EQUAL }
## POKEMON: what is checked.
enum Check {
	## It has HP left, no egg.
	ALIVE,
	## The name it shows, translated, is `what`.
	NAMED,
	## It knows the move `what`, no egg.
	KNOWS,
	## It holds the item `what`.
	HOLDS,
	## Its ability is `what`.
	ABILITY,
	## Its status is `what` (empty: none).
	STATUS,
}

## The facings `reaches` follows.
const DIRECTIONS: Array[Vector2i] = [Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP]

@export var kind := Kind.SWITCH
@export var number := 1
@export var on := true
@export var comparison := Comparison.EQUAL
@export var value := 0
## VARIABLE: `value` is a variable's number.
@export var against_variable := false
@export var letter := "A"
@export var direction := Vector2i.DOWN
@export var item: StringName = &""
@export var action: StringName = &""
@export var condition := ""
@export var about := ""
@export var negate := false
## `ALL`, `ANY`: the conditions (`WgEventIf`), typed by their base: a script
## holding an array of its own type is never freed.
@export var terms: Array[WgEventCommand] = []
@export var reach := 1
@export var reaches: Array[int] = []
@export var side := 0
@export var size := Vector2i.ZERO
@export var axis := 0
@export var event := 0
@export var map: StringName = &""
@export var then_common := 0
## PLAYER_SEEN: only a player with a Pokémon able to fight (a trainer's
## sight: no battle could start otherwise).
@export var able_to_fight := false
## SCRIPT: the expression.
@export_multiline var source := ""
## BATTLE_RESULT: the results it holds for.
@export var results: Array[StringName] = []
## POKEMON: what is checked, and against what.
@export var check := Check.ALIVE
@export var what: StringName = &""


## A script condition (`SCRIPT`) may wait (`_Run.branch_on_script()`); any
## other, or one of `ALL` or `ANY`, answers at once.
func run(running: _Run) -> bool:
	if kind == Kind.SCRIPT:
		return running.branch_on_script(source, negate)
	return running.flow.branch(holds(running))


func holds(running: _Run) -> bool:
	var unread := _unread()
	if unread != null:
		running.events.report_unsupported("condition %s" % unread.about)
		return false
	return _holds(running) != negate


## The first part the engine cannot read, or null.
func _unread() -> WgEventIf:
	if kind == Kind.UNSUPPORTED:
		return self
	for term: WgEventCommand in terms if kind in [Kind.ALL, Kind.ANY] else []:
		var unread := (term as WgEventIf)._unread() if term is WgEventIf else null
		if unread != null:
			return unread
	return null


# One return per case of a single match: a table would read worse.
# gdlint: disable=max-returns
func _holds(running: _Run) -> bool:
	var story := running.story
	match kind:
		Kind.SWITCH:
			return story.has(StringName("switch_%d" % number)) == on
		Kind.VARIABLE:
			var left := int(story.value(StringName("variable_%d" % number)))
			var right := (
				int(story.value(StringName("variable_%d" % value))) if against_variable else value
			)
			return _compare(left, right)
		Kind.LOCAL_SWITCH:
			var flag := running.local_switch(letter, event, map)
			return not flag.is_empty() and story.has(flag) == on
		Kind.TIMER:
			var values := running.events.values
			if not values.is_timer_on():
				return false
			return values.timer_seconds() >= value if on else values.timer_seconds() <= value
		Kind.FACING:
			var walker := running.character(number)
			return walker != null and walker.facing == direction
		Kind.MONEY:
			var money := int(running.events.money())
			return money >= value if on else money <= value
		Kind.ITEM:
			return bool(running.events.has_item(item))
		Kind.KEY:
			return InputMap.has_action(action) and Input.is_action_pressed(action)
		Kind.STORY:
			return story.check(condition, running.event)
		Kind.PLAYER_SEEN:
			var watcher := running.character(number)
			if watcher == null:
				return false
			var seen: bool = running.events.sight.sees_player(
				watcher,
				reaches[DIRECTIONS.find(watcher.facing)] if reaches.size() == 4 else reach,
				side,
				able_to_fight
			)
			if seen and then_common > 0:
				running.events.start_common(then_common)
			return seen
		Kind.PLAYER_IN_LINE:
			return bool(
				running.events.sight.player_in_line(running.character(number), reach, direction)
			)
		Kind.PLAYER_IN_RECT:
			return bool(running.events.sight.player_in_rect(running.character(number), size))
		Kind.PLAYER_IN_CIRCLE:
			return bool(running.events.sight.player_in_circle(running.character(number), value))
		Kind.SCRIPT:
			return running.check_script(source)
		Kind.BATTLE_RESULT:
			return running.battle_result in results
		Kind.POKEMON:
			var party := running.events.party
			var pokemon := party.at(number) if party != null else null
			return pokemon != null and _passes(pokemon, running.events.texts)
		Kind.CELL:
			var walker := running.character(number)
			if walker == null:
				return false
			var at := walker.destination - Vector2i(running.events.map_origin_of(walker))
			return _compare(at.x if axis == 0 else at.y, value)
		Kind.ALL:
			return terms.all(
				func(term: WgEventCommand) -> bool:
					return term is WgEventIf and (term as WgEventIf).holds(running)
			)
		Kind.ANY:
			return terms.any(
				func(term: WgEventCommand) -> bool:
					return term is WgEventIf and (term as WgEventIf).holds(running)
			)
	return false


# gdlint: enable=max-returns


## Whether `pokemon` passes `check`; its name as `texts` shows it.
func _passes(pokemon: WgPokemon, texts: WgTextsService) -> bool:
	match check:
		Check.ALIVE:
			return pokemon.is_alive()
		Check.NAMED:
			var shown := pokemon.display_name()
			return (texts.label(shown) if texts != null else shown) == String(what)
		Check.KNOWS:
			return not pokemon.is_egg() and pokemon.knows(what)
		Check.HOLDS:
			return pokemon.held_item == what
		Check.ABILITY:
			return pokemon.ability == what
	return pokemon.status == what


func _compare(left: int, right: int) -> bool:
	match comparison:
		Comparison.EQUAL:
			return left == right
		Comparison.AT_LEAST:
			return left >= right
		Comparison.AT_MOST:
			return left <= right
		Comparison.MORE:
			return left > right
		Comparison.LESS:
			return left < right
	return left != right
