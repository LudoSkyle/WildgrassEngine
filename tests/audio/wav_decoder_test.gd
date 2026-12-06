extends GdUnitTestSuite

const WavDecoder := preload("res://addons/wildgrass/audio/wav_decoder.gd")
const Wavs := preload("res://tests/support/adpcm_wavs.gd")
const Sandbox := preload("res://tests/support/sandbox.gd")

var _sandbox: Sandbox


func before_test() -> void:
	_sandbox = Sandbox.new()


func after_test() -> void:
	_sandbox.cleanup()


## The samples of a 16-bit PCM WAV file made by the decoder: what follows
## its 44-byte header.
static func _samples(pcm: PackedByteArray) -> PackedByteArray:
	return pcm.slice(44)


## Its header: format, channels, rate, bytes a second, frame size, bits,
## and the sizes of the file and of its samples.
static func _header(pcm: PackedByteArray) -> Array:
	return [
		pcm.slice(0, 4).get_string_from_ascii(),
		pcm.slice(8, 16).get_string_from_ascii(),
		pcm.decode_u32(16),
		pcm.decode_u16(20),
		pcm.decode_u16(22),
		pcm.decode_u32(24),
		pcm.decode_u32(28),
		pcm.decode_u16(32),
		pcm.decode_u16(34),
		pcm.slice(36, 40).get_string_from_ascii(),
		pcm.decode_u32(4),
		pcm.decode_u32(40)
	]


## Where the chunk `id` of the WAV file `bytes` starts: its header.
static func _chunk_at(bytes: PackedByteArray, id: String) -> int:
	var at := 12
	while bytes.slice(at, at + 4).get_string_from_ascii() != id:
		var size := bytes.decode_u32(at + 4)
		at += 8 + size + (size & 1)
	return at


## `bytes` with its chunk `id` (its header and its bytes) taken out.
static func _without(bytes: PackedByteArray, id: String) -> PackedByteArray:
	var at := _chunk_at(bytes, id)
	var size := bytes.decode_u32(at + 4)
	var out := bytes.slice(0, at) + bytes.slice(at + 8 + size + (size & 1))
	out.encode_u32(4, out.size() - 8)
	return out


func _file(relative: String, bytes: PackedByteArray) -> String:
	var path := _sandbox.root + relative
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	FileAccess.open(path, FileAccess.WRITE).store_buffer(bytes)
	return path


func test_a_mono_wav_decodes_to_the_pcm_another_decoder_gives_up_to_its_fact_length() -> void:
	var pcm := WavDecoder.to_pcm(Wavs.bytes(Wavs.MONO))
	var expected := Wavs.bytes(Wavs.MONO_PCM).slice(0, Wavs.MONO_FRAMES * 2)
	assert_array(_header(pcm)).is_equal(
		[
			"RIFF",
			"WAVEfmt ",
			16,
			WavDecoder.PCM,
			1,
			22050,
			44100,
			2,
			16,
			"data",
			36 + expected.size(),
			expected.size()
		]
	)
	assert_that(_samples(pcm)).is_equal(expected)


func test_a_stereo_wav_cut_short_padded_and_followed_by_a_chunk_decodes_its_last_block_too(
) -> void:
	var pcm := WavDecoder.to_pcm(Wavs.bytes(Wavs.STEREO))
	var expected := Wavs.bytes(Wavs.STEREO_PCM)
	assert_int(expected.size()).is_equal(Wavs.STEREO_FRAMES * 4)
	assert_array(_header(pcm)).is_equal(
		[
			"RIFF",
			"WAVEfmt ",
			16,
			WavDecoder.PCM,
			2,
			48000,
			192000,
			4,
			16,
			"data",
			36 + expected.size(),
			expected.size()
		]
	)
	assert_that(_samples(pcm)).is_equal(expected)


func test_without_a_fact_chunk_every_frame_its_blocks_hold_is_decoded() -> void:
	var mono := _without(Wavs.bytes(Wavs.MONO), "fact")
	assert_that(_samples(WavDecoder.to_pcm(mono))).is_equal(Wavs.bytes(Wavs.MONO_PCM))
	assert_int(Wavs.bytes(Wavs.MONO_PCM).size()).is_equal(Wavs.MONO_BLOCKS_FRAMES * 2)
	var stereo := _without(Wavs.bytes(Wavs.STEREO), "fact")
	assert_that(_samples(WavDecoder.to_pcm(stereo))).is_equal(Wavs.bytes(Wavs.STEREO_PCM))


func test_a_fact_longer_than_the_blocks_stops_at_their_end() -> void:
	var mono := Wavs.bytes(Wavs.MONO)
	mono.encode_u32(_chunk_at(mono, "fact") + 8, 100000)
	assert_that(_samples(WavDecoder.to_pcm(mono))).is_equal(Wavs.bytes(Wavs.MONO_PCM))


func test_the_step_never_goes_under_16() -> void:
	# Predictor 0 (256, 0), step 16, last samples 100 and 0, every nibble 1:
	# each sample is the last plus the step, which 230/256 would bring
	# under 16.
	var block := PackedByteArray([0, 16, 0, 100, 0, 0, 0])
	for index in 57:
		block.append(0x11 if index < 8 else 0)
	var mono := Wavs.bytes(Wavs.MONO)
	var data := _chunk_at(mono, "data")
	mono = mono.slice(0, data) + "data".to_ascii_buffer() + PackedByteArray([64, 0, 0, 0]) + block
	mono.encode_u32(4, mono.size() - 8)
	mono.encode_u32(_chunk_at(mono, "fact") + 8, 18)
	var expected := PackedByteArray()
	expected.resize(36)
	for index in 18:
		expected.encode_s16(index * 2, 0 if index == 0 else 100 + 16 * (index - 1))
	assert_that(_samples(WavDecoder.to_pcm(mono))).is_equal(expected)


func test_an_odd_chunk_before_the_format_is_passed_with_its_pad() -> void:
	var mono := Wavs.bytes(Wavs.MONO)
	var listed := (
		mono.slice(0, 12)
		+ "LIST".to_ascii_buffer()
		+ PackedByteArray([3, 0, 0, 0, 1, 2, 3, 0])
		+ mono.slice(12)
	)
	listed.encode_u32(4, listed.size() - 8)
	assert_that(_samples(WavDecoder.to_pcm(listed))).is_equal(
		Wavs.bytes(Wavs.MONO_PCM).slice(0, Wavs.MONO_FRAMES * 2)
	)


func test_a_wav_godot_reads_or_a_broken_one_is_not_decoded() -> void:
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.data = PackedByteArray([1, 0, 2, 0])
	var pcm_path := _sandbox.root + "pcm.wav"
	stream.save_to_wav(pcm_path)
	var unknown_predictor := Wavs.bytes(Wavs.MONO)
	unknown_predictor[_chunk_at(unknown_predictor, "data") + 8] = 7
	var too_many_coefficients := Wavs.bytes(Wavs.MONO)
	too_many_coefficients.encode_u16(_chunk_at(too_many_coefficients, "fmt ") + 8 + 20, 8)
	var three_channels := Wavs.bytes(Wavs.MONO)
	three_channels.encode_u16(_chunk_at(three_channels, "fmt ") + 8 + 2, 3)
	for bytes: PackedByteArray in [
		FileAccess.get_file_as_bytes(pcm_path),
		unknown_predictor,
		too_many_coefficients,
		three_channels,
		"RIFF....WAVE".to_ascii_buffer(),
		"not a sound".to_ascii_buffer(),
		_without(Wavs.bytes(Wavs.MONO), "data")
	]:
		assert_int(WavDecoder.to_pcm(bytes).size()).is_equal(0)


func test_a_wav_s_codec_is_read_from_its_chunks_headers() -> void:
	var stream := AudioStreamWAV.new()
	stream.data = PackedByteArray([0, 0])
	stream.save_to_wav(_sandbox.root + "pcm.wav")
	var listed := Wavs.bytes(Wavs.MONO)
	var info := "LIST".to_ascii_buffer() + PackedByteArray([3, 0, 0, 0, 1, 2, 3])
	listed = listed.slice(0, 12) + info + PackedByteArray([0]) + listed.slice(12)
	_file("adpcm.wav", Wavs.bytes(Wavs.MONO))
	_file("listed.wav", listed)
	_sandbox.write("text.wav", "not a sound")
	_sandbox.write("riff.wav", "RIFF....WAVE")
	var other := FileAccess.get_file_as_bytes(_sandbox.root + "pcm.wav")
	other.encode_u32(8, 0x20495641)  # "AVI "
	_file("other.wav", other)
	var files := [
		"pcm.wav", "adpcm.wav", "listed.wav", "text.wav", "riff.wav", "other.wav", "none.wav"
	]
	var codecs := files.map(
		func(file: String) -> int: return WavDecoder.codec_of(_sandbox.root + file)
	)
	assert_array(codecs).is_equal(
		[WavDecoder.PCM, WavDecoder.MS_ADPCM, WavDecoder.MS_ADPCM, -1, -1, -1, -1]
	)


func test_a_stream_loaded_from_an_ms_adpcm_file_plays_its_pcm() -> void:
	var path := _file("audio/effects/tune.wav", Wavs.bytes(Wavs.STEREO))
	for stream: AudioStream in [WavDecoder.load_stream(path), WgAudioService.load_stream(path)]:
		var wav := stream as AudioStreamWAV
		assert_array([wav.format, wav.stereo, wav.mix_rate]).is_equal(
			[AudioStreamWAV.FORMAT_16_BITS, true, 48000]
		)
		assert_that(wav.data).is_equal(Wavs.bytes(Wavs.STEREO_PCM))


func test_a_cry_in_ms_adpcm_plays_its_pcm() -> void:
	var form := WgSpeciesForm.new()
	form.pictures[&"cry"] = _file("cries/0172.wav", Wavs.bytes(Wavs.MONO))
	var cry := form.cry() as AudioStreamWAV
	assert_array([cry.format, cry.stereo, cry.mix_rate]).is_equal(
		[AudioStreamWAV.FORMAT_16_BITS, false, 22050]
	)
	assert_that(cry.data).is_equal(Wavs.bytes(Wavs.MONO_PCM).slice(0, Wavs.MONO_FRAMES * 2))


func test_a_wav_godot_reads_loads_as_it_is() -> void:
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = 8000
	stream.data = PackedByteArray([10, 0, 20, 1])
	stream.save_to_wav(_sandbox.root + "plain.wav")
	var loaded := WavDecoder.load_stream(_sandbox.root + "plain.wav")
	assert_array([loaded.format, loaded.mix_rate, loaded.data]).is_equal(
		[AudioStreamWAV.FORMAT_16_BITS, 8000, PackedByteArray([10, 0, 20, 1])]
	)
	assert_object(WavDecoder.load_stream(_sandbox.root + "none.wav")).is_null()
