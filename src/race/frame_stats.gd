extends RefCounted

# Records how long each frame takes while driving, for Settings > Graphics > Recorded frame
# rates. Frames are counted by duration in narrow bins, once for the part of the lap the car on
# screen is in (a named corner and the road after it, up to the next) and once for the timing
# sector. Counts can be added across sessions and still give exact shares, which averages of
# percentiles cannot. One set is kept for each circuit, graphics level and condition; see key().
const CELL := 4.0
# Each bin is 1% wider than the one before, from 0.5 ms to 1 s, so a figure read back from the
# bins is within 0.5% of the frame it stands for.
const BIN_STEP := 1.01
const FIRST_USEC := 500.0
const BINS := 764
const BIN_LOG := 0.00995033085316808
# A gap this long is a dragged window or a suspended computer, not a slow frame.
const GAP_USEC := 1000000
# Frames are left out for this long after a menu, a load or a replay, while the scene comes back.
const SETTLE_USEC := 500000
# The longest frame that still keeps up with 60 FPS.
const TARGET_USEC := 16700
const SECTORS := 3
# Fewer frames than this leave under ten beyond the 99% figure.
const ENOUGH_FRAMES := 1000

# There are no frames to time without a display; the tests turn this on.
var enabled := DisplayServer.get_name()!="headless"
var is_open := false
var setting := {}
var names := PackedStringArray()
var zones := PackedByteArray()
var length := 1.0
var line := 0.0
var splits := Vector2.ZERO
var counts := PackedInt32Array()
var frames := PackedInt32Array()
var spent := PackedInt64Array()
var shortest := PackedInt64Array()
var longest := PackedInt64Array()
var late := PackedInt32Array()
var last_usec := -1
var last_frame := -1
var last_station := 0.0
var settled_at := 0

# circuit, detail, gpu, size, limit, cars, night and wet.
static func key(of: Dictionary) -> String:
	return "%s|%d|%s|%dx%d|%d|%d|%d|%d" % [of.circuit,of.detail,of.gpu,of.size.x,of.size.y,of.limit,of.cars,int(of.night),int(of.wet)]

# marks: each corner's [station where it begins, name] in lap order. finish: the start line's
# station. sector_ends: where sectors 1 and 2 end, as shares of the lap.
func open(new_setting: Dictionary, marks: Array, lap_metres: float, finish: float, sector_ends: Vector2) -> void:
	setting = new_setting
	length = lap_metres
	line = finish
	splits = sector_ends
	names = PackedStringArray()
	for mark: Array in marks: names.append(mark[1])
	if names.is_empty(): names.append("Whole lap")
	zones.resize(ceili(length/CELL))
	# Before the first corner, the car is still on the road after the last one.
	zones.fill(names.size()-1)
	for k in range(marks.size()):
		var end: int = zones.size() if k==marks.size()-1 else ceili(float(marks[k+1][0])/CELL)
		for cell in range(ceili(float(marks[k][0])/CELL),mini(end,zones.size())): zones[cell] = k
	var parts := names.size()+SECTORS
	counts.resize(parts*BINS)
	counts.fill(0)
	frames.resize(parts)
	frames.fill(0)
	spent.resize(parts)
	spent.fill(0)
	shortest.resize(parts)
	shortest.fill(GAP_USEC)
	longest.resize(parts)
	longest.fill(0)
	late.resize(parts)
	late.fill(0)
	is_open = true
	skip()

# The next frames belong to a menu, a load or the like.
func skip() -> void:
	last_usec = -1

# Once a frame. The time since the last call is the time the last frame took.
func record(station: float) -> void:
	var now := Time.get_ticks_usec()
	var frame := Engine.get_process_frames()
	# A paused game does not call this: the frame number shows the frames missed.
	if last_usec<0 or frame!=last_frame+1:
		settled_at = now+SETTLE_USEC
	elif now-last_usec>GAP_USEC:
		settled_at = now+SETTLE_USEC
	elif last_usec>=settled_at:
		add(last_station,now-last_usec)
	last_station = station
	last_usec = now
	last_frame = frame

func add(station: float, usec: int) -> void:
	var bin := bin_of(usec)
	count(zones[mini(int(fposmod(station,length)/CELL),zones.size()-1)],bin,usec)
	var lap := fposmod(station-line,length)/length
	count(names.size()+(0 if lap<splits.x else (1 if lap<splits.y else 2)),bin,usec)

func count(part: int, bin: int, usec: int) -> void:
	counts[part*BINS+bin] += 1
	frames[part] += 1
	spent[part] += usec
	if usec<shortest[part]: shortest[part] = usec
	if usec>longest[part]: longest[part] = usec
	if usec>TARGET_USEC: late[part] += 1

static func bin_of(usec: int) -> int:
	return clampi(int(log(maxf(usec,FIRST_USEC)/FIRST_USEC)/BIN_LOG),0,BINS-1)

# Everything counted since open(), as a record to keep, or {} when there is nothing. The next
# frame needs open() again.
func take() -> Dictionary:
	if not is_open: return {}
	is_open = false
	var parts := []
	var total := 0
	for part in range(names.size()+SECTORS):
		var bins := {}
		if frames[part]>0:
			for bin in range(BINS):
				var n := counts[part*BINS+bin]
				if n>0: bins[bin] = n
		total += frames[part]
		parts.append({"frames":frames[part],"spent":spent[part],"shortest":shortest[part],"longest":longest[part],"late":late[part],"bins":bins})
	if total==0: return {}
	var out := setting.duplicate()
	out.names = names
	out.parts = parts
	return out

static func empty_part() -> Dictionary:
	return {"frames":0,"spent":0,"shortest":GAP_USEC,"longest":0,"late":0,"bins":{}}

static func add_part(into: Dictionary, more: Dictionary) -> void:
	for field: String in ["frames","spent","late"]: into[field] += more[field]
	into.shortest = mini(into.shortest,more.shortest)
	into.longest = maxi(into.longest,more.longest)
	for bin: int in more.bins: into.bins[bin] = into.bins.get(bin,0)+more.bins[bin]

# Adds a record from take() to the saved ones. A circuit whose corners were renamed or changed
# starts again, as its old parts no longer match. A saved record is replaced, never changed: a
# save on another thread may still be reading it.
static func keep(records: Dictionary, fresh: Dictionary) -> void:
	var id := key(fresh)
	var old: Dictionary = records.get(id,{})
	if not old.is_empty() and old.names==fresh.names:
		for k in range(fresh.parts.size()): add_part(fresh.parts[k],old.parts[k])
	records[id] = fresh

static func whole_lap(record: Dictionary) -> Dictionary:
	var out := empty_part()
	for k in range(record.names.size(),record.parts.size()): add_part(out,record.parts[k])
	return out

# The frame time in microseconds that this share of the frames took at most.
static func share_usec(part: Dictionary, share: float) -> float:
	var wanted := ceili(part.frames*share-0.000001)
	var bins: Array = part.bins.keys()
	bins.sort()
	var seen := 0
	for bin: int in bins:
		seen += part.bins[bin]
		if seen>=wanted: return clampf(FIRST_USEC*pow(BIN_STEP,bin+0.5),part.shortest,part.longest)
	return part.longest

# In frames per second, higher is better: the average (frames over time), the rates that 90% and
# 99% of frames reach or beat, and the slowest and fastest single frames. late is the share of
# frames, from 0 to 1, too slow for 60 FPS. {} without frames.
static func figures(part: Dictionary) -> Dictionary:
	if part.frames==0: return {}
	return {"frames":part.frames,"average":part.frames*1000000.0/part.spent,
		"p90":1000000.0/share_usec(part,0.90),"p99":1000000.0/share_usec(part,0.99),
		"lowest":1000000.0/part.longest,"highest":1000000.0/part.shortest,"late":float(part.late)/part.frames}

# The corners driven, slowest first by the 99% figure, as [name, figures]. Those with too few
# frames for that figure come last.
static func slowest_corners(record: Dictionary) -> Array:
	var out := []
	for k in range(record.names.size()):
		var row := figures(record.parts[k])
		if not row.is_empty(): out.append([record.names[k],row])
	out.sort_custom(func(a: Array, b: Array) -> bool:
		var thin: bool = a[1].frames<ENOUGH_FRAMES
		if thin!=(b[1].frames<ENOUGH_FRAMES): return not thin
		return a[1].p99<b[1].p99)
	return out

static func valid(record: Variant) -> bool:
	if not record is Dictionary: return false
	var types := {"circuit":TYPE_STRING,"detail":TYPE_INT,"gpu":TYPE_STRING,"size":TYPE_VECTOR2I,"limit":TYPE_INT,
		"cars":TYPE_INT,"night":TYPE_BOOL,"wet":TYPE_BOOL,"names":TYPE_PACKED_STRING_ARRAY,"parts":TYPE_ARRAY}
	for field: String in types:
		if typeof(record.get(field))!=types[field]: return false
	if record.names.is_empty() or record.parts.size()!=record.names.size()+SECTORS: return false
	var blank := empty_part()
	for part: Variant in record.parts:
		if not part is Dictionary: return false
		for field: String in blank:
			if typeof(part.get(field))!=typeof(blank[field]): return false
		if part.frames<0 or (part.frames>0 and (part.spent<=0 or part.shortest<=0 or part.longest<part.shortest)): return false
		var seen := 0
		for bin: Variant in part.bins:
			if not bin is int or bin<0 or bin>=BINS or not part.bins[bin] is int or part.bins[bin]<0: return false
			seen += part.bins[bin]
		if seen!=part.frames: return false
	return true
