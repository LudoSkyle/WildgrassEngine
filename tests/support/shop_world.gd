## A world for the shops' tests (feature 34): the bag screen's world with
## goods at prices: a Poké Ball (a ball, 200), a Premier Ball (a ball, no
## price), the Potion (300), an Antidote (no price), the Bell (kept once
## used, 500) and TM06 (a TM teaching Toxic, 3000); the `buy` sound.
extends "res://tests/support/bag_screen_world.gd"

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
