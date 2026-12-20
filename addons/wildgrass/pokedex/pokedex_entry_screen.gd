## A species' entry in the Pokédex: its picture, number, name and genus;
## once caught, its types, weight, height and description, else question
## marks. It cries as it shows, and at the config's `cry` key. Up and down go
## to the species seen before or after; the config's `forms` key shows the
## next form seen (and a form's female picture), the `buzzer` sound with no
## other; its `habitat` key opens the world map where the species lives
## (`world_map`, mode `habitat`), the `buzzer` sound with no world map;
## cancel goes back; the right button and the wheel are cancel, up and down
## (feature 44). A game's scene extends it (`_show_entry()`) and points
## `wildgrass/screens/pokedex_entry` to it.
##
## Opened by the Pokédex; arguments: `rows` and `index` (the list's). Or
## alone, by a script or a game (`species`, with `form` and `female`): that
## page only, as the reference's single page: cancel closes, the cry key
## cries a species seen; the forms and habitat keys buzz, up and down are not
## taken. It reads the engine's `species`, `types`, `pokedex`, `texts` and
## `dialogue` in its `services`.
class_name WgPokedexEntryScreen
extends WgScreen

## A kilogram in pounds, and a metre in inches, as the reference counts
## them.
const POUNDS_PER_KILOGRAM := 2.20462
const INCHES_PER_METRE := 39.3701
const _SpeciesData := preload("res://addons/wildgrass/pokemon/species_data.gd")
const _Types := preload("res://addons/wildgrass/pokemon/types.gd")
const _Pokedex := preload("res://addons/wildgrass/pokedex/pokedex.gd")
const _Dialogue := preload("res://addons/wildgrass/dialogue/dialogue.gd")
const _Texts := preload("res://addons/wildgrass/texts/texts.gd")

## It cries as it shows a species; false: only at the `cry` key (the
## reference's).
@export var cry_on_open := true
## Up and down go round, past the last species seen to the first; false:
## they stop at the ends.
@export var wraps := false
## The moves make no `cursor` sound (the reference's entry is silent).
@export var quiet_moves := false
## The highest form offered by the `forms` key: Studio numbers Mega
## Evolutions and other battle forms from 30.
@export var max_form := 29
## The figures after the decimal point of the weight and the height.
@export var size_decimals := 1
## The `habitat` key opens the world map; false: the key does nothing (a
## look whose world map is not drawn yet).
@export var shows_habitat := true

@export_group("Nodes")
@export var picture: NodePath = ^"Picture"
## A `Label`: the number and the name.
@export var title: NodePath = ^"Title"
## `Label`s shown once caught.
@export var genus: NodePath = ^"Details/Genus"
@export var type_names: NodePath = ^"Details/Types"
@export var weight_label: NodePath = ^"Details/Weight"
@export var height_label: NodePath = ^"Details/Height"
@export var description: NodePath = ^"Description"
## An `AudioStreamPlayer` for the cry.
@export var cry_player: NodePath = ^"Cry"

@export_group("Texts")
## `{number}`, `{name}`.
@export var title_text := "{number}  {name}"
## `{weight}` in kilograms, or `{pounds}`, written as the language writes
## a number: the language's line chooses its unit.
@export var weight_text := "wg.pokedex.weight"
## `{height}` in metres, or `{feet}` and `{inches}` (two figures).
@export var height_text := "wg.pokedex.height"
## What the language writes between a number's units and its decimals.
@export var decimal_text := "wg.decimal_point"
## Shown in place of what is known once caught.
@export var unknown_text := "?????"

var species: _SpeciesData
var types: _Types
var pokedex: _Pokedex
var dialogue: _Dialogue
var texts: _Texts
## The list's rows, and the index of the one shown.
var rows: Array[Dictionary] = []
var index := 0
## What the `forms` key goes through for the species shown: each
## `{form, female}`, every form seen, then its female picture if it has one.
var forms: Array[Dictionary] = []
## The one of `forms` shown.
var form_shown := 0
## Opened alone (`species`), not as a page of the list.
var alone := false


func _on_open(args: Dictionary) -> void:
	species = services.species
	types = services.types
	pokedex = services.pokedex
	dialogue = services.dialogue
	texts = services.texts
	alone = args.has("species")
	rows.assign(args.get("rows", []))
	index = int(args.get("index", 0))
	if alone and species != null:
		rows.assign(_alone_rows(args))
		index = 0
	if (
		species == null
		or types == null
		or dialogue == null
		or texts == null
		or index < 0
		or index >= rows.size()
	):
		push_error("pokedex entry screen: no species, types, dialogue, texts or row")
		close()
		return
	_show()


func _on_input(event: InputEvent) -> bool:
	if alone:
		return _on_input_alone(event)
	if dialogue.is_action(event, "cancel"):
		close()
	elif dialogue.is_action(event, "up"):
		_go(-1)
	elif dialogue.is_action(event, "down"):
		_go(1)
	elif pokedex != null and pokedex.is_action(event, "forms"):
		_next_form()
	elif pokedex != null and pokedex.is_action(event, "cry"):
		cry()
	elif shows_habitat and pokedex != null and pokedex.is_action(event, "habitat"):
		_open_habitat()
	else:
		return false
	return true


## The row shown, as the list gives it.
func row() -> Dictionary:
	return rows[index]


## The row shown with the form shown: its `form`, and `female` for a form's
## female picture.
func shown_row() -> Dictionary:
	var shown := row().duplicate()
	if form_shown < forms.size():
		shown["form"] = forms[form_shown]["form"]
		shown["female"] = forms[form_shown]["female"]
	else:
		shown["female"] = false
	return shown


## Plays the cry of the form shown.
func cry() -> void:
	var shown := shown_row()
	var form := species.form(shown["species"], shown["form"])
	var player := get_node_or_null(cry_player) as AudioStreamPlayer
	if player != null and form != null:
		player.stream = form.cry()
		if player.stream != null:
			player.play()


## `value` with `decimals` figures after the point, the language's
## `decimal_text` in its place (`310,00` in French).
func number_text(value: float, decimals: int) -> String:
	var written := String.num(value, decimals).pad_decimals(decimals)
	return written.replace(".", texts.label(decimal_text)) if decimals > 0 else written


## The weight of `form` in `weight_text`: in kilograms, or in pounds
## rounded up to the hundredth, each with `size_decimals` figures.
func weight_words(form: WgSpeciesForm) -> String:
	var pounds := ceilf(form.weight * POUNDS_PER_KILOGRAM * 100.0) / 100.0
	return texts.label(
		weight_text,
		{
			"weight": number_text(form.weight, size_decimals),
			"pounds": number_text(pounds, size_decimals)
		}
	)


## The height of `form` in `height_text`: in metres with `size_decimals`
## figures, or in whole feet and inches, the inches cut down.
func height_words(form: WgSpeciesForm) -> String:
	var inches := int(form.height * INCHES_PER_METRE)
	return texts.label(
		height_text,
		{
			"height": number_text(form.height, size_decimals),
			"feet": str(int(inches / 12.0)),
			"inches": "%02d" % (inches % 12)
		}
	)


## Shows `shown` (`shown_row()`): its fields, and the engine's nodes.
func _show_entry(shown: Dictionary) -> void:
	var found := species.find(shown["species"])
	var form := species.form(shown["species"], shown["form"])
	var caught: bool = shown.get("caught", false)
	var shown_picture := get_node_or_null(picture) as TextureRect
	if shown_picture != null:
		shown_picture.texture = (
			form.picture(&"front", false, shown.get("female", false)) if form != null else null
		)
	var named := form.name if form != null and not form.name.is_empty() else found.name
	_write(
		title,
		texts.label(
			title_text, {"number": WgPokedexScreen.number_text(shown), "name": texts.label(named)}
		)
	)
	_write(genus, texts.label(found.genus))
	var names: Array[String] = []
	for id in form.types if form != null else []:
		var type := types.find(id)
		names.append(texts.label(type.name) if type != null else str(id))
	_write(type_names, " / ".join(names) if caught else unknown_text)
	var known := caught and form != null
	_write(weight_label, weight_words(form) if known else unknown_text)
	_write(height_label, height_words(form) if known else unknown_text)
	var text := (
		form.description if form != null and not form.description.is_empty() else found.description
	)
	_write(description, texts.label(text) if caught else "")


func _show() -> void:
	forms = _forms_of(row())
	if alone:
		forms = [{"form": int(row().get("form", 0)), "female": bool(row().get("female", false))}]
	form_shown = 0
	for at in forms.size():
		if forms[at]["form"] == int(row().get("form", 0)) and not forms[at]["female"]:
			form_shown = at
	_show_entry(shown_row())
	# A species not seen, shown alone, cries never.
	if cry_on_open and row().get("seen", false):
		cry()


## Every form of `shown`'s species seen (up to `max_form`), each followed by
## its female picture when it has one and the species is not all one
## gender; none for a species not seen (the row's form shows).
func _forms_of(shown: Dictionary) -> Array[Dictionary]:
	var options: Array[Dictionary] = []
	var found := species.find(shown["species"])
	var seen: Array[int] = pokedex.forms_seen(shown["species"]) if pokedex != null else []
	for number in seen:
		var form := found.find_form(number) if found != null else null
		if form == null or number > max_form:
			continue
		options.append({"form": number, "female": false})
		if (
			form.female_rate >= 1.0
			and form.female_rate <= 99.0
			and form.has_picture(&"front_female")
		):
			options.append({"form": number, "female": true})
	return options


## Alone: cancel closes, the cry key cries a species seen (else nothing),
## the forms and habitat keys buzz; nothing else is taken.
func _takes_pointer_keys() -> bool:
	return true


func _on_input_alone(event: InputEvent) -> bool:
	if dialogue.is_action(event, "cancel"):
		close()
	elif pokedex != null and pokedex.is_action(event, "cry"):
		if row().get("seen", false):
			cry()
		else:
			take_quietly()
	elif (
		pokedex != null
		and (pokedex.is_action(event, "forms") or pokedex.is_action(event, "habitat"))
	):
		_buzz()
	else:
		return false
	return true


## The single row of species `species` shown alone, its `form` and
## `female` given, seen and caught as the Pokédex has it; none for a species
## unknown.
func _alone_rows(args: Dictionary) -> Array[Dictionary]:
	var id := StringName(str(args.get("species", "")))
	if species.find(id) == null:
		return []
	return [
		{
			"species": id,
			"form": int(args.get("form", 0)),
			"female": bool(args.get("female", false)),
			"number": pokedex.number_of(id) if pokedex != null else 0,
			"seen": pokedex != null and pokedex.is_seen(id),
			"caught": pokedex != null and pokedex.is_caught(id),
		}
	]


## The `buzzer` alone: the key taken without its own sound.
func _buzz() -> void:
	take_quietly()
	if services.audio != null:
		services.audio.play(&"buzzer")


## Opens the world map where the species shown lives, its form and gender
## shown with it; the `buzzer` sound
## with no world map, or for a species not seen.
func _open_habitat() -> void:
	var zones := services.zones
	if zones == null or zones.world_map_ids().is_empty() or not row().get("seen", false):
		_buzz()
		return
	var shown := shown_row()
	var args := {
		"mode": &"habitat",
		"species": shown["species"],
		"form": int(shown.get("form", 0)),
		"female": shown["female"],
	}
	services.screens.open(&"world_map", args)


## To the next of `forms`; the `buzzer` sound with no other.
func _next_form() -> void:
	take_quietly()
	if forms.size() < 2:
		if services.audio != null:
			services.audio.play(&"buzzer")
		return
	if services.audio != null:
		services.audio.play(&"confirm")
	form_shown = (form_shown + 1) % forms.size()
	_show_entry(shown_row())


## To the species seen before or after: round when `wraps`, else stopping
## at the ends.
func _go(step: int) -> void:
	if quiet_moves:
		take_quietly()
	var at := index
	for _tried in rows.size():
		at += step
		if wraps:
			at = wrapi(at, 0, rows.size())
		elif at < 0 or at >= rows.size():
			return
		if at == index:
			return
		if rows[at].get("seen", false):
			index = at
			_show()
			return


func _write(path: NodePath, text: String) -> void:
	var label := get_node_or_null(path) as Label
	if label != null:
		label.text = text
