## A music's loop points, read from its file's `LOOPSTART` and `LOOPLENGTH`
## tags (in samples, as many games' tools write them): the Ogg Vorbis stream
## made to end at the loop's end, to the sample, and to loop back to its
## start. The file's own stream is left untouched.
extends RefCounted

## The Vorbis packet types of the headers read.
const IDENTIFICATION := 1
const SETUP := 5
## A mode of the setup header, in bits: its block flag, its window and
## transform types (both 0) and its mapping.
const MODE_BITS := 41


## A copy of `stream` that plays to its `LOOPSTART` + `LOOPLENGTH` and
## loops back to its `LOOPSTART`; null if it has no such tags, is no Ogg
## Vorbis stream, or its loop is out of its length. A loop ending at the
## stream's end keeps the stream whole.
static func looped(stream: AudioStream) -> AudioStreamOggVorbis:
	if not stream is AudioStreamOggVorbis:
		return null
	var ogg := stream as AudioStreamOggVorbis
	var start := _tag(ogg.tags, "loopstart")
	var length := _tag(ogg.tags, "looplength")
	var sequence := ogg.packet_sequence
	if start < 0 or length <= 0 or sequence == null or sequence.sampling_rate <= 0.0:
		return null
	var granules := sequence.granule_positions
	var total := granules[granules.size() - 1] if not granules.is_empty() else 0
	var end := start + length
	if end > total:
		return null
	var copy := AudioStreamOggVorbis.new()
	copy.tags = ogg.tags
	copy.loop = true
	copy.loop_offset = start / sequence.sampling_rate
	copy.packet_sequence = sequence if end == total else _cut(sequence, end)
	if copy.packet_sequence == null:
		return null
	return copy


## `sequence` cut after the packet that holds sample `end`, the page it
## ends being given `end` as its granule: the decoder trims that packet
## there. Null if its headers cannot be read.
static func _cut(sequence: OggPacketSequence, end: int) -> OggPacketSequence:
	var pages := sequence.packet_data
	var granules := sequence.granule_positions
	var headers := _headers(pages)
	headers.resize(3)
	var sizes := _block_sizes(headers[0])
	var flags := _mode_flags(headers[2])
	if sizes.is_empty() or flags.is_empty():
		return null
	var last := 0
	while last < granules.size() - 1 and granules[last] < end:
		last += 1
	# Where the page before ends, and the size of its last block.
	var at := granules[last - 1] if last > 0 else 0
	var previous := -1
	for page in range(last - 1, -1, -1):
		var packets: Array = pages[page]
		if not packets.is_empty():
			previous = _block_of(packets[packets.size() - 1], sizes, flags)
			break
	var packets: Array = pages[last]
	var kept := 0
	while kept < packets.size() and at < end:
		var size := _block_of(packets[kept], sizes, flags)
		if size > 0 and previous > 0:
			at += (previous + size) / 4
		if size > 0:
			previous = size
		kept += 1
	var cut := OggPacketSequence.new()
	var cut_pages: Array = pages.slice(0, last)
	cut_pages.append(packets.slice(0, kept))
	cut.packet_data = cut_pages
	var cut_granules := granules.slice(0, last)
	cut_granules.append(end)
	cut.granule_positions = cut_granules
	cut.sampling_rate = sequence.sampling_rate
	return cut


## The value of a tag in samples, its name in any case; -1 if none.
static func _tag(tags: Dictionary, name: String) -> int:
	for key: Variant in tags:
		if str(key).to_lower() == name:
			var text := str(tags[key]).strip_edges()
			return int(text) if text.is_valid_int() else -1
	return -1


## The first three packets of the stream: its headers.
static func _headers(pages: Array) -> Array[PackedByteArray]:
	var found: Array[PackedByteArray] = []
	for packets: Array in pages:
		for packet: PackedByteArray in packets:
			found.append(packet)
			if found.size() == 3:
				return found
	return found


## The two block sizes of the identification header; [] if it is none.
static func _block_sizes(header: PackedByteArray) -> PackedInt32Array:
	if header.size() < 30 or header[0] != IDENTIFICATION:
		return PackedInt32Array()
	return PackedInt32Array([1 << (header[28] & 0x0f), 1 << (header[28] >> 4)])


## The block flag of each mode of the setup header, read from its end: the
## framing bit, then the modes, each 41 bits with its window and transform
## types 0, after their count less one in 6 bits. [] if it is none.
static func _mode_flags(header: PackedByteArray) -> PackedByteArray:
	if header.is_empty() or header[0] != SETUP:
		return PackedByteArray()
	var framing := header.size() * 8 - 1
	while framing >= 0 and _bit(header, framing) == 0:
		framing -= 1
	# The most modes that could end there.
	var most := 0
	while most < 64:
		var mode := framing - MODE_BITS * (most + 1)
		if mode < 6 or _bits(header, mode + 1, 32) != 0 or _bits(header, mode + 33, 8) > 63:
			break
		most += 1
	# The most of them whose count is written before them.
	for count in range(most, 0, -1):
		var first := framing - MODE_BITS * count
		if _bits(header, first - 6, 6) + 1 == count:
			var flags := PackedByteArray()
			for index in count:
				flags.append(_bit(header, first + MODE_BITS * index))
			return flags
	return PackedByteArray()


## The block size of an audio packet: its mode's; 0 for another packet.
static func _block_of(
	packet: PackedByteArray, sizes: PackedInt32Array, flags: PackedByteArray
) -> int:
	if packet.is_empty() or packet[0] & 1 != 0:
		return 0
	var width := 0
	while (1 << width) < flags.size():
		width += 1
	var mode := _bits(packet, 1, width) if width > 0 else 0
	if mode >= flags.size():
		return 0
	return sizes[flags[mode]]


static func _bit(bytes: PackedByteArray, at: int) -> int:
	return (bytes[at >> 3] >> (at & 7)) & 1


## `count` bits from bit `at`, the first the lowest.
static func _bits(bytes: PackedByteArray, at: int, count: int) -> int:
	var value := 0
	for index in count:
		value |= _bit(bytes, at + index) << index
	return value
