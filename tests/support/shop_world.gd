## A world for the shops' tests (feature 34): the bag screen's world with
## goods at prices: a Poké Ball (a ball, 200), a Premier Ball (a ball, no
## price), the Potion (300), an Antidote (no price), the Bell (kept once
## used, 500) and TM06 (a TM teaching Toxic, 3000); the `buy` sound.
extends "res://tests/support/bag_screen_world.gd"

## Pikachu's icon, once `pokemon_species()` made it.
var pikachu_icon: Texture2D
var _buy_path := ""


func _init(suite: GdUnitTestSuite) -> void:
	super(suite)
	var ball := item(&"poke_ball", "Poké Ball", &"medicine", "A ball.")
	ball.kind = &"ball"
	ball.plural = "Poké Balls"
	ball.price = 200
	var premier := item(&"premier_ball", "Premier Ball", &"medicine", "A rare ball.")
	premier.kind = &"ball"
	premier.plural = "Premier Balls"
	(items.item(&"potion") as WgItem).price = 300
	(items.item(&"bell") as WgItem).price = 500
	var tm := item(&"tm06", "TM06", &"key_items", "Teaches Toxic.")
	tm.kind = &"tech"
	tm.consumed = false
	tm.price = 3000
	tm.data = {"move": "toxic"}
	var toxic := WgMove.new()
	toxic.id = &"toxic"
	toxic.name = "Toxic"
	moves.register(toxic)
	var stream := AudioStreamWAV.new()
	stream.mix_rate = 8000
	var data := PackedByteArray()
	data.resize(4000)
	stream.data = data
	_buy_path = sandbox.root + "audio/effects/buy.wav"
	DirAccess.make_dir_recursive_absolute(_buy_path.get_base_dir())
	stream.save_to_wav(_buy_path)
	sandbox.write_json("config/audio.json", {"sounds": {"buy": {"kind": "effect", "name": "buy"}}})
	audio.setup()


## Pikachu (25, a Mouse Pokémon, its icon `pikachu_icon`), Meowth (52, two
## forms) and Eevee (133), for the Pokémon shops; a move and a nature for
## the maker.
func pokemon_species() -> void:
	pokemon.reset()
	var numbers := {&"pikachu": 25, &"meowth": 52, &"eevee": 133}
	for id: StringName in numbers:
		var kind := WgSpecies.new()
		kind.id = id
		kind.number = numbers[id]
		kind.name = str(id).capitalize()
		kind.genus = "%s Pokémon" % ("Mouse" if id == &"pikachu" else "Other")
		for number in 2 if id == &"meowth" else 1:
			var form := WgSpeciesForm.new()
			form.form = number
			for stat: StringName in [
				&"hp", &"attack", &"defense", &"speed", &"special_attack", &"special_defense"
			]:
				form.base_stats[stat] = 40
			form.abilities.assign([&"static"])
			kind.forms.append(form)
		species.register(kind)
	pikachu_icon = ImageTexture.create_from_image(Image.create(8, 8, false, Image.FORMAT_RGBA8))
	(species.find(&"pikachu").forms[0] as WgSpeciesForm).pictures[&"icon"] = pikachu_icon
	var move := WgMove.new()
	move.id = &"tackle"
	moves.register(move)
	var nature := WgNature.new()
	nature.id = &"hardy"
	natures.register(nature)


## Opens the shop of `goods`.
func shop(goods: Variant, options := {}) -> WgShopScreen:
	return shops.open(goods, options)


## True while the `buy` sound plays.
func buy_playing() -> bool:
	for player: AudioStreamPlayer in audio.voices:
		if player.playing and audio._streams.get(_buy_path) == player.stream:
			return true
	return false


## The goods' names and prices shown in the list's rows.
func goods_rows(screen: WgShopScreen) -> Array:
	var shown := []
	for row: TreeItem in (screen.get_node("Box/List") as Tree).get_root().get_children():
		shown.append([row.get_text(0), row.get_text(1)])
	return shown


## A label of the screen, by its path.
func text_of(screen: WgShopScreen, path: String) -> String:
	return (screen.get_node(path) as Label).text


## The number asked and its cost, as shown.
func number() -> Array[String]:
	return [
		(dialogue.box.get_node("Number/Value") as Label).text,
		(dialogue.box.get_node("Cost/Amount") as Label).text
	]
