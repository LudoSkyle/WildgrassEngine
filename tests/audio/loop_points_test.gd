extends GdUnitTestSuite

# A music's loop points, from its LOOPSTART and LOOPLENGTH tags, on an Ogg
# Vorbis stream the tests put together: its headers (blocks of 256 and 2048
# samples, mode 0 short, mode 1 long) and audio packets of one mode each.
# The decoder's own trimming and looping were measured on the Sample's 48
# tagged musics: the seam is exact to the sample.

const LoopPoints := preload("res://addons/wildgrass/audio/loop_points.gd")
const World := preload("res://tests/support/walking_world.gd")

const SHORT := 0
const LONG := 1
## The audio pages: their packets' modes and where each page ends (the
## first block gives no sample; then a short after a long 576, short after
## short 128, long after short 576, long after long 1024).
const PAGES: Array = [[LONG, LONG, LONG, SHORT], [SHORT, SHORT, LONG, LONG, LONG], [LONG, LONG]]
const GRANULES: Array[int] = [2624, 5504, 7552]


## The stream: page 0 the identification header, page 1 the comment and
## setup headers, then `PAGES`; tagged with `tags`.
static func _stream(tags: Dictionary, modes := 2, zeros := false) -> AudioStreamOggVorbis:
	var stream := AudioStreamOggVorbis.new()
	stream.tags = tags
	stream.packet_sequence = _sequence(modes, zeros)
	return stream


static func _sequence(modes := 2, zeros := false) -> OggPacketSequence:
	var identification := PackedByteArray([1])
	identification.append_array("vorbis".to_ascii_buffer())
	identification.resize(30)
	identification[28] = (11 << 4) | 8
	var pages: Array = [[identification], [PackedByteArray([3]), _setup(modes, zeros)]]
	for page: Array in PAGES:
		var packets: Array = []
		for mode: int in page:
			packets.append(PackedByteArray([mode << 1, 0x55]))
		pages.append(packets)
	var sequence := OggPacketSequence.new()
	sequence.packet_data = pages
	var granules := PackedInt64Array([0, 0])
	granules.append_array(GRANULES)
	sequence.granule_positions = granules
	sequence.sampling_rate = 32000.0
	return sequence


## A setup header: "vorbis", 64 filler bits (all set, or all clear: then
## more modes could seem to end there), then the modes' count less one,
## `modes` modes (mode 0 short, the others long; window, transform and
## mapping 0) and the framing bit.
static func _setup(modes: int, zeros := false) -> PackedByteArray:
	var bits: Array[int] = []
	for _index in 64:
		bits.append(0 if zeros else 1)
	for index in 6:
		bits.append(((modes - 1) >> index) & 1)
	for mode in modes:
		bits.append(0 if mode == 0 else 1)
		for _index in 40:
			bits.append(0)
	bits.append(1)
	var bytes := PackedByteArray([5])
	bytes.append_array("vorbis".to_ascii_buffer())
	var start := bytes.size()
	bytes.resize(start + (bits.size() + 7) / 8)
	for index in bits.size():
		bytes[start + index / 8] |= bits[index] << (index % 8)
	return bytes


static func _modes(page: Array) -> Array:
	return page.map(func(packet: PackedByteArray) -> int: return packet[0] >> 1)


## The loop of `stream` to `end`, checked made.
func _looped(stream: AudioStreamOggVorbis) -> AudioStreamOggVorbis:
	var looped := LoopPoints.looped(stream)
	assert_object(looped).is_not_null()
	return looped


# The stream holds no real Vorbis data: Godot says so as it reads the
# headers. Its errors are not shown, the tests check what the stream holds.
func before_test() -> void:
	Engine.print_error_messages = false


func after_test() -> void:
	Engine.print_error_messages = true


func test_a_tagged_stream_ends_with_the_packet_of_its_loop_s_end_and_loops_to_its_start() -> void:
	var stream := _stream({"loopstart": "000001600", "looplength": "1250"})
	var looped := _looped(stream)
	assert_bool(looped.loop).is_true()
	assert_float(looped.loop_offset).is_equal(0.05)
	var sequence := looped.packet_sequence
	# 2624 at the first audio page's end, then 128 for each short block: the
	# second holds sample 2850.
	assert_int(sequence.packet_data.size()).is_equal(4)
	assert_array(_modes(sequence.packet_data[3])).is_equal([SHORT, SHORT])
	assert_array(Array(sequence.granule_positions)).is_equal([0, 0, 2624, 2850])
	assert_float(sequence.sampling_rate).is_equal(32000.0)
	assert_dict(looped.tags).is_equal(stream.tags)
	# The file's own stream untouched.
	assert_bool(stream.loop).is_false()
	assert_int(stream.packet_sequence.packet_data.size()).is_equal(5)


func test_a_loop_ending_a_block_keeps_it_and_one_ending_the_stream_keeps_it_whole() -> void:
	var looped := _looped(_stream({"LOOPSTART": "0", "LoopLength": "2752"}))
	assert_array(_modes(looped.packet_sequence.packet_data[3])).is_equal([SHORT])
	assert_int(looped.packet_sequence.granule_positions[3]).is_equal(2752)
	looped = _looped(_stream({"loopstart": "1000", "looplength": "1881"}))
	assert_array(_modes(looped.packet_sequence.packet_data[3])).is_equal([SHORT, SHORT, LONG])
	# Ending a page: that page whole, its first block giving no sample.
	looped = _looped(_stream({"loopstart": "1000", "looplength": "1624"}))
	assert_int(looped.packet_sequence.packet_data.size()).is_equal(3)
	assert_int((looped.packet_sequence.packet_data[2] as Array).size()).is_equal(4)
	assert_int(looped.packet_sequence.granule_positions[2]).is_equal(2624)
	var stream := _stream({"loopstart": "448", "looplength": "7104"})
	looped = _looped(stream)
	assert_object(looped.packet_sequence).is_same(stream.packet_sequence)
	assert_float(looped.loop_offset).is_equal(0.014)


func test_with_one_mode_no_mode_bit_is_read() -> void:
	var looped := _looped(_stream({"loopstart": "0", "looplength": "3000"}, 1))
	# Its one mode short: every block of 256, 128 samples each from 2624.
	assert_int((looped.packet_sequence.packet_data[3] as Array).size()).is_equal(3)


func test_the_modes_are_counted_by_the_count_before_them() -> void:
	# Clear bits before the count could be more modes: the count says two.
	var looped := _looped(_stream({"loopstart": "0", "looplength": "3100"}, 2, true))
	assert_array(_modes(looped.packet_sequence.packet_data[3])).is_equal([SHORT, SHORT, LONG])


func test_a_packet_of_no_mode_or_no_audio_gives_no_sample() -> void:
	var stream := _stream({"loopstart": "0", "looplength": "2800"}, 3)
	var pages: Array = stream.packet_sequence.packet_data
	(pages[3] as Array)[0] = PackedByteArray([3 << 1])
	(pages[3] as Array).insert(1, PackedByteArray([1]))
	stream.packet_sequence.packet_data = pages
	var looped := _looped(stream)
	# No mode 3 of three, no audio packet: then two short blocks, past 2800.
	assert_int((looped.packet_sequence.packet_data[3] as Array).size()).is_equal(4)


func test_no_loop_tags_a_loop_past_the_end_or_another_stream_give_none() -> void:
	for tags: Dictionary in [
		{},
		{"loopstart": "100"},
		{"looplength": "100"},
		{"loopstart": "100", "looplength": "0"},
		{"loopstart": "-1", "looplength": "100"},
		{"loopstart": "1e3", "looplength": "100"},
		{"loopstart": "100", "looplength": "7453"},
	]:
		assert_object(LoopPoints.looped(_stream(tags))).is_null()
	var wav := AudioStreamWAV.new()
	wav.tags = {"loopstart": "0", "looplength": "10"}
	assert_object(LoopPoints.looped(wav)).is_null()
	assert_object(LoopPoints.looped(null)).is_null()
	assert_object(LoopPoints.looped(AudioStreamOggVorbis.new())).is_null()


func test_a_stream_whose_headers_cannot_be_read_gives_none() -> void:
	var broken: Array[Callable] = [
		func(pages: Array) -> void: (pages[1] as Array)[1] = PackedByteArray([5, 0, 0]),
		func(pages: Array) -> void: (pages[1] as Array)[1][0] = 3,
		func(pages: Array) -> void: pages[0] = [PackedByteArray([1, 2])],
		func(pages: Array) -> void: (pages[0] as Array)[0][0] = 3,
		func(pages: Array) -> void: pages[1] = [PackedByteArray([3])],
	]
	for breaking: Callable in broken:
		var stream := _stream({"loopstart": "0", "looplength": "3100"})
		var pages: Array = stream.packet_sequence.packet_data.duplicate(true)
		breaking.call(pages)
		stream.packet_sequence.packet_data = pages
		assert_object(LoopPoints.looped(stream)).is_null()


func test_the_music_and_the_ambience_play_their_loop_and_a_jingle_none() -> void:
	var world := World.new(self)
	var path := world.sandbox.root + "audio/music/tagged.tres"
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	ResourceSaver.save(_stream({"loopstart": "0", "looplength": "3100"}), path)
	var jingle_path := path.get_base_dir().path_join("jingle.tres")
	ResourceSaver.save(_stream({"loopstart": "0", "looplength": "3100"}), jingle_path)
	world.audio.play_music(StringName(path))
	world.audio.play_ambience(StringName(path))
	world.audio.jingle(StringName(jingle_path))
	for player: AudioStreamPlayer in [world.audio.music.current, world.audio.ambience.current]:
		var stream := player.stream as AudioStreamOggVorbis
		assert_bool(stream.loop).is_true()
		assert_int(stream.packet_sequence.granule_positions[3]).is_equal(3100)
	var jingle := world.audio.jingle_player.stream as AudioStreamOggVorbis
	assert_int(jingle.packet_sequence.packet_data.size()).is_equal(5)
	world.audio.stop_music()
	world.root.free()
	world.cleanup()
