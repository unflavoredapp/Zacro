class_name BinaryIO
## Big-endian reader/writer for the legacy OpenRealm WebSocket wire format.

class Reader:
	var _bytes: PackedByteArray
	var offset: int = 0

	func _init(data: PackedByteArray) -> void:
		_bytes = data

	func remaining() -> int:
		return _bytes.size() - offset

	func read_byte() -> int:
		var v := _bytes[offset]
		offset += 1
		return v if v < 128 else v - 256

	func read_ubyte() -> int:
		var v := _bytes[offset]
		offset += 1
		return v

	func read_bool() -> bool:
		return read_byte() != 0

	func read_short() -> int:
		var v := (_bytes[offset] << 8) | _bytes[offset + 1]
		offset += 2
		return v if v < 0x8000 else v - 0x10000

	func read_int() -> int:
		var v := (_bytes[offset] << 24) | (_bytes[offset + 1] << 16) | (_bytes[offset + 2] << 8) | _bytes[offset + 3]
		offset += 4
		return v if v < 0x80000000 else v - 0x100000000

	func read_float() -> float:
		var buf := PackedByteArray([_bytes[offset + 3], _bytes[offset + 2], _bytes[offset + 1], _bytes[offset]])
		offset += 4
		return buf.decode_float(0)

	func read_long() -> int:
		var hi := read_int()
		var lo := (_bytes[offset] << 24) | (_bytes[offset + 1] << 16) | (_bytes[offset + 2] << 8) | _bytes[offset + 3]
		offset += 4
		return (hi << 32) | (lo & 0xFFFFFFFF)

	func read_string() -> String:
		var length := read_int()
		if length <= 0:
			return ""
		var slice := _bytes.slice(offset, offset + length)
		offset += length
		return slice.get_string_from_utf8()


class Writer:
	var _bytes: PackedByteArray = PackedByteArray()

	func size() -> int:
		return _bytes.size()

	func write_byte(v: int) -> void:
		_bytes.append(v & 0xFF)

	func write_bool(v: bool) -> void:
		write_byte(1 if v else 0)

	func write_short(v: int) -> void:
		_bytes.append((v >> 8) & 0xFF)
		_bytes.append(v & 0xFF)

	func write_int(v: int) -> void:
		_bytes.append((v >> 24) & 0xFF)
		_bytes.append((v >> 16) & 0xFF)
		_bytes.append((v >> 8) & 0xFF)
		_bytes.append(v & 0xFF)

	func write_float(v: float) -> void:
		var buf := PackedByteArray()
		buf.resize(4)
		buf.encode_float(0, v)
		_bytes.append(buf[3])
		_bytes.append(buf[2])
		_bytes.append(buf[1])
		_bytes.append(buf[0])

	func write_long(v: int) -> void:
		write_int(v >> 32)
		write_int(v & 0xFFFFFFFF)

	func write_string(s: String) -> void:
		if s.is_empty():
			write_int(0)
			return
		var encoded := s.to_utf8_buffer()
		write_int(encoded.size())
		_bytes.append_array(encoded)

	func to_bytes() -> PackedByteArray:
		return _bytes

	func set_int_at(index: int, v: int) -> void:
		_bytes[index] = (v >> 24) & 0xFF
		_bytes[index + 1] = (v >> 16) & 0xFF
		_bytes[index + 2] = (v >> 8) & 0xFF
		_bytes[index + 3] = v & 0xFF
