extends RefCounted

const PLACES := [
	"trail", "cabin", "market", "spring", "crater", "school",
	"grave", "station", "train", "square", "flat"
]
const VERSION := 1
const MAX_BYTES := 1048576
const DIGEST_SIZE := 32

var day: int = 1
var place: String = "trail"
var step: int = 0
var flags: Dictionary = {}
var items: Array = []
var entries: Array = []
var _anchor: Dictionary


func _init() -> void:
	reset()


func reset() -> void:
	enter(1, "trail")
	flags = {}
	items = []
	entries = []
	checkpoint()


func enter(d: int, location: String, stage: int = 0) -> void:
	if d < 1 or d > 9 or location not in PLACES or stage < 0 or stage > 30:
		push_error("Invalid story location: %d / %s / %d" % [d, location, stage])
		return
	day = d
	place = location
	step = stage


func capacity() -> int:
	return 5 if flags.get("repaired", false) else 4


func used() -> int:
	return _slots(items)


func _slots(bag: Array) -> int:
	return bag.size() + bag.count("장작 묶음")


func give(item: String) -> bool:
	if item.strip_edges().is_empty() or item in items:
		return false
	if used() + _slots([item]) > capacity():
		return false
	items.append(item)
	return true


func take(item: String) -> bool:
	if item not in items:
		return false
	items.erase(item)
	return true


func _current() -> Dictionary:
	return {
		"day": day, "place": place, "step": step,
		"flags": flags, "items": items, "entries": entries
	}


func checkpoint() -> void:
	_anchor = _current().duplicate(true)


func restore() -> void:
	_apply(_anchor.duplicate(true))


func _apply(state: Dictionary) -> void:
	day = state.day
	place = state.place
	step = state.step
	flags = state.flags
	items = state.items
	entries = state.entries


# Keep both the scene to continue and the last safe point for retries.
# Each successful write leaves the previous slot untouched, even on power loss.
func save_game() -> bool:
	var current := _current()
	if not _valid_state(current) or not _valid_state(_anchor):
		return false
	var last := _latest()
	var slot := 1 - int(last.get("slot", 1))
	var revision := 1 + int(last.get("revision", 0))
	var payload := var_to_bytes({
		"version": VERSION, "revision": revision,
		"current": current, "anchor": _anchor
	})
	if payload.is_empty() or payload.size() > MAX_BYTES:
		return false
	var file := FileAccess.open(_path(slot), FileAccess.WRITE)
	if file == null:
		return false
	file.store_buffer(_digest(payload))
	file.store_buffer(payload)
	file.flush()
	var result := file.get_error()
	file.close()
	return result == OK and _read(slot).get("revision", 0) == revision


func has_save() -> bool:
	return not _latest().is_empty()


func load_game() -> bool:
	var data := _latest()
	if data.is_empty():
		return false
	_anchor = data.anchor
	_apply(data.current)
	return true


func _path(slot: int) -> String:
	return "user://story_%d.sav" % slot


func _digest(bytes: PackedByteArray) -> PackedByteArray:
	var hash_ctx := HashingContext.new()
	hash_ctx.start(HashingContext.HASH_SHA256)
	hash_ctx.update(bytes)
	return hash_ctx.finish()


func _latest() -> Dictionary:
	var a := _read(0)
	var b := _read(1)
	return b if int(b.get("revision", 0)) > int(a.get("revision", 0)) else a


func _read(slot: int) -> Dictionary:
	var path := _path(slot)
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var length := file.get_length() - DIGEST_SIZE
	if length <= 0 or length > MAX_BYTES:
		file.close()
		return {}
	var expected := file.get_buffer(DIGEST_SIZE)
	var payload := file.get_buffer(length)
	file.close()
	if payload.size() != length or _digest(payload) != expected:
		return {}
	# The non-object decoder preserves primitive types without instantiating scripts.
	var data: Variant = bytes_to_var(payload)
	if not data is Dictionary or not data.has_all(["version", "revision", "current", "anchor"]):
		return {}
	if not data.version is int or data.version != VERSION:
		return {}
	if not data.revision is int or data.revision < 1 or data.revision == 9223372036854775807:
		return {}
	if not _valid_state(data.current) or not _valid_state(data.anchor):
		return {}
	data["slot"] = slot
	return data


func _valid_state(state: Variant) -> bool:
	if not state is Dictionary:
		return false
	if not state.has_all(["day", "place", "step", "flags", "items", "entries"]):
		return false
	if not state.day is int or state.day < 1 or state.day > 9:
		return false
	if not state.place is String or state.place not in PLACES:
		return false
	if not state.step is int or state.step < 0 or state.step > 30:
		return false
	if not state.flags is Dictionary or not _valid_value(state.flags):
		return false
	var repaired: Variant = state.flags.get("repaired", false)
	if not repaired is bool or not state.items is Array or not state.entries is Array:
		return false
	if _slots(state.items) > (5 if repaired else 4):
		return false
	for item in state.items:
		if not item is String or item.strip_edges().is_empty() or state.items.count(item) > 1:
			return false
	for entry in state.entries:
		if not entry is String:
			return false
	return true


func _valid_value(value: Variant, depth: int = 0) -> bool:
	if depth > 16:
		return false
	match typeof(value):
		TYPE_DICTIONARY:
			for key in value:
				# GDScript uses StringName keys for flags.some_flag = value.
				if typeof(key) not in [TYPE_STRING, TYPE_STRING_NAME]:
					return false
				if not _valid_value(value[key], depth + 1):
					return false
		TYPE_ARRAY:
			for element in value:
				if not _valid_value(element, depth + 1):
					return false
		TYPE_FLOAT:
			return is_finite(value)
		TYPE_NIL, TYPE_BOOL, TYPE_INT, TYPE_STRING, TYPE_STRING_NAME:
			return true
		_:
			return false
	return true
