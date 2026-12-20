## Studio's battle background (feature 33, step 9), picked as the
## reference's: a picture of the `battlebacks` folder beside the look's
## interface folder, named after the background an event chose (its
## file's), then after the system tag under the player
## (`WgStudioEvolutionScreen.background_name()`); each name first in its
## moment's forms (`_morning` then `_day`, `_day`, `_sunset` then `_night`,
## `_night`: the day and night on, outside), each of these and the name
## itself first in the foe trainers' (`_<picture>`). The first the game
## has, as a GIF or a picture: its GIF plays if it has one (`Played`), as
## the reference's; with none, the background given stays (none: the
## engine's sky and ground).
extends RefCounted

const _Look := preload("res://addons/wildgrass/studio/look/studio_look.gd")
const _GifReader := preload("res://addons/wildgrass/screen/gif_reader.gd")

## The reference's switches: the day and night on, then each moment's, with
## its forms.
const MOMENTS_ON := "switch_10"
const MOMENTS: Array[Array] = [
	["switch_13", ["morning", "day"]],
	["switch_11", ["day"]],
	["switch_14", ["sunset", "night"]],
	["switch_12", ["night"]],
]


## The background of `battle` on `screen`, `given` the one an event or the
## map chose; `given` if the game has none of its names. A GIF is a
## `Played`, its first frame shown.
static func picture(screen: WgStudioBattleScreen, battle: WgBattle, given: Texture2D) -> Texture2D:
	var maps: WgMapsService = screen.services.maps
	var outside := WgStudioEvolutionScreen.outside(maps)
	var bases: Array[String] = []
	if given != null and not given.resource_path.is_empty():
		bases.append(given.resource_path.get_file().get_basename())
	bases.append(
		WgStudioEvolutionScreen.background_name(
			WgStudioEvolutionScreen.tag_under_player(maps), outside
		)
	)
	var forms := moment_forms(screen.services.story, outside)
	var named := names(bases, forms, trainer_forms(battle))
	var folder := screen.look.interface_folder.path_join("../battlebacks").simplify_path()
	for name: String in named:
		var played := Played.of(_animation(screen.look, folder.path_join(name + ".gif")))
		if played != null:
			return played
		if _exists(folder.path_join(name + ".png")):
			return _Look.picture(screen.look, folder, name)
	return given


## Every name to look for, in order: for each of `bases`, its `forms`' each
## in the `trainers`' forms then alone, then its own in the trainers' forms,
## then it; each once.
static func names(bases: Array[String], forms: Array, trainers: Array[String]) -> Array[String]:
	var found: Array[String] = []
	for base: String in bases:
		var timed: Array[String] = []
		for form: String in forms:
			timed.append("%s_%s" % [base, form])
		for name: String in timed:
			for trainer: String in trainers:
				found.append("%s_%s" % [name, trainer])
		found.append_array(timed)
		for trainer: String in trainers:
			found.append("%s_%s" % [base, trainer])
		found.append(base)
	var once: Array[String] = []
	for name: String in found:
		if name not in once:
			once.append(name)
	return once


## The moment's forms: none with the day and night off, or inside.
static func moment_forms(story: WgStoryService, outside: bool) -> Array:
	if story == null or not outside or not story.check(MOMENTS_ON):
		return []
	for moment: Array in MOMENTS:
		if story.check(moment[0]):
			return moment[1]
	return []


## The foe trainers' forms: their pictures' names, each once.
static func trainer_forms(battle: WgBattle) -> Array[String]:
	var found: Array[String] = []
	for trainer: WgTrainer in battle.setup.trainers if battle != null else []:
		var picture := trainer.picture
		var name := picture.resource_path.get_file().get_basename() if picture != null else ""
		if not name.is_empty() and name not in found:
			found.append(name)
	return found


static func _exists(path: String) -> bool:
	return ResourceLoader.exists(path) or FileAccess.file_exists(path)


## The GIF at `path`, imported or read as it is; read once for the look,
## then kept; null if missing (nothing kept) or not a GIF.
static func _animation(look: WgStudioLookConfig, path: String) -> WgAnimatedPicture:
	var key := "animation " + path
	if not look.built.has(key):
		if ResourceLoader.exists(path):
			look.built[key] = load(path) as WgAnimatedPicture
		elif FileAccess.file_exists(path):
			look.built[key] = _GifReader.read(FileAccess.get_file_as_bytes(path))
		else:
			return null
	return look.built[key]


## A GIF background playing: each frame shown for its time, then the next,
## one a tick at most, round and round, on the screen's clock
## (`advance()`). Its frames are laid on one picture, shown as it changes.
class Played:
	extends ImageTexture

	## The GIF played.
	var animation: WgAnimatedPicture
	## The frame shown, and its picture.
	var frame := 0
	var canvas: Image
	## The time the frame shown has shown, in thousandths of a second.
	var _shown := 0.0

	## `played` showing its first frame; null if none.
	static func of(played: WgAnimatedPicture) -> Played:
		if played == null:
			return null
		var made := Played.new()
		made.animation = played
		made.canvas = Image.create_empty(played.size.x, played.size.y, false, Image.FORMAT_RGBA8)
		played.lay(made.canvas, 0)
		made.set_image(made.canvas)
		return made

	## The time moves by `seconds`: once the frame shown has shown its
	## time, the next shows, the time left kept; after the last, the first.
	func advance(seconds: float) -> void:
		_shown += seconds * 1000.0
		if _shown < animation.milliseconds(frame):
			return
		_shown -= animation.milliseconds(frame)
		# The next frame's part over the one shown; the first is whole.
		frame = (frame + 1) % animation.frame_count()
		animation.lay(canvas, frame)
		update(canvas)
