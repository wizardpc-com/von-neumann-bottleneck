extends RefCounted
## Read-only presentation intervals. Does not retain a Trace or write to simulation.
var compute: Array[Vector2] = []
var transfer: Array[Vector2] = []
var simultaneous: Array[Vector2] = []
var total: float = 0.0

func configure(events: Array, domain: StringName, duration: float) -> void:
	compute.clear(); transfer.clear()
	total = maxf(0.0, duration)
	for event: Variant in events:
		if event.duration <= 0: continue
		var interval := Vector2(maxf(0, event.cycle), minf(total, event.cycle + event.duration))
		if interval.y <= interval.x: continue
		if event.kind == &"compute": compute.append(interval)
		if (domain == &"system" and event.kind in [&"read_data", &"write_data"]) or (domain == &"overlap" and event.kind == &"transfer"):
			transfer.append(interval)
	compute = _union(compute)
	transfer = _union(transfer)
	# Merged intervals are sorted and disjoint. Cross them once per trace, not
	# once per frame. Whichever interval ends first can have no further overlap.
	simultaneous.clear()
	var index := 0
	for span: Vector2 in compute:
		while index < transfer.size() and transfer[index].x < span.y:
			var both := Vector2(maxf(span.x, transfer[index].x), minf(span.y, transfer[index].y))
			if both.y > both.x:
				simultaneous.append(both)
			if transfer[index].y > span.y:
				break
			index += 1

func sample(cycle: float, window: float = 8.0) -> Vector3:
	# Trailing simulation window: no future activity is announced ahead of playback.
	var end: float = clampf(cycle, 0.0, total)
	var begin: float = maxf(0.0, end - maxf(0.001, window))
	var span: float = end - begin
	if span <= 0.0: return Vector3.ZERO
	var c: float = _length(compute, begin, end)
	var t: float = _length(transfer, begin, end)
	var overlap: float = _length(simultaneous, begin, end)
	return Vector3(c / span, t / span, overlap / span)

static func _length(intervals: Array[Vector2], begin: float, end: float) -> float:
	# Find the first interval still active in the trailing window, including
	# after a backwards seek. Do not scan already-finished work on every tick.
	var first := 0
	var limit := intervals.size()
	while first < limit:
		var mid := (first + limit) >> 1
		if intervals[mid].y <= begin:
			first = mid + 1
		else:
			limit = mid
	var result := 0.0
	for i: int in range(first, intervals.size()):
		var interval := intervals[i]
		if interval.x >= end: break
		result += minf(end, interval.y) - maxf(begin, interval.x)
	return result

static func _union(intervals: Array[Vector2]) -> Array[Vector2]:
	intervals.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	var result: Array[Vector2] = []
	for interval: Vector2 in intervals:
		if result.is_empty() or interval.x > result[-1].y:
			result.append(interval)
		else:
			result[-1].y = maxf(result[-1].y, interval.y)
	return result
