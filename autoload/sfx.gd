extends Node
## Efeitos sonoros sintetizados em tempo real (sem arquivos externos).
## O usuário liga ou desliga o som nas configurações.

const RATE := 22050

var _streams: Dictionary = {}
var _volumes: Dictionary = {
	"click": -15.0, "open": -13.0, "complete": -7.0, "levelup": -4.0,
	"undo": -10.0, "error": -10.0
}


func _ready() -> void:
	_streams["click"] = _make_notes([1040.0], 0.045, 34.0, 0.36, 0.05)
	_streams["open"] = _make_notes([420.0, 630.0], 0.065, 20.0, 0.34, 0.12)
	_streams["complete"] = _make_notes([659.25, 880.0, 1318.5], 0.095, 10.0, 0.5, 0.28)
	_streams["levelup"] = _make_notes([523.25, 659.25, 783.99, 1046.5, 1318.5, 1567.98], 0.105, 5.0, 0.55, 0.55)
	_streams["undo"] = _make_notes([494.0, 370.0], 0.07, 16.0, 0.4, 0.15)
	_streams["error"] = _make_notes([180.0, 140.0], 0.09, 14.0, 0.4, 0.1)


func play(sound_name: String) -> void:
	if not _streams.has(sound_name):
		return
	# O autoload GameState carrega antes deste; o save já está disponível.
	if not bool(GameState.data.get("settings", {}).get("sound", true)):
		return
	var player := AudioStreamPlayer.new()
	player.stream = _streams[sound_name]
	player.volume_db = float(_volumes.get(sound_name, -10.0))
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()


func _make_notes(freqs: Array, step: float, decay: float, volume: float, tail: float) -> AudioStreamWAV:
	var total_time: float = step * float(freqs.size() - 1) + step + tail + 0.08
	var sample_count := int(total_time * RATE)
	var bytes := PackedByteArray()
	bytes.resize(sample_count * 2)
	for i in sample_count:
		var t := float(i) / float(RATE)
		var value := 0.0
		for n in freqs.size():
			var start: float = float(n) * step
			var local := t - start
			if local < 0.0:
				continue
			var dur := step + tail
			if local > dur:
				continue
			var attack: float = min(1.0, local / 0.006)
			var env: float = attack * exp(-local * decay) * (1.0 - smoothstep(dur - 0.04, dur, local))
			var f := float(freqs[n])
			value += (sin(TAU * f * local) + 0.28 * sin(TAU * f * 2.0 * local) + 0.1 * sin(TAU * f * 3.0 * local)) * env
		value = clampf(value * volume / max(1.0, float(freqs.size()) * 0.62), -1.0, 1.0)
		bytes.encode_s16(i * 2, int(value * 32000.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.stereo = false
	stream.loop_mode = AudioStreamWAV.LOOP_DISABLED
	stream.data = bytes
	return stream
