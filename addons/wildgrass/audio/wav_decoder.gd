## WAV files Godot does not read: those in Microsoft ADPCM (mono or
## stereo), decoded to 16-bit PCM; those whose extensible header holds PCM
## or float, their header written plain. Godot reads the PCM and float ones
## itself.
extends RefCounted

## A WAV's codec (its format tag).
const PCM := 1
const MS_ADPCM := 2
const FLOAT := 3
## An extensible header: its codec is its sub-format's.
const EXTENSIBLE := 0xFFFE
## The codecs played: Godot's, and the one decoded here.
const PLAYED: Array[int] = [PCM, MS_ADPCM, FLOAT]
## How the step changes after each nibble, by nibble, in 256ths.
const ADAPTATION: Array[int] = [
	230, 230, 230, 230, 307, 409, 512, 614, 768, 614, 512, 409, 307, 230, 230, 230
]
## The smallest step; the largest, so that it never overflows.
const MIN_DELTA := 16
const MAX_DELTA := 2796202  # 0x7fffffff / 768


## The codec of the WAV at `path`: its format tag; -1 if it is not a WAV.
## With `inner`, an extensible header's sub-format instead (EXTENSIBLE if
## its header is too short to hold one). Reads its chunks' headers only.
static func codec_of(path: String, inner := false) -> int:
	var file := FileAccess.open(path, FileAccess.READ)
	if (
		file == null
		or file.get_length() < 12
		or file.get_buffer(4).get_string_from_ascii() != "RIFF"
	):
		return -1
	file.get_32()
	if file.get_buffer(4).get_string_from_ascii() != "WAVE":
		return -1
	while file.get_position() + 8 <= file.get_length():
		var id := file.get_buffer(4).get_string_from_ascii()
		var size := file.get_32()
		if id == "fmt ":
			var tag := file.get_16() if size >= 2 else -1
			if not inner or tag != EXTENSIBLE or size < 26:
				return tag
			file.seek(file.get_position() + 22)
			return file.get_16()
		file.seek(file.get_position() + size + (size & 1))
	return -1


## The stream of the WAV at `path`, decoded first if Godot cannot read it;
## null if it cannot be read.
static func load_stream(path: String) -> AudioStreamWAV:
	var bytes := FileAccess.get_file_as_bytes(path)
	if _codec(bytes) == MS_ADPCM:
		bytes = to_pcm(bytes)
	return AudioStreamWAV.load_from_buffer(bytes) if not bytes.is_empty() else null


## The WAV file `bytes`, in Microsoft ADPCM, as a 16-bit PCM WAV file: the
## frames its `fact` chunk counts (all its blocks hold, if none), the last
## block's too when cut short. Empty if it is not MS ADPCM, or broken.
static func to_pcm(bytes: PackedByteArray) -> PackedByteArray:
	var chunks := _chunks(bytes)
	if not chunks.has("fmt ") or not chunks.has("data") or chunks["fmt "].y < 22:
		return PackedByteArray()
	var fmt := chunks["fmt "].x
	var channels := bytes.decode_u16(fmt + 2)
	var rate := bytes.decode_u32(fmt + 4)
	var block := bytes.decode_u16(fmt + 12)
	var coefficients := bytes.decode_u16(fmt + 20)
	if (
		bytes.decode_u16(fmt) != MS_ADPCM
		or channels < 1
		or channels > 2
		or block < 7 * channels
		or chunks["fmt "].y < 22 + 4 * coefficients
	):
		return PackedByteArray()
	var first := PackedInt32Array()
	var second := PackedInt32Array()
	for index in coefficients:
		first.append(bytes.decode_s16(fmt + 22 + 4 * index))
		second.append(bytes.decode_s16(fmt + 24 + 4 * index))
	var data := chunks["data"].x
	var end := data + chunks["data"].y
	@warning_ignore("integer_division")
	var frames := (
		(chunks["data"].y / block) * _frames_in(block, channels)
		+ _frames_in(chunks["data"].y % block, channels)
	)
	if chunks.has("fact") and chunks["fact"].y >= 4:
		frames = mini(frames, bytes.decode_u32(chunks["fact"].x))
	var samples := frames * channels
	var out := PackedByteArray()
	out.resize(44 + samples * 2)
	var at := 44
	var stop := 44 + samples * 2
	# Each channel's coefficients (x, y), step (d) and last two samples (a,
	# then b), kept in locals: the loop runs once a byte.
	var x0 := 0
	var y0 := 0
	var d0 := 0
	var a0 := 0
	var b0 := 0
	var x1 := 0
	var y1 := 0
	var d1 := 0
	var a1 := 0
	var b1 := 0
	var stereo := channels == 2
	var position := data
	while at < stop and position + 7 * channels <= end:
		var p0 := bytes[position]
		var p1 := bytes[position + 1] if stereo else 0
		if p0 >= coefficients or p1 >= coefficients:
			return PackedByteArray()
		x0 = first[p0]
		y0 = second[p0]
		d0 = bytes.decode_s16(position + channels)
		a0 = bytes.decode_s16(position + 3 * channels)
		b0 = bytes.decode_s16(position + 5 * channels)
		if stereo:
			x1 = first[p1]
			y1 = second[p1]
			d1 = bytes.decode_s16(position + 4)
			a1 = bytes.decode_s16(position + 8)
			b1 = bytes.decode_s16(position + 12)
		for sample: int in [b0, b1, a0, a1] if stereo else [b0, a0]:
			if at < stop:
				out.encode_s16(at, sample)
				at += 2
		# A byte holds two samples: the first channel's, then the second's
		# (stereo) or the next of the first (mono).
		for index in range(position + 7 * channels, mini(position + block, end)):
			if at >= stop:
				break
			var byte := bytes[index]
			var nibble := byte >> 4
			var sample := clampi(
				((a0 * x0 + b0 * y0) >> 8) + (nibble - ((nibble & 8) << 1)) * d0, -32768, 32767
			)
			out.encode_s16(at, sample)
			at += 2
			d0 = clampi((ADAPTATION[nibble] * d0) >> 8, MIN_DELTA, MAX_DELTA)
			b0 = a0
			a0 = sample
			if at >= stop:
				break
			nibble = byte & 15
			if stereo:
				sample = clampi(
					((a1 * x1 + b1 * y1) >> 8) + (nibble - ((nibble & 8) << 1)) * d1, -32768, 32767
				)
				d1 = clampi((ADAPTATION[nibble] * d1) >> 8, MIN_DELTA, MAX_DELTA)
				b1 = a1
				a1 = sample
			else:
				sample = clampi(
					((a0 * x0 + b0 * y0) >> 8) + (nibble - ((nibble & 8) << 1)) * d0, -32768, 32767
				)
				d0 = clampi((ADAPTATION[nibble] * d0) >> 8, MIN_DELTA, MAX_DELTA)
				b0 = a0
				a0 = sample
			out.encode_s16(at, sample)
			at += 2
		position += block
	out.resize(at)
	_write_header(out, channels, rate)
	return out


## How many frames a block of `size` bytes holds; 0 if too short for its
## header.
@warning_ignore("integer_division")
static func _frames_in(size: int, channels: int) -> int:
	return (size - 7 * channels) * 2 / channels + 2 if size >= 7 * channels else 0


## The format tag of the WAV file `bytes`; -1 if it is not one.
static func _codec(bytes: PackedByteArray) -> int:
	var chunks := _chunks(bytes)
	return (
		bytes.decode_u16(chunks["fmt "].x) if chunks.has("fmt ") and chunks["fmt "].y >= 2 else -1
	)


## The WAV file `bytes`, its extensible header holding PCM or float, with
## its header written plain: the same samples, its other chunks left out.
## Empty if it has no such header, or is broken.
static func to_plain(bytes: PackedByteArray) -> PackedByteArray:
	var chunks := _chunks(bytes)
	if not chunks.has("fmt ") or not chunks.has("data") or chunks["fmt "].y < 26:
		return PackedByteArray()
	var fmt := chunks["fmt "].x
	var codec := bytes.decode_u16(fmt + 24)
	if bytes.decode_u16(fmt) != EXTENSIBLE or codec not in [PCM, FLOAT]:
		return PackedByteArray()
	var data := chunks["data"]
	var out := PackedByteArray()
	out.resize(44)
	out.append_array(bytes.slice(data.x, data.x + data.y))
	out.encode_u32(0, 0x46464952)  # "RIFF"
	out.encode_u32(4, 36 + data.y)
	out.encode_u32(8, 0x45564157)  # "WAVE"
	out.encode_u32(12, 0x20746d66)  # "fmt "
	out.encode_u32(16, 16)
	for at in range(0, 16, 2):
		out.encode_u16(20 + at, bytes.decode_u16(fmt + at))
	out.encode_u16(20, codec)
	out.encode_u32(36, 0x61746164)  # "data"
	out.encode_u32(40, data.y)
	return out


## The chunks of the WAV file `bytes`, the first of each name: {name:
## (start, size)}, the size cut to the file's end. {} if it is not a WAV.
static func _chunks(bytes: PackedByteArray) -> Dictionary[String, Vector2i]:
	var chunks: Dictionary[String, Vector2i] = {}
	if (
		bytes.size() < 12
		or bytes.slice(0, 4).get_string_from_ascii() != "RIFF"
		or bytes.slice(8, 12).get_string_from_ascii() != "WAVE"
	):
		return chunks
	var at := 12
	while at + 8 <= bytes.size():
		var id := bytes.slice(at, at + 4).get_string_from_ascii()
		var size := bytes.decode_u32(at + 4)
		if not chunks.has(id):
			chunks[id] = Vector2i(at + 8, mini(size, bytes.size() - at - 8))
		at += 8 + size + (size & 1)
	return chunks


## Writes the header of a 16-bit PCM WAV file at the start of `out`, its
## samples after it.
static func _write_header(out: PackedByteArray, channels: int, rate: int) -> void:
	var size := out.size() - 44
	out.encode_u32(0, 0x46464952)  # "RIFF"
	out.encode_u32(4, 36 + size)
	out.encode_u32(8, 0x45564157)  # "WAVE"
	out.encode_u32(12, 0x20746d66)  # "fmt "
	out.encode_u32(16, 16)
	out.encode_u16(20, PCM)
	out.encode_u16(22, channels)
	out.encode_u32(24, rate)
	out.encode_u32(28, rate * channels * 2)
	out.encode_u16(32, channels * 2)
	out.encode_u16(34, 16)
	out.encode_u32(36, 0x61746164)  # "data"
	out.encode_u32(40, size)
