# Autoload "Sound": short interface sounds synthesised at start-up (no audio files to
# license or import). 16-bit mono 22,050 Hz keeps memory tiny (well under 1 MB in total).
# On the Pi, audio goes to the default ALSA device (the MAX98357A I2S amplifier once it is
# configured; see tools/pi/README.md). Untested on the Pi.
extends Node

const RATE = 22050
var _samples = {}
var _players = []
var _next = 0


func _ready() -> void:
	for i in 3:
		var p = AudioStreamPlayer.new()
		p.volume_db = -6.0
		add_child(p)
		_players.append(p)
	_samples.click = _make([[1400.0, 0.025, 0.35]], 0.0)
	_samples.correct = _make([[660.0, 0.09, 0.4], [990.0, 0.16, 0.4]], 0.0)
	_samples.wrong = _make([[220.0, 0.12, 0.4], [174.0, 0.2, 0.4]], 0.0)
	_samples.breed = _make([[392.0, 0.07, 0.25], [494.0, 0.07, 0.25], [587.0, 0.12, 0.25]], 0.0)
	_samples.found = _make([[784.0, 0.06, 0.3], [1046.0, 0.06, 0.3], [1318.0, 0.14, 0.3]], 0.0)
	_samples.complete = _make([[523.0, 0.1, 0.35], [659.0, 0.1, 0.35], [784.0, 0.1, 0.35], [1046.0, 0.3, 0.35]], 0.0)
	_samples.whoosh = _make([[0.0, 0.22, 0.12]], 1.0)


func play(name: String) -> void:
	if not Progress.settings.get("sound", true) or not _samples.has(name):
		return
	var p = _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = _samples[name]
	p.play()


# notes: [[frequency Hz, seconds, amplitude]]; noise > 0 mixes in filtered noise.
func _make(notes: Array, noise: float) -> AudioStreamSample:
	var data = PoolByteArray()
	var rng = RandomNumberGenerator.new()
	rng.seed = 7
	var lp = 0.0
	for n in notes:
		var count = int(n[1] * RATE)
		for i in count:
			var t = float(i) / RATE
			var env = min(1.0, t / 0.005) * pow(1.0 - float(i) / count, 2.0)
			var v = 0.0
			if n[0] > 0.0:
				# sine with a little second harmonic for a soft "glass" tone
				v = sin(TAU * n[0] * t) + 0.25 * sin(TAU * n[0] * 2.0 * t)
			if noise > 0.0:
				lp += (rng.randf_range(-1.0, 1.0) - lp) * (0.05 + 0.4 * float(i) / count)
				v += lp * noise * 3.0
			var s = int(clamp(v * n[2] * env, -1.0, 1.0) * 32767.0)
			if s < 0:
				s += 65536
			data.append(s & 0xff)
			data.append((s >> 8) & 0xff)
	var st = AudioStreamSample.new()
	st.format = AudioStreamSample.FORMAT_16_BITS
	st.mix_rate = RATE
	st.stereo = false
	st.data = data
	return st
