## A world for the tests of Studio's maps made Godot maps (feature 10 ter):
## a tiny Studio project it writes (a 4 × 4 map twice, an art tileset of two
## tiles, the special tilesets, a zone), the importer reading it, and what the
## tests write and import with it.
extends "res://tests/support/walking_world.gd"

const StudioMaps := preload("res://addons/wildgrass/studio/studio_maps.gd")

## Tiled's first gid of each tileset in the test map.
const ART := 1
const PASSAGES := 3
const TAGS := 147
const TERRAIN := 275
const KEY := Color8(0xf0, 0x5b, 0xa1)

## The Studio project's Data folder.
var data := ""
## The importer, writing into the sandbox's maps folder.
var importer: StudioMaps
## The suite the world is built for: `import_map()` asserts through it.
var _suite: GdUnitTestSuite


func _init(suite: GdUnitTestSuite) -> void:
	super(suite)
	_suite = suite
	data = sandbox.root + "Data/"
	_write_project()
	importer = StudioMaps.new(data, sandbox.root + "maps")
	importer.texture_of = func(path: String) -> Texture2D:
		return ImageTexture.create_from_image(Image.load_from_file(path))


## A picture of `columns` × `rows` Studio tiles (32 px), each 2 × 2 block of
## one colour, as Studio's are: `paint` gives the colour of a 16 px pixel.
func draw_picture(path: String, columns: int, rows: int, paint: Callable) -> void:
	var picture := Image.create(columns * 32, rows * 32, false, Image.FORMAT_RGBA8)
	for y in rows * 16:
		for x in columns * 16:
			var color: Color = paint.call(x, y)
			picture.fill_rect(Rect2i(x * 2, y * 2, 2, 2), color)
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	picture.save_png(path)


## A layer of the 4 × 4 map: `cells` maps a cell to its gid.
func csv(name: String, cells: Dictionary, extra := "") -> String:
	var rows: Array[String] = []
	for y in 4:
		var row: Array[String] = []
		for x in 4:
			row.append(str(cells.get(Vector2i(x, y), 0)))
		rows.append(",".join(row))
	return (
		(
			' <layer name="%s" width="4" height="4"%s>\n  <data '
			+ 'encoding="csv">\n%s\n</data>\n </layer>\n'
		)
		% [name, extra, ",\n".join(rows)]
	)


## Imports `symbol` and shows it as the current map.
func import_map(symbol := "map001") -> WgMap:
	importer.write_textures([symbol])
	_suite.assert_bool(importer.import_map(symbol)).is_true()
	importer.save_tile_set()
	var imported := (
		(load(sandbox.root + "maps/%s.tscn" % symbol) as PackedScene).instantiate() as WgMap
	)
	maps.host.add_child(imported)
	maps.current = imported
	return imported


func _tsx(name: String, image: String, columns: int, rows: int, trans: String) -> void:
	var key := ' trans="%s"' % trans if not trans.is_empty() else ""
	sandbox.write(
		"Data/Tiled/Tilesets/%s.tsx" % name,
		(
			(
				'<?xml version="1.0" encoding="UTF-8"?>\n<tileset '
				+ 'version="1.10" name="%s" tilewidth="32" tileheight="32" '
				+ 'tilecount="%d" columns="%d">\n <image '
				+ 'source="../Assets/%s"%s width="%d" '
				+ 'height="%d"/>\n</tileset>\n'
			)
			% [name, columns * rows, columns, image, key, columns * 32, rows * 32]
		)
	)


func _gzip(name: String, cells: Dictionary) -> String:
	var bytes := PackedByteArray()
	bytes.resize(64)
	for y in 4:
		for x in 4:
			bytes.encode_u32((y * 4 + x) * 4, cells.get(Vector2i(x, y), 0))
	return (
		(
			' <layer name="%s" width="4" height="4">\n  <data '
			+ 'encoding="base64" compression="gzip">%s</data>\n </layer>\n'
		)
		% [name, Marshalls.raw_to_base64(bytes.compress(FileAccess.COMPRESSION_GZIP))]
	)


func _write_project() -> void:
	var assets := data + "Tiled/Assets/"
	# Tile 0 red; tile 1 half the key colour, half a faint shadow.
	draw_picture(
		assets + "art.png",
		2,
		1,
		func(x: int, _y: int) -> Color:
			if x < 16:
				return Color.RED
			return KEY if x < 24 else Color(0, 0, 0, 15.0 / 255.0)
	)
	draw_picture(
		assets + "passages.png", 8, 18, func(_x: int, _y: int) -> Color: return Color.MAGENTA
	)
	draw_picture(assets + "prio_w.png", 8, 16, func(_x: int, _y: int) -> Color: return Color.WHITE)
	draw_picture(
		assets + "terrain_tag.png", 8, 2, func(_x: int, _y: int) -> Color: return Color.GRAY
	)
	_tsx("art", "art.png", 2, 1, "f05ba1")
	_tsx("passages", "passages.png", 8, 18, "ff00ff")
	_tsx("systemtags", "prio_w.png", 8, 16, "f05ba1")
	_tsx("terrain_tag", "terrain_tag.png", 8, 2, "")
	var ground := {}
	for y in 4:
		for x in 4:
			if Vector2i(x, y) != Vector2i(3, 3):
				ground[Vector2i(x, y)] = ART
	var tmx := (
		'<?xml version="1.0" encoding="UTF-8"?>\n<map version="1.10" '
		+ 'orientation="orthogonal" renderorder="right-down" width="4" '
		+ 'height="4" tilewidth="32" tileheight="32" infinite="0">\n'
	)
	tmx += (
		(
			' <tileset firstgid="%d" source="../Tilesets/art.tsx"/>\n '
			+ '<tileset firstgid="%d" '
			+ 'source="../Tilesets/passages.tsx"/>\n <tileset '
			+ 'firstgid="%d" source="../Tilesets/systemtags.tsx"/>\n '
			+ '<tileset firstgid="%d" '
			+ 'source="../Tilesets/terrain_tag.tsx"/>\n'
		)
		% [ART, PASSAGES, TAGS, TERRAIN]
	)
	tmx += csv("Ground_1", ground)
	tmx += csv("Hidden_1", {Vector2i(0, 0): ART + 1}, ' visible="0"')
	tmx += (
		' <group name="z=3">\n'
		+ csv("Roof", {Vector2i(1, 1): ART + 1, Vector2i(2, 1): ART + 1})
		+ csv("Top_5", {Vector2i(1, 1): ART})
		+ " </group>\n"
	)
	tmx += csv("Bridge_2", {Vector2i(0, 2): ART})
	tmx += _gzip("Flip_1", {Vector2i(2, 2): ART | 0x80000000})
	tmx += csv(
		"passages",
		{
			Vector2i(1, 0): PASSAGES + 15,
			Vector2i(2, 0): PASSAGES + 0x01,
			Vector2i(0, 1): PASSAGES + 0x80,
			Vector2i(3, 3): PASSAGES + 15
		},
		' visible="0"'
	)
	tmx += csv(
		"systemtags",
		{
			Vector2i(0, 0): TAGS + 1,
			Vector2i(1, 2): TAGS + 8,
			Vector2i(2, 3): TAGS,
			Vector2i(0, 2): TAGS + 5,
			Vector2i(3, 3): TAGS + 1
		},
		' visible="0"'
	)
	tmx += csv("systemtags_bridge1", {Vector2i(0, 2): TAGS + 18}, ' visible="0"')
	tmx += csv("terrain_tag", {Vector2i(2, 2): TERRAIN + 3}, ' visible="0"')
	tmx += "</map>\n"
	sandbox.write("Data/Tiled/Maps/001 Test.tmx", tmx)
	sandbox.write("Data/Tiled/Maps/002 Twin.tmx", tmx)
	for id: int in [1, 2]:
		sandbox.write_json(
			"Data/Studio/maps/map%03d.json" % id,
			{
				"klass": "Map",
				"id": id,
				"dbSymbol": "map%03d" % id,
				"tiledFilename": "00%d %s" % [id, "Test" if id == 1 else "Twin"]
			}
		)
	sandbox.write_json(
		"Data/Studio/zones/zone_0.json",
		{"klass": "Zone", "id": 0, "dbSymbol": "snowfield", "maps": [1]}
	)
