class_name Foley
extends Node
## Small non-musical effects. Decaying noise bursts simulate paper, a stamp and dice.
## Each sample is built once, outside the input path.

const RATE := 22050
var players: Dictionary[String, AudioStreamPlayer] = {}
var _level := 1.0


static func available() -> bool:
	return AudioServer.get_driver_name() != "Dummy"


func _ready() -> void:
	if not available():
		return
	# Time, length, gain, filter, decay and optional metallic resonance in Hz.
	_sound("scratch", [[0,.104,.24,.79,1.3], [.038,.048,.15,.6,1.9]])
	_sound("coin", [[0,.067,.39,.77,5], [.007,.23,.22,.85,5.5,2211], [.041,.14,.08,.6,5,3490]])
	_sound("perfect", [[0,.06,.6,.4,4], [.014,.15,.4,.15,5], [.062,.36,.19,.88,5,1449],
			[.09,.21,.13,.77,6,2234],[.133,.28,.14,.9,6,2910]])
	_sound("land", [[0,.075,.68,.31,5],[.006,.07,.45,.74,6],[.107,.07,.36,.45,5],[.14,.05,.18,.35,4]])
	_sound("tap", [[0, .041, .44, .46, 5.0], [.017, .045, .25, .21, 6.0]])
	_sound("paper", [[0, .068, .53, .34, 4.7], [.068, .065, .39, .18, 4.8],
			[.155, .071, .38, .32, 5.3], [.204, .08, .25, .2, 5.0]])
	_sound("stamp", [[0, .075, .65, .27, 3.6], [.014, .05, .43, .8, 6],
			[.076, .09, .49, .36, 5.6], [.09, .096, .21, .1, 3.7]])
	_sound("bust", [[0, .105, .34, .1, 4], [.051, .11, .21, .12, 5]])
	_sound("dice", [[0, .055, .52, .55, 5], [.035, .06, .43, .29, 4],
			[.093, .05, .43, .47, 6], [.13, .051, .27, .38, 4],
			[.188, .05, .42, .48, 5], [.22, .065, .28, .35, 4]])
	_register("bleep", censor_tone())


static func censor_tone() -> PackedFloat32Array:
	var tone := PackedFloat32Array()
	tone.resize(roundi(.53 * RATE))
	for i in tone.size():
		var edge := minf(1.0, mini(i,tone.size()-1-i) / (RATE*.008))
		tone[i] = .27 * smoothstep(0,1,edge) * sin(TAU * 1000.0 * i / RATE)
	return tone


func _sound(key: String, hits: Array) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = key.hash()
	var samples := PackedFloat32Array()
	for hit in hits:
		var offset := roundi(hit[0] * RATE)
		var length := roundi(hit[1] * RATE)
		if samples.size() < offset + length:
			samples.resize(offset + length)
		var low := 0.0
		for i in length:
			low = lerpf(low, random.randf_range(-1, 1), hit[3])
			var amp := minf(1, i / 14.0) * exp(-hit[4] * i / length)
			var value := low
			if hit.size() == 6:
				var angle: float = TAU * hit[5] * i / RATE
				value = .73*sin(angle) + .23*sin(1.624*angle) + .09*low
			samples[offset + i] += value * hit[2] * amp
	_register(key, samples)


func _register(key: String, samples: PackedFloat32Array) -> void:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		bytes.encode_s16(i * 2, clampi(roundi(samples[i] * 24000), -32767, 32767))
	var stream := AudioStreamWAV.new()
	stream.mix_rate = RATE
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.data = bytes
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.volume_db = -5
	player.max_polyphony = 2
	players[key] = player
	add_child(player)


func play(key: String) -> void:
	if _level > 0.0 and players.has(key):
		players[key].play()


func set_level(amount: float) -> void:
	_level = clampf(amount, 0, 1)
	for player in players.values():
		player.volume_db = -5.0 + linear_to_db(maxf(.0001, _level))
		if _level == 0.0:
			player.stop()
