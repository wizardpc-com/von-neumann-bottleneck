extends RefCounted
## Original tuned relays. Each strike gives onset (ms), Hz, ring (ms) and level.
## A soft inharmonic tap dies before the body of the resonator.
const RATE := 22050
const SCORE := {
	&"connect": [Vector4(0, 440, 76, 0.16), Vector4(19, 659, 81, 0.12)],
	&"reject": [Vector4(0, 247, 63, 0.16), Vector4(47, 196, 66, 0.17)],
	&"run": [Vector4(0, 147, 90, 0.16), Vector4(24, 294, 96, 0.12)],
	&"fail": [Vector4(0, 220, 128, 0.19), Vector4(81, 147, 173, 0.20)],
	&"met": [Vector4(0, 294, 174, 0.16), Vector4(73, 440, 200, 0.17)],
	&"improve": [Vector4(0, 294, 148, 0.15), Vector4(58, 440, 158, 0.14), Vector4(121, 659, 198, 0.14)],
	&"save": [Vector4(0, 659, 78, 0.115), Vector4(48, 440, 128, 0.16)],
}
static var _bank: Dictionary[StringName, AudioStreamWAV] = {}

static func sample(event: StringName) -> AudioStreamWAV:
	if not SCORE.has(event): return null
	if _bank.has(event): return _bank[event]
	var last: Vector4 = SCORE[event].back()
	var bytes := PackedByteArray()
	bytes.resize(2 * (roundi(last.x * RATE / 1000.0) + roundi(last.z * RATE / 1000.0)))
	bytes.fill(0)
	for strike: Vector4 in SCORE[event]:
		var start := roundi(strike.x * RATE / 1000.0)
		var count := roundi(strike.z * RATE / 1000.0)
		var phase_step := TAU * strike.y / RATE
		for i: int in count:
			var phase := phase_step * i
			var body := sin(phase) + 0.16 * sin(2.0 * phase)
			var tap := 0.32 * sin(3.71 * phase) * exp(-160.0 * i / RATE)
			var attack := minf(1.0, i / (0.003 * RATE))
			var tail := 1.0 - float(i) / (count - 1)
			var value := (body + tap) * attack * tail * tail * strike.w
			var offset := (start + i) * 2
			bytes.encode_s16(offset, bytes.decode_s16(offset) + roundi(value * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = bytes
	_bank[event] = wav
	return wav
