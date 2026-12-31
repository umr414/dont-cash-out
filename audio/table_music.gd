class_name TableMusic
extends AudioStreamPlayer
## One continuous track across pages. The filter and level change together
## when a dialog opens, without changing the user's saved mix.

const TRACK := preload("res://audio/side_table.res")
const CHANNEL := &"Table music"
const OPEN_HZ := 19000.0
const COVERED_HZ := 1050.0
const DUCK_DB := -5.5

var _filter := AudioEffectLowPassFilter.new()
var _level := 0.0
var _cover := 0.0
var _mix: Tween
var _gain: Tween


func _ready() -> void:
	if not Foley.available():
		return
	var channel := AudioServer.get_bus_index(CHANNEL)
	if channel < 0:
		channel = AudioServer.bus_count
		AudioServer.add_bus()
		AudioServer.set_bus_name(channel, CHANNEL)
	_filter.resonance = .2
	_filter.cutoff_hz = OPEN_HZ
	AudioServer.add_bus_effect(channel, _filter)
	bus = CHANNEL
	# Web sample playback bypasses bus effects. Only the score needs a stream.
	playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	stream = TRACK
	volume_db = -80


func set_level(amount: float) -> void:
	if not stream:
		return
	amount = clampf(amount, 0, 1)
	if is_equal_approx(amount, _level) and (not _gain or not _gain.is_valid()):
		return
	if _gain and _gain.is_valid():
		_gain.kill()
	if amount > 0 and not playing:
		play()
	stream_paused = false
	_gain = Ink.transition(self, Tween.EASE_OUT)
	_gain.tween_method(_set_gain, _level, amount, .085)
	if amount == 0.0:
		_gain.tween_callback(func(): stream_paused = true)


func _set_gain(amount: float) -> void:
	_level = amount
	volume_db = linear_to_db(maxf(.0001, _level)) + _cover * DUCK_DB


func cover(open: bool) -> void:
	if not stream:
		return
	if _mix and _mix.is_valid():
		_mix.kill()
	_mix = Ink.transition(self)
	_mix.tween_method(_set_cover, _cover, 1.0 if open else 0.0, .24 if open else .33)


func _set_cover(amount: float) -> void:
	_cover = amount
	_filter.cutoff_hz = exp(lerpf(log(OPEN_HZ), log(COVERED_HZ), amount))
	_set_gain(_level)


func _exit_tree() -> void:
	var channel := AudioServer.get_bus_index(CHANNEL)
	if channel > 0:
		AudioServer.remove_bus(channel)
