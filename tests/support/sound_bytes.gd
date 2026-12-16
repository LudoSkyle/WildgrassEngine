## Sound files' bytes for the tests: what each format opens with.
extends RefCounted

## An MPEG-1 layer III frame's header: 128 kb/s, 44.1 kHz, joint stereo.
const MP3_HEADER: Array[int] = [0xFF, 0xFB, 0x90, 0x64]
## Such a frame's length, without padding.
const MP3_FRAME := 417


## `frames` silent MP3 frames, with no tag.
static func mp3(frames := 8) -> PackedByteArray:
	var bytes := PackedByteArray()
	for _frame in frames:
		var frame := PackedByteArray(MP3_HEADER)
		frame.resize(MP3_FRAME)
		bytes.append_array(frame)
	return bytes


## An ID3 tag, then MP3 frames.
static func tagged_mp3() -> PackedByteArray:
	var bytes := "ID3".to_ascii_buffer()
	bytes.append_array(PackedByteArray([4, 0, 0, 0, 0, 0, 0]))
	bytes.append_array(mp3())
	return bytes


## The start of an Ogg page.
static func ogg() -> PackedByteArray:
	var bytes := "OggS".to_ascii_buffer()
	bytes.resize(28)
	return bytes


## `bytes` written at `path`, its folder made.
static func write(path: String, bytes: PackedByteArray) -> String:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	FileAccess.open(path, FileAccess.WRITE).store_buffer(bytes)
	return path
