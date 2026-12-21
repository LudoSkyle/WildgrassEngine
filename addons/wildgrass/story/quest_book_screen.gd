## The quest book (feature 7), in Godot's theme: the quests of a category,
## the one chosen always first, the list running under it. Left and right
## go through the categories, main, side, finished, failed, never round;
## up and down move the list, stopping at its ends. Confirm unfolds the
## quest chosen; the view key (`view_action`) turns the part shown,
## description, earnings, goals; cancel folds it, then closes with the
## `cancel` sound. Unfolded, left and right turn the earnings' pages, up
## and down the goals' lines. No other key makes a sound, as the
## reference. The goal still to do comes under every part.
##
## A game's scene extends it (`_make_card()`, `_show_*()`) and points
## `wildgrass/screens/quests` to it. Opened by Studio's `quest_book`; it
## reads the engine's `quests`, `texts`, `dialogue`, `items` and `species`
## in its `services`.
class_name WgQuestBookScreen
extends WgScreen

const _Pointer := preload("res://addons/wildgrass/core/screens/pointer.gd")

const PRIMARY := &"primary"
const SECONDARY := &"secondary"
const FINISHED := &"finished"
const FAILED := &"failed"
## The categories, in the reference's order.
const CATEGORIES: Array[StringName] = [PRIMARY, SECONDARY, FINISHED, FAILED]
const DESCRIPTION := &"description"
const EARNINGS := &"earnings"
const GOALS := &"goals"
## The parts of a quest unfolded, in the order the view key turns them.
const VIEWS: Array[StringName] = [DESCRIPTION, EARNINGS, GOALS]
## The kinds of goal said differently when more than one is asked.
const COUNTED_KINDS: Array[StringName] = [&"beat_npc", &"obtain_egg", &"hatch_egg"]

## The cards made: the quests in view at once; 0: none, a look making its
## own.
@export var shown_rows := 7
## Earnings on a page.
@export var earnings_per_page := 4
## Goals' lines in view at once.
@export var goal_lines := 4
## The input action turning the part unfolded; empty: none.
@export var view_action := "ui_focus_next"
## Before a goal done; empty: none (the reference's look marks none).
@export var done_mark := "✓ "
## The cards of the quests finished and failed.
@export var finished_color := Color(0.7, 0.85, 0.7)
@export var failed_color := Color(0.9, 0.6, 0.6)
## The money earned's icon; none: no icon.
@export var money_icon: Texture2D

@export_group("Nodes")
## The container the cards are added to; the unfolded part goes after the
## first.
@export var list: NodePath = ^"List/Rows"
@export var scroll_bar: NodePath = ^"List/Bar"
## A `Control`: the unfolded part, moved under the first card.
@export var details: NodePath = ^"Details"
## `Label`s: the category, its arrows, the keys.
@export var category_label: NodePath = ^"Header/Category"
@export var left_arrow: NodePath = ^"Header/Left"
@export var right_arrow: NodePath = ^"Header/Right"
@export var keys_label: NodePath = ^"Keys"
## `Label`s of the unfolded part.
@export var description_label: NodePath = ^"Details/Box/Description"
@export var next_goal_label: NodePath = ^"Details/Box/Next"
## `Container`s of the earnings' cases and the goals' lines.
@export var earnings_box: NodePath = ^"Details/Box/Earnings"
@export var goals_box: NodePath = ^"Details/Box/Goals"

@export_group("Texts")
## Each category's name.
@export var category_texts: Dictionary[StringName, String] = {
	PRIMARY: "wg.quests.primary",
	SECONDARY: "wg.quests.secondary",
	FINISHED: "wg.quests.finished_list",
	FAILED: "wg.quests.failed_list",
}
## Each part's name, on the view key.
@export var view_texts: Dictionary[StringName, String] = {
	DESCRIPTION: "wg.quests.description",
	EARNINGS: "wg.quests.earnings",
	GOALS: "wg.quests.goals",
}
## `{confirm}`, `{cancel}`; unfolded, `{view}` (the next part), `{cancel}`.
@export var keys_text := "A {confirm}   B {cancel}"
@export var unfolded_keys_text := "X {view}   B {cancel}"
@export var select_text := "wg.quests.select"
@export var quit_text := "wg.quests.quit"
@export var back_text := "wg.quests.back"
## An earning's case: `{name}`, `{count}`.
@export var earning_text := "x{count} {name}"
## Why: Better than the reference: it writes "Money" and, for a Pokémon to
## catch of no species, "Creature" in English for every language; the
## engine's are keys.
@export var money_text := "wg.quests.money"
@export var egg_text := "wg.pokemon.egg"
## A Pokémon to catch of no species.
@export var any_pokemon_text := "wg.quests.any_pokemon"

var quests: WgQuestsService
var category := PRIMARY
## The quest chosen is unfolded.
var unfolded := false
## The part unfolded; kept when the quest folds, as the reference.
var view := DESCRIPTION
## The earnings' page shown, and the first goal's line in view.
var earnings_page := 0
var goals_top := 0
## A look's animation plays: keys are taken and do nothing.
var busy := false

var _lists: Dictionary[StringName, Array] = {}
var _indexes: Dictionary[StringName, int] = {}
var _cards: Array[Control] = []
## The unfolded part's nodes, found before it moves under the first card.
var _found: Dictionary[NodePath, Node] = {}


func _on_open(_args: Dictionary) -> void:
	quests = services.quests
	if quests == null or services.texts == null or services.dialogue == null:
		push_error("quest book: no quests, texts or dialogue service")
		close()
		return
	var active := quests.in_state(WgQuestsService.ACTIVE)
	_lists[PRIMARY] = active.filter(func(id: StringName) -> bool: return quests.quest(id).primary)
	_lists[SECONDARY] = active.filter(
		func(id: StringName) -> bool: return not quests.quest(id).primary
	)
	_lists[FINISHED] = quests.in_state(WgQuestsService.FINISHED)
	_lists[FAILED] = quests.in_state(WgQuestsService.FAILED)
	for each in CATEGORIES:
		_indexes[each] = 0
	var box := get_node_or_null(list)
	for slot in shown_rows:
		var card := _make_card()
		_cards.append(card)
		if box != null:
			box.add_child(card)
		_Pointer.listen(card, point_at.bind(slot), click_on.bind(slot))
	if not _cards.is_empty():
		_Pointer.scroll_at_edges(self, _cards, _can_step)
	for pair: Array in [[left_arrow, -1], [right_arrow, 1]]:
		var arrow := get_node_or_null(pair[0] as NodePath) as Control
		if arrow != null:
			_Pointer.listen(arrow, _no_point, click_category.bind(pair[1]))
	for path: NodePath in [details, description_label, next_goal_label, earnings_box, goals_box]:
		_found[path] = get_node_or_null(path)
	var unfolded_part := _node(details)
	if box != null and unfolded_part != null:
		unfolded_part.reparent(box, false)
		box.move_child(unfolded_part, mini(1, box.get_child_count() - 1))
	_show_all()


func _on_input(event: InputEvent) -> bool:
	var dialogue := services.dialogue
	var key := ""
	for each: String in ["cancel", "confirm", "up", "down", "left", "right"]:
		if dialogue.is_action(event, each):
			key = each
			break
	if key.is_empty() and _pressed(event, view_action):
		key = "view"
	if key.is_empty():
		return false
	if key != "cancel" or unfolded or busy:
		take_quietly()
	if busy:
		return true
	match key:
		"cancel":
			if unfolded:
				fold()
			else:
				close()
		"confirm":
			unfold()
		"view":
			turn_view()
		"up", "down":
			var step := -1 if key == "up" else 1
			if unfolded:
				scroll_goals(step)
			else:
				move(step)
		_:
			var step := -1 if key == "left" else 1
			if unfolded:
				turn_earnings(step)
			else:
				change_category(step)
	return true


## Unfolded, up and down go once a press, as left and right always.
func _repeats(key: String) -> bool:
	return key in ["up", "down"] and not unfolded


## The quests listed in `of`, in their order.
func listed(of: StringName = category) -> Array[StringName]:
	var found: Array[StringName] = []
	found.assign(_lists.get(of, []))
	return found


## The place of the quest chosen in the category shown.
func index() -> int:
	return _indexes.get(category, 0)


## The quest chosen, first of the list; empty if the category has none.
func selected() -> StringName:
	var shown := listed()
	return shown[index()] if index() < shown.size() else &""


## To the category `step` away, never round; false if there is none.
func change_category(step: int) -> bool:
	var at := clampi(CATEGORIES.find(category) + step, 0, CATEGORIES.size() - 1)
	if unfolded or CATEGORIES[at] == category:
		return false
	var before := category
	category = CATEGORIES[at]
	_show_category(before)
	return true


## Moves the list `step` quests on, stopping at its ends; false if it did
## not move.
func move(step: int) -> bool:
	var at := index() + step
	if unfolded or at < 0 or at >= listed().size():
		return false
	_indexes[category] = at
	_show_list(step)
	return true


## The pointer over the quest `slot` places under the one chosen: nothing
## (feature 45). The chosen quest heads the list, so moving to another
## would slide the list under the pointer; the list's edges step it
## (`_Pointer.scroll_at_edges`), a click chooses.
func point_at(_slot: int) -> void:
	pass


## A click on the quest `slot` places under the one chosen: the list moved
## to it, then unfolded, as confirm.
func click_on(slot: int) -> void:
	if not _pointable(slot):
		return
	if slot != 0:
		move(slot)
	unfold()


## A click on a category's arrow: the category `step` away.
func click_category(step: int) -> void:
	if not busy and not is_closed():
		change_category(step)


## Unfolds the quest chosen, its earnings and goals from their start; false
## with none, or unfolded already.
func unfold() -> bool:
	if unfolded or selected().is_empty():
		return false
	unfolded = true
	earnings_page = 0
	goals_top = 0
	_show_unfolded()
	return true


func fold() -> bool:
	if not unfolded:
		return false
	unfolded = false
	_show_unfolded()
	return true


## Unfolded, the next part, round.
func turn_view() -> bool:
	if not unfolded:
		return false
	view = VIEWS[(VIEWS.find(view) + 1) % VIEWS.size()]
	_show_view()
	return true


## The earnings' page `step` away, round, when they take more than a page.
## Why: Better than the reference: it counts `size / 4 + 1` pages, an
## empty one last when the earnings fill their pages (8, 12…); here as many
## pages as they fill.
func turn_earnings(step: int) -> bool:
	var pages := earnings_pages(selected())
	if not unfolded or view != EARNINGS or pages < 2:
		return false
	earnings_page = posmod(earnings_page + step, pages)
	_show_view()
	return true


## The goals' lines `step` on, stopping when the last shows.
func scroll_goals(step: int) -> bool:
	var top := clampi(goals_top + step, 0, last_goals_top())
	if not unfolded or view != GOALS or top == goals_top:
		return false
	goals_top = top
	_show_view()
	return true


## The first line in view when the goals show their last.
func last_goals_top() -> int:
	return maxi(goals(selected()).size() - goal_lines, 0)


## The goals shown of quest `id`, the hidden ones left out: `{text, done}`.
func goals(id: StringName) -> Array[Dictionary]:
	var shown: Array[Dictionary] = []
	var found := quests.quest(id) if not id.is_empty() else null
	if found == null:
		return shown
	for at in found.objectives.size():
		if quests.is_revealed(id, at):
			shown.append({"text": goal_text(id, at), "done": quests.is_done(id, at)})
	return shown


## The first goal shown still to do, or "".
func next_goal(id: StringName) -> String:
	for goal in goals(id):
		if not goal["done"]:
			return goal["text"]
	return ""


## Goal `at` of quest `id` as the book says it: its own `text`, else its
## kind's, `wg.quests.goal.<kind>` (`_many` for more than one of some),
## with `{name}`, `{amount}` and `{found}` (counted, at most the amount).
func goal_text(id: StringName, at: int) -> String:
	var objective := quests.quest(id).objectives[at]
	var texts := services.texts
	if not objective.text.is_empty():
		return texts.label(objective.text)
	var key := "wg.quests.goal." + objective.kind
	if objective.kind in COUNTED_KINDS and objective.amount > 1:
		key += "_many"
	var values := {
		"name": _goal_name(objective),
		"amount": objective.amount,
		"found": quests.progress(id, at),
	}
	return texts.label(key, values)


## The earnings of quest `id` as the cases show them: `{name, count, icon}`.
func earnings(id: StringName) -> Array[Dictionary]:
	var shown: Array[Dictionary] = []
	var found := quests.quest(id) if not id.is_empty() else null
	if found == null:
		return shown
	for earning in found.earnings:
		shown.append(_earning(earning))
	return shown


func earnings_pages(id: StringName) -> int:
	return maxi(ceili(earnings(id).size() / float(maxi(earnings_per_page, 1))), 1)


## The wheel and the right button reach the book as keys.
func _takes_pointer_keys() -> bool:
	return true


## The pointer is read on a quest shown, nothing playing; `move()` and
## `unfold()` refuse the rest, an unfolded quest among it.
func _pointable(slot: int) -> bool:
	return not busy and not is_closed() and index() + slot < listed().size()


## The list's edges step it folded only: unfolded, up and down move the
## goals' lines. Its keys stop at the list's ends.
func _can_step(_direction: int) -> bool:
	return not unfolded


## An arrow has no cursor: the pointer over it does nothing.
func _no_point() -> void:
	pass


## A card of the list, empty: made once a slot as the screen opens. The
## engine's is a button.
func _make_card() -> Control:
	var card := Button.new()
	card.alignment = HORIZONTAL_ALIGNMENT_LEFT
	card.toggle_mode = true
	card.focus_mode = Control.FOCUS_NONE
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	return card


## The category shown changed from `before`. The engine's draws it all
## again; a look may slide the lists.
func _show_category(_before: StringName) -> void:
	_show_all()


## The list moved `step` quests. The engine's draws it again.
func _show_list(_step: int) -> void:
	_show_all()


## The quest chosen unfolded or folded.
func _show_unfolded() -> void:
	_show_all()


## The part unfolded, its page or its lines changed.
func _show_view() -> void:
	_show_all()


func _show_all() -> void:
	var texts := services.texts
	var shown := listed()
	var at_category := CATEGORIES.find(category)
	_set_text(category_label, texts.label(category_texts.get(category, String(category))))
	_set_visible(left_arrow, at_category > 0)
	_set_visible(right_arrow, at_category < CATEGORIES.size() - 1)
	for slot in _cards.size():
		var id: StringName = shown[index() + slot] if index() + slot < shown.size() else &""
		var card := _cards[slot]
		card.visible = not id.is_empty()
		if card is Button and not id.is_empty():
			(card as Button).text = texts.label(quests.quest(id).name)
			(card as Button).set_pressed_no_signal(slot == 0)
			card.modulate = (
				finished_color
				if category == FINISHED
				else (failed_color if category == FAILED else Color.WHITE)
			)
	var bar := get_node_or_null(scroll_bar) as ScrollBar
	if bar != null:
		bar.max_value = maxi(shown.size(), 1)
		bar.page = 1
		bar.value = index()
		bar.visible = shown.size() > 1
	_set_visible(details, unfolded)
	if unfolded:
		_show_details()
	var next := VIEWS[(VIEWS.find(view) + 1) % VIEWS.size()]
	_set_text(
		keys_label,
		(
			texts
			. label(
				unfolded_keys_text if unfolded else keys_text,
				{
					"confirm": texts.label(select_text),
					"cancel": texts.label(back_text if unfolded else quit_text),
					"view": texts.label(view_texts.get(next, String(next))),
				}
			)
		)
	)


func _show_details() -> void:
	var id := selected()
	var found := quests.quest(id)
	_set_visible(description_label, view == DESCRIPTION)
	_set_text(description_label, services.texts.label(found.description))
	_set_text(next_goal_label, next_goal(id))
	var cases := _node(earnings_box) as CanvasItem
	if cases != null:
		cases.visible = view == EARNINGS
		_clear(cases)
		var all := earnings(id)
		var first := earnings_page * earnings_per_page
		for at in range(first, mini(first + earnings_per_page, all.size())):
			cases.add_child(_earning_case(all[at]))
	var lines := _node(goals_box) as CanvasItem
	if lines != null:
		lines.visible = view == GOALS
		_clear(lines)
		var all := goals(id)
		# Why: Better than the reference: its arrows show from 8 goals on
		# (`max_index <= 3` hides them), though the lines move from 5; here
		# each shows while the lines can move its way.
		lines.add_child(_line("▲" if goals_top > 0 else ""))
		for at in range(goals_top, mini(goals_top + goal_lines, all.size())):
			var mark := done_mark if all[at]["done"] else ""
			lines.add_child(_line(mark + str(all[at]["text"])))
		lines.add_child(_line("▼" if goals_top < last_goals_top() else ""))


func _earning_case(earning: Dictionary) -> Control:
	var case := HBoxContainer.new()
	var icon := TextureRect.new()
	icon.texture = earning["icon"]
	icon.custom_minimum_size = Vector2(16, 16)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	case.add_child(icon)
	case.add_child(
		_line(
			services.texts.label(earning_text, {"name": earning["name"], "count": earning["count"]})
		)
	)
	return case


func _earning(earning: WgQuestEarning) -> Dictionary:
	var texts := services.texts
	var first: Variant = earning.args[0] if not earning.args.is_empty() else null
	match earning.kind:
		&"money":
			return {"name": texts.label(money_text), "count": int(first), "icon": money_icon}
		&"item":
			var item := (
				services.items.find(StringName(str(first)), false)
				if services.items != null
				else null
			)
			return {
				"name": texts.label(item.name) if item != null else str(first),
				"count": int(earning.args[1]) if earning.args.size() > 1 else 1,
				"icon": item.icon if item != null else null,
			}
		&"pokemon", &"egg":
			var options: Dictionary = first if first is Dictionary else {}
			var species_id := StringName(
				(
					str(options.get("species", options.get("id", "")))
					if first is Dictionary
					else str(first)
				)
			)
			var form := _form(species_id)
			var egg := earning.kind == &"egg"
			return {
				"name": texts.label(egg_text) if egg else _species_name(species_id),
				"count": 1,
				"icon": form.picture(&"egg_icon" if egg else &"icon") if form != null else null,
			}
	return {"name": String(earning.kind), "count": 1, "icon": null}


## Who or what a goal names: a character's name, an item's, a species'
## with what is asked of it.
func _goal_name(objective: WgQuestObjective) -> String:
	var texts := services.texts
	match objective.kind:
		&"speak_to", &"beat_npc":
			return objective.name if not objective.name.is_empty() else objective.target
		&"obtain_item":
			var item := (
				services.items.find(StringName(objective.target), false)
				if services.items != null
				else null
			)
			return texts.label(item.name) if item != null else objective.target
		&"see_pokemon", &"beat_pokemon":
			return _species_name(StringName(objective.target))
		&"catch_pokemon":
			return _caught_name(objective)
	return objective.target


## A Pokémon to catch: its species (or `any_pokemon_text`), then each
## condition, as the reference words it.
func _caught_name(objective: WgQuestObjective) -> String:
	var texts := services.texts
	var asked := objective.conditions
	var id := StringName(objective.target)
	if id.is_empty() and asked.has("number") and services.species != null:
		var numbered := services.species.of_number(int(asked["number"]))
		id = numbered.id if numbered != null else &""
	var said := _species_name(id) if not id.is_empty() else texts.label(any_pokemon_text)
	for type: Variant in asked.get("types", []):
		var found := services.types.find(StringName(str(type))) if services.types != null else null
		said += texts.label(
			"wg.quests.goal.type", {"type": texts.label(found.name) if found != null else str(type)}
		)
	if asked.has("nature"):
		var nature := (
			services.natures.find(StringName(str(asked["nature"])))
			if services.natures != null
			else null
		)
		said += texts.label(
			"wg.quests.goal.nature",
			{"nature": texts.label(nature.name) if nature != null else str(asked["nature"])}
		)
	if asked.has("min_level"):
		said += texts.label("wg.quests.goal.min_level", {"level": int(asked["min_level"])})
		if asked.has("max_level"):
			said += texts.label("wg.quests.goal.to_max_level", {"level": int(asked["max_level"])})
	elif asked.has("max_level"):
		said += texts.label("wg.quests.goal.max_level", {"level": int(asked["max_level"])})
	if asked.has("level"):
		said += texts.label("wg.quests.goal.level", {"level": int(asked["level"])})
	return said


func _species_name(id: StringName) -> String:
	var found := (
		services.species.find(id) if services.species != null and not id.is_empty() else null
	)
	return services.texts.label(found.name) if found != null else String(id)


func _form(id: StringName) -> WgSpeciesForm:
	if services.species == null or id.is_empty() or not services.species.has(id):
		return null
	return services.species.form(id)


func _pressed(event: InputEvent, action: String) -> bool:
	return not action.is_empty() and InputMap.has_action(action) and event.is_action_pressed(action)


func _line(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	return label


func _node(path: NodePath) -> Node:
	return _found[path] if _found.has(path) else get_node_or_null(path)


func _set_text(path: NodePath, text: String) -> void:
	var label := _node(path) as Label
	if label != null:
		label.text = text


func _set_visible(path: NodePath, shown: bool) -> void:
	var node := _node(path) as CanvasItem
	if node != null:
		node.visible = shown


static func _clear(box: Node) -> void:
	for child in box.get_children():
		box.remove_child(child)
		child.free()
