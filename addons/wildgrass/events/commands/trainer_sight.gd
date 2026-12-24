## A trainer that spotted the player walks up to it (feature 33, step 7d),
## its event's list waiting: it turns to the player; unless the player spoke
## to it (the action key), its `sound` (the `exclamation` sound by default)
## and emotion over it, 54 frames, next to the player too; its eye
## music over the map's, which comes back after the battle; it walks up a
## step at a time, the longer way first, the other when blocked, and stops
## where it is when both are; both face each other and its `text` is said.
class_name WgEventTrainerSight
extends WgEventCommand

## The emotion's wait: the reference's 54 frames.
const SURPRISE_SECONDS := 0.9

## The trainer (`Wildgrass.battles.trainers`) whose `eye_music` plays.
@export var trainer: StringName
## Its eye music, at `music_volume` and `music_pitch` (1: as the file);
## empty: the trainer's, else the `audio` config's `trainer_eye`.
@export var music: StringName
@export var music_volume := 1.0
@export var music_pitch := 1.0
## The effect played as it spots the player, at `sound_volume` and
## `sound_pitch`; empty: the `exclamation` sound.
@export var sound: StringName
@export var sound_volume := 1.0
@export var sound_pitch := 1.0
## Said once it stands next to the player (a key or words); empty: none.
@export_multiline var text := ""


func run(running: _Run) -> bool:
	var watcher := running.character(0)
	var player := running.character(-1)
	if watcher == null or player == null:
		return true
	var steps: Array[WgEventCommand] = [_Turn.new()]
	if not _spoken_to(running, watcher):
		var surprise := WgEventWait.new()
		surprise.seconds = SURPRISE_SECONDS
		var seen := _Surprise.new()
		seen.sound = sound
		seen.volume = sound_volume
		seen.pitch = sound_pitch
		steps.append_array([seen, surprise])
	var eye := _Eye.new()
	eye.music = music if not music.is_empty() else _eye_music(running)
	eye.volume = music_volume
	eye.pitch = music_pitch
	steps.append_array([eye, _WalkUp.new(), _Turn.new(true)])
	if not text.is_empty():
		var said := WgEventSay.new()
		said.text = text
		steps.append(said)
	running.child = (running.get_script() as GDScript).new(running.events, running.depth + 1)
	running.child.setup(steps, running.event)
	return true


func _eye_music(running: _Run) -> StringName:
	var battles: WgBattlesService = running.events.battles
	var found: WgTrainer = battles.trainers.find(trainer) if battles != null else null
	return found.eye_music if found != null else &""


## True if the player started this with the action key: seen so by the
## event's watch, or its page started by it.
static func _spoken_to(running: _Run, watcher: WgWalker) -> bool:
	if running.events.sight.was_spoken_to(watcher):
		return true
	var event := running.event
	return (
		event != null
		and event.page != null
		and event.page.trigger == WgEventPage.Trigger.ACTION
		and event.is_locked()
	)


## The trainer turns to the player; `both`: the player to it too.
class _Turn:
	extends WgEventCommand
	var both := false

	func _init(each := false) -> void:
		both = each

	func run(running: _Run) -> bool:
		var watcher := running.character(0)
		var player := running.character(-1)
		if watcher == null or player == null:
			return true
		if watcher.is_moving or player.is_moving:
			return false
		watcher.turn_toward(player)
		if both:
			player.turn_toward(watcher)
		return true


## Its `sound`, else the `exclamation` sound, and the emotion over the
## trainer.
class _Surprise:
	extends WgEventCommand
	var sound: StringName
	var volume := 1.0
	var pitch := 1.0

	func run(running: _Run) -> bool:
		var audio: WgAudioService = running.events.audio
		if audio != null and sound.is_empty():
			audio.play(&"exclamation")
		elif audio != null:
			audio.effect(sound, volume, pitch)
		var particles: WgParticlesService = running.events.particles
		if particles != null:
			particles.show(running.character(0), &"exclamation")
		return true


## The eye music over the map's: `music` at its volume and pitch, else
## the `trainer_eye` sound.
class _Eye:
	extends WgEventCommand
	var music: StringName
	var volume := 1.0
	var pitch := 1.0

	func run(running: _Run) -> bool:
		var audio: WgAudioService = running.events.audio
		if audio != null:
			audio.play_over(&"trainer_eye", music, volume, pitch)
		return true


## A step at a time toward the player, until next to it or blocked.
class _WalkUp:
	extends WgEventCommand

	func run(running: _Run) -> bool:
		var watcher := running.character(0)
		var player := running.character(-1)
		if watcher == null or player == null:
			return true
		if watcher.is_moving:
			return false
		var off := player.destination - watcher.destination
		if absi(off.x) + absi(off.y) <= 1:
			return true
		var across := Vector2i(signi(off.x), 0)
		var along := Vector2i(0, signi(off.y))
		var ways := [across, along] if absi(off.x) >= absi(off.y) else [along, across]
		for way: Vector2i in ways:
			if way != Vector2i.ZERO and watcher.step(way):
				return false
		# Blocked both ways: it stops where it is.
		return true
